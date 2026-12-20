create table if not exists public.bookings (
  id text primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  movie_id text,
  movie_title text not null,
  movie_poster_url text not null default '',
  theater_name text not null,
  screen text not null default '',
  show_date text not null,
  show_time text not null,
  seats text[] not null default '{}',
  total_amount numeric(10,2) not null check (total_amount >= 0),
  booking_status text not null default 'confirmed' check (booking_status in ('confirmed','cancelled')),
  created_at timestamptz not null default now()
);

create index if not exists bookings_user_created_idx
  on public.bookings (user_id, created_at desc);
create index if not exists bookings_theater_created_idx
  on public.bookings (theater_name, created_at desc);

alter table public.bookings enable row level security;
grant select, insert on public.bookings to authenticated;
grant update, delete on public.bookings to authenticated;

drop policy if exists bookings_select_own_owner_admin on public.bookings;
create policy bookings_select_own_owner_admin on public.bookings
  for select to authenticated
  using (
    user_id = auth.uid()
    or public.movix_is_admin()
    or public.movix_owns_theater(theater_name)
  );

drop policy if exists bookings_insert_own on public.bookings;
create policy bookings_insert_own on public.bookings
  for insert to authenticated
  with check (user_id = auth.uid() and public.movix_is_active_user());

drop policy if exists bookings_admin_update on public.bookings;
create policy bookings_admin_update on public.bookings
  for update to authenticated
  using (public.movix_is_admin())
  with check (public.movix_is_admin());

drop policy if exists bookings_admin_delete on public.bookings;
create policy bookings_admin_delete on public.bookings
  for delete to authenticated
  using (public.movix_is_admin());
