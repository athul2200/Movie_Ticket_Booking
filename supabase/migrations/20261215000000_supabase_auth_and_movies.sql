-- Movix Supabase Auth, Profiles, and Owner-scoped Movies migration.
-- Replaces Firebase third-party JWT checks with native Supabase Auth (auth.uid())
-- and a public.profiles table for role-based access ('user', 'owner', 'admin').

-- 1. Profiles table linked to auth.users
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null default '',
  display_name text not null default '',
  phone_number text not null default '',
  role text not null default 'user' check (role in ('user', 'owner', 'admin')),
  assigned_theater text null references public.theaters(id) on update cascade,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists profiles_role_idx
  on public.profiles (role, is_active);

-- Automatically create a standard 'user' profile when a new auth user signs up.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profiles (
    id,
    email,
    display_name,
    phone_number,
    role,
    assigned_theater,
    is_active
  )
  values (
    new.id,
    coalesce(new.email, ''),
    coalesce(new.raw_user_meta_data->>'display_name', ''),
    coalesce(new.raw_user_meta_data->>'phone_number', ''),
    'user',
    null,
    true
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Add a least-privilege profile for pre-existing Supabase Auth users without
-- changing any profile or assigning a privileged role.
insert into public.profiles (
  id, email, display_name, phone_number, role, assigned_theater, is_active
)
select
  auth_user.id,
  coalesce(auth_user.email, ''),
  coalesce(auth_user.raw_user_meta_data->>'display_name', ''),
  coalesce(auth_user.raw_user_meta_data->>'phone_number', ''),
  'user',
  null,
  true
from auth.users as auth_user
on conflict (id) do nothing;

-- 2. Native Supabase Auth helper functions (security definer avoids RLS recursion)
create or replace function public.movix_is_active_user()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.is_active = true
  );
$$;

create or replace function public.movix_is_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.is_active = true
      and p.role = 'admin'
  );
$$;

create or replace function public.movix_owns_theater(target_theater_id text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    where p.id = auth.uid()
      and p.is_active = true
      and p.role = 'owner'
      and p.assigned_theater = target_theater_id
  );
$$;

