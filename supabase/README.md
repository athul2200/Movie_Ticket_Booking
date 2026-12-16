# Movix Supabase catalog setup

The current Flutter app uses Supabase Auth for User, Owner, and Admin sessions.
The Admin dashboard is a separate Flutter Web app (`lib/main_admin.dart`),
while Admin login from Android opens `https://movies-admin.netlify.app/` in the
external browser. The Flutter client uses only the Supabase publishable key.
Never put a Supabase secret or `service_role` key in the app, build config, or
repository.

## Apply the database migration

Install the Supabase CLI and link this repository to the existing Movix
project, then apply the migration:

```powershell
supabase login
supabase link --project-ref jknxgdrgffxnfwsjbiye
supabase db push
```

This applies `migrations/20261215000000_supabase_auth_and_movies.sql`. It adds
profiles and owner IDs, updates row-level security, and keeps existing catalog
rows. It backfills `owner_id` only where the existing `owner_uid` matches an
existing Supabase Auth user. It does not delete movie, theater, screen,
schedule, cast, rating, or storage data.

If you prefer the Dashboard, open **SQL Editor** in the Movix Supabase project
and run the contents of that migration file. Do not run it in another project.

## Privileged profiles

The migration creates standard `user` profiles automatically for new Supabase
Auth accounts. Provision the existing Admin and Owner profiles through a
trusted administrative process with the correct `role`, `assigned_theater`,
and `is_active` fields. Clients cannot promote themselves; RLS and a database
trigger protect privileged profile fields.

## Configure and run Flutter

The publishable key is supplied at build time. Keep the local file
`supabase.local.json` ignored by Git and define `SUPABASE_PUBLISHABLE_KEY` in
the Netlify build environment for the Admin web build.

```powershell
flutter run --dart-define-from-file=supabase.local.json
flutter build web -t lib/main_admin.dart --dart-define-from-file=supabase.local.json
```

Supabase is the live source for theaters, screens, movies, cast and crew names
and roles, and show schedules. Cast and crew entries do not store profile
images; movie posters remain in the `movie-media` bucket. The existing widgets use the in-memory `MockData` collections
as a display cache. Do not remove legacy local data until its import has been
checked in Supabase.

## Catalog and access model

- `movies`: `(theater_id, id)` key, details, language, genres, image URLs,
  active state, `owner_uid`, and authenticated Supabase `owner_id`.
- `movie_cast`: ordered cast and crew related to a theater/movie.
- `screens` and `show_schedules`: theater-scoped screens and showtimes.
- `theaters`: canonical theater records such as Kairali and Nila.
- `movie_ratings`: one rating per authenticated user and movie.

Active authenticated users can read catalog information. Owners can manage
only their assigned theater, and movie changes must match their `owner_id`.
Admins can manage both theaters. Poster reads are public; Storage writes
require an authenticated profile authorized for the theater in the object path.
