-- Cast and crew records in the owner form contain only names and roles.
-- Movie posters remain stored independently in the movie-media bucket.
alter table public.movie_cast
  drop column if exists image_url;