create or replace function public.movix_can_manage_theater(target_theater_id text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select public.movix_is_admin() or public.movix_owns_theater(target_theater_id);
$$;

revoke all on function public.movix_is_active_user() from public;
revoke all on function public.movix_is_admin() from public;
revoke all on function public.movix_owns_theater(text) from public;
revoke all on function public.movix_can_manage_theater(text) from public;
grant execute on function public.movix_is_active_user() to authenticated;
grant execute on function public.movix_is_admin() to authenticated;
grant execute on function public.movix_owns_theater(text) to authenticated;
grant execute on function public.movix_can_manage_theater(text) to authenticated;

-- Prevent non-admin users from altering role, assigned_theater, or is_active.
create or replace function public.protect_profile_privileged_fields()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if auth.uid() is not null and not public.movix_is_admin() then
    if new.role is distinct from old.role
       or new.assigned_theater is distinct from old.assigned_theater
       or new.is_active is distinct from old.is_active then
      raise exception 'Only administrators can change role, theater, or active status.'
        using errcode = '42501';
    end if;
  end if;
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_protect_privileged_fields on public.profiles;
create trigger profiles_protect_privileged_fields
  before update on public.profiles
  for each row execute function public.protect_profile_privileged_fields();

-- 3. RLS policies for public.profiles
alter table public.profiles enable row level security;
grant select, insert, update on public.profiles to authenticated;

drop policy if exists profiles_select_own_or_admin on public.profiles;
create policy profiles_select_own_or_admin on public.profiles
  for select to authenticated
  using (id = auth.uid() or public.movix_is_admin());

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated
  with check (
    id = auth.uid()
    and role = 'user'
    and assigned_theater is null
    and is_active = true
  );

drop policy if exists profiles_update_own_or_admin on public.profiles;
create policy profiles_update_own_or_admin on public.profiles
  for update to authenticated
  using (id = auth.uid() or public.movix_is_admin())
  with check (id = auth.uid() or public.movix_is_admin());

-- 4. Update movies, movie_cast, and show_schedules for owner_id (auth.users)
alter table public.movies
  add column if not exists owner_id uuid references auth.users(id) on delete set null default auth.uid();
alter table public.movies
  alter column owner_uid set default coalesce(auth.uid()::text, '');

create index if not exists movies_owner_id_idx
  on public.movies (owner_id, theater_id);

alter table public.movie_cast
  add column if not exists owner_id uuid references auth.users(id) on delete set null default auth.uid();
alter table public.movie_cast
  alter column owner_uid set default coalesce(auth.uid()::text, '');

alter table public.show_schedules
  add column if not exists owner_id uuid references auth.users(id) on delete set null default auth.uid();
alter table public.show_schedules
  alter column owner_uid set default coalesce(auth.uid()::text, '');

-- Associate existing rows only when their recorded owner_uid matches an
-- existing Supabase Auth user. Unmatched legacy rows remain untouched.
update public.movies as movie
set owner_id = auth_user.id
from auth.users as auth_user
where movie.owner_id is null
  and movie.owner_uid = auth_user.id::text;

update public.movie_cast as cast_member
set owner_id = auth_user.id
from auth.users as auth_user
where cast_member.owner_id is null
  and cast_member.owner_uid = auth_user.id::text;

update public.show_schedules as schedule
set owner_id = auth_user.id
from auth.users as auth_user
where schedule.owner_id is null
  and schedule.owner_uid = auth_user.id::text;

-- 5. Replace old Firebase-JWT policies on catalog and storage tables
drop policy if exists theaters_read on public.theaters;
create policy theaters_read on public.theaters for select to authenticated
  using (public.movix_is_active_user());

drop policy if exists theaters_admin_write on public.theaters;
create policy theaters_admin_write on public.theaters for all to authenticated
  using (public.movix_is_admin())
  with check (public.movix_is_admin());

drop policy if exists screens_read on public.screens;
create policy screens_read on public.screens for select to authenticated
  using (public.movix_is_active_user());

drop policy if exists screens_manage on public.screens;
create policy screens_manage on public.screens for all to authenticated
  using (public.movix_can_manage_theater(theater_id))
  with check (public.movix_can_manage_theater(theater_id));

drop policy if exists movies_read_active on public.movies;
create policy movies_read_active on public.movies for select to authenticated
  using (
    public.movix_is_active_user()
    and (
      is_active
      or owner_id = auth.uid()
      or public.movix_can_manage_theater(theater_id)
    )
  );

drop policy if exists movies_manage_theater on public.movies;
drop policy if exists movies_owner_insert on public.movies;
create policy movies_owner_insert on public.movies for insert to authenticated
  with check (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  );

drop policy if exists movies_owner_update on public.movies;
create policy movies_owner_update on public.movies for update to authenticated
  using (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  )
  with check (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  );

drop policy if exists movies_owner_delete on public.movies;
create policy movies_owner_delete on public.movies for delete to authenticated
  using (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  );

drop policy if exists movie_cast_read on public.movie_cast;
create policy movie_cast_read on public.movie_cast for select to authenticated
  using (public.movix_is_active_user());

drop policy if exists movie_cast_manage on public.movie_cast;
create policy movie_cast_manage on public.movie_cast for all to authenticated
  using (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  )
  with check (
    public.movix_is_admin()
    or (
      public.movix_owns_theater(theater_id)
      and owner_id = auth.uid()
    )
  );

drop policy if exists show_schedules_read on public.show_schedules;
create policy show_schedules_read on public.show_schedules for select to authenticated
  using (public.movix_is_active_user());

drop policy if exists show_schedules_manage on public.show_schedules;
create policy show_schedules_manage on public.show_schedules for all to authenticated
  using (public.movix_can_manage_theater(theater_id))
  with check (public.movix_can_manage_theater(theater_id));

drop policy if exists movie_ratings_read on public.movie_ratings;
create policy movie_ratings_read on public.movie_ratings for select to authenticated
  using (public.movix_is_active_user());

drop policy if exists movie_ratings_user_write on public.movie_ratings;
create policy movie_ratings_user_write on public.movie_ratings for all to authenticated
  using (
    public.movix_is_active_user()
    and user_uid = auth.uid()::text
  )
  with check (
    public.movix_is_active_user()
    and user_uid = auth.uid()::text
  );

-- Fix replace_theater_schedules to use auth.uid() instead of Firebase JWT sub.
create or replace function public.replace_theater_schedules(
  p_theater_id text,
  p_schedules jsonb
)
returns void
language plpgsql
security invoker
set search_path = ''
as $$
begin
  if not public.movix_can_manage_theater(p_theater_id) then
    raise exception 'The signed-in account cannot manage this theater.'
      using errcode = '42501';
  end if;

  delete from public.show_schedules where theater_id = p_theater_id;

  insert into public.show_schedules (
    theater_id, movie_id, schedule_date, screen_name, show_time, owner_uid, owner_id
  )
  select p_theater_id,
    schedule.movie_id,
    schedule.schedule_date,
    schedule.screen_name,
    schedule.show_time,
    coalesce(auth.uid()::text, ''),
    auth.uid()
  from jsonb_to_recordset(p_schedules) as schedule(
    movie_id text,
    schedule_date text,
    screen_name text,
    show_time text
  );
end;
$$;

drop policy if exists movie_media_owner_insert on storage.objects;
create policy movie_media_owner_insert on storage.objects for insert to authenticated
  with check (
    bucket_id = 'movie-media'
    and public.movix_can_manage_theater((storage.foldername(name))[1])
    and (
      public.movix_is_admin()
      or (storage.foldername(name))[2] is not null
    )
  );

drop policy if exists movie_media_owner_update on storage.objects;
create policy movie_media_owner_update on storage.objects for update to authenticated
  using (
    bucket_id = 'movie-media'
    and public.movix_can_manage_theater((storage.foldername(name))[1])
  )
  with check (
    bucket_id = 'movie-media'
    and public.movix_can_manage_theater((storage.foldername(name))[1])
  );

drop policy if exists movie_media_owner_delete on storage.objects;
create policy movie_media_owner_delete on storage.objects for delete to authenticated
  using (
    bucket_id = 'movie-media'
    and public.movix_can_manage_theater((storage.foldername(name))[1])
  );

-- Drop legacy Firebase JWT helper once no policies depend on it.
drop function if exists public.movix_valid_firebase_jwt();
