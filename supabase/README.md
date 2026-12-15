# Movix Supabase catalog setup

The Flutter app keeps Firebase Authentication and uses Firebase ID tokens as
third-party JWTs for the Supabase Data API and Storage. The Supabase client
uses the project's publishable key only. Never put a Supabase secret or
`service_role` key in the app, build config, or repository.

## One-time setup

1. In Supabase Dashboard, open **Authentication → Sign In / Providers → Third-party Auth**, add Firebase, and set Firebase project ID to `movix-294da`.
2. Install the Supabase CLI, then link the existing project from this repository:

   ```powershell
   supabase login
   supabase link --project-ref jknxgdrgffxnfwsjbiye
   supabase config push
   supabase db push
   ```

   The migration creates the catalog tables, RLS policies, the `movie-media`
   public-read bucket, and missing Kairali/Nila default theater and screen rows.
   It does not drop or overwrite catalog rows, or delete data from Firebase.
3. Deploy the Firebase callable that assigns only the generic Postgres role
   claim after validating each existing Movix profile and trusted role claim:

   ```powershell
   npm --prefix functions install
   firebase deploy --project movix-294da --only functions:ensureSupabaseAccessClaims
   ```

   Existing Admin and Owner custom claims (`movixRole`, `theaterId`) remain
   separate. The callable adds `role=authenticated` after checking the
   Firestore profile. Regular users can receive only `movixRole=user`.
4. For existing Admin/Owner accounts, run the existing privileged account
   provisioning tool once so its `role=authenticated` and `movixActive=true`
   claims are applied along with their existing role and theater claims.
   Existing regular users receive that claim at their next successful login.
5. Launch/build Flutter with the local ignored key file:

   ```powershell
   flutter run --dart-define-from-file=supabase.local.json
   flutter build web -t lib/main_admin.dart --dart-define-from-file=supabase.local.json
   ```

   The local file must contain `SUPABASE_PUBLISHABLE_KEY`; it is gitignored.
   For Netlify, add `SUPABASE_PUBLISHABLE_KEY` as a site environment variable
   and pass it in the site's Flutter build command:

   ```sh
   flutter build web -t lib/main_admin.dart \
     --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"
   ```

   This publishable key is intended for client builds. Do not configure a
   secret or `service_role` key in Netlify's Flutter build command.

## Data and first import

Supabase becomes the live source for theaters, screens, movies, cast images,
and show schedules. Existing widgets consume the loaded Supabase values through
the in-memory `MockData` cache; live catalog writes no longer persist to
SharedPreferences or Firestore.

On the first Admin catalog load after deployment, the app imports existing
`/theaters/{Kairali|Nila}/movies` Firestore documents and their `scheduleData`
into Supabase with duplicate-safe inserts. Existing owner-device SharedPreferences
catalogs are imported once per account without overwriting rows already in
Supabase. Legacy files that cannot be fetched for transfer remain untouched in
their original storage; newly uploaded posters and cast image sources go to the
Supabase `movie-media` bucket.

Do not delete Firestore collections or SharedPreferences keys until the
import has been checked in Supabase and backed up. The migration is repeatable
for rows not yet imported; Supabase rows take precedence on conflicts.

## Schema

- `theaters`: canonical Kairali/Nila theater records.
- `screens`: theater-scoped screen name, capacity, ticket price, seat layout.
- `movies`: `(theater_id, id)` primary key, title/details, language/genres,
  ratings, image URLs, active state, and owner UID.
- `movie_cast`: ordered cast/crew with image URLs and a movie foreign key.
- `show_schedules`: date, theater, screen, movie, and showtime records.
- `movie_ratings`: one rating per Firebase user and movie title.

All tables have RLS. Authenticated Movix users can read catalog information;
owners can mutate only their claimed theater, Admins can manage both theaters,
and movie edits/deletes also check the trusted owner UID. The storage bucket is
public for poster reads while insert/update/delete policies require a valid
Firebase token and matching Owner theater or Admin claim.
