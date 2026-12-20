-- Keep deployments that already applied the initial bookings migration aligned.
drop policy if exists bookings_select_own_owner_admin on public.bookings;
drop index if exists public.bookings_theater_created_idx;
alter table public.bookings
  drop column if exists theater_id,
  drop column if exists experience,
  drop column if exists payment_status;
create index if not exists bookings_theater_created_idx
  on public.bookings (theater_name, created_at desc);
create policy bookings_select_own_owner_admin on public.bookings
  for select to authenticated
  using (
    user_id = auth.uid()
    or public.movix_is_admin()
    or public.movix_owns_theater(theater_name)
  );
