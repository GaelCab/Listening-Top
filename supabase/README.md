# Listening Top + Supabase

1. Create a Supabase project.
2. In SQL Editor, run `schema.sql`.
3. In Authentication > URL Configuration, set Site URL to:
   `https://gaelcab.github.io/Listening-Top/`
   and add the same URL as a Redirect URL.
4. In Project Settings > API, copy only the Project URL and the publishable/anon key.
   Never put the service_role key in the website or app.
5. Put those two public values in `index.html` as `SUPABASE_URL` and `SUPABASE_ANON_KEY`.

Email login uses a magic link, so users only enter their email.
Music providers are linked to the Listening Top account:
Apple Music, Spotify, SoundCloud and YouTube Music only.
