-- Listening Top database schema for Supabase
-- Run this once in Supabase Dashboard > SQL Editor.

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.user_state (
  user_id uuid primary key references auth.users(id) on delete cascade,
  likes jsonb not null default '[]'::jsonb,
  playlist jsonb not null default '[]'::jsonb,
  found jsonb not null default '[]'::jsonb,
  no jsonb not null default '[]'::jsonb,
  theme text check (theme in ('light','dark')),
  updated_at timestamptz not null default now()
);

create table if not exists public.connected_accounts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  provider text not null check (provider in ('apple_music','spotify','soundcloud','youtube_music')),
  provider_user_id text,
  display_name text,
  scopes text[] not null default '{}',
  connected_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, provider)
);

alter table public.profiles enable row level security;
alter table public.user_state enable row level security;
alter table public.connected_accounts enable row level security;

drop policy if exists "own profile" on public.profiles;
create policy "own profile" on public.profiles
  for all using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "own state" on public.user_state;
create policy "own state" on public.user_state
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "own connected accounts" on public.connected_accounts;
create policy "own connected accounts" on public.connected_accounts
  for all using (auth.uid() = user_id) with check (auth.uid() = user_id);

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, email)
  values (new.id, new.email)
  on conflict (id) do update set email = excluded.email, updated_at = now();
  insert into public.user_state (user_id)
  values (new.id)
  on conflict (user_id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();


create table if not exists public.analytics_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete set null,
  event_type text not null,
  label text,
  source text check (source in ('web','app')),
  created_at timestamptz not null default now()
);
alter table public.analytics_events enable row level security;
drop policy if exists "insert own analytics" on public.analytics_events;
create policy "insert own analytics" on public.analytics_events
  for insert with check (user_id is null or auth.uid() = user_id);
drop policy if exists "read own analytics" on public.analytics_events;
create policy "read own analytics" on public.analytics_events
  for select using (auth.uid() = user_id);

-- Tu Wrapped: tiempo de escucha medido con consentimiento.
-- La app guarda en el dispositivo y sincroniza estos eventos cuando hay
-- sesion e internet. La misma cancion en otra plataforma comparte
-- canonical_key (ISRC si existe; si no, artista normalizado + titulo),
-- asi los segundos de cada fuente se suman al agregarse por clave.
-- 'seconds' = 0 significa presencia marcada desde otra plataforma
-- (top o Me gusta autorizados), sin segundos conocidos ahi.
create table if not exists public.listen_events (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  canonical_key text not null,
  title text,
  artist text,
  genre text,
  seconds integer not null default 0 check (seconds >= 0),
  source text not null check (source in ('listening_top','spotify','youtube_music','sin_conexion')),
  played_at timestamptz not null default now(),
  created_at timestamptz not null default now()
);
create index if not exists listen_events_user_key_idx
  on public.listen_events (user_id, canonical_key);
alter table public.listen_events enable row level security;
drop policy if exists "own listen events read" on public.listen_events;
create policy "own listen events read" on public.listen_events
  for select using (auth.uid() = user_id);
drop policy if exists "own listen events insert" on public.listen_events;
create policy "own listen events insert" on public.listen_events
  for insert with check (auth.uid() = user_id);
drop policy if exists "own listen events delete" on public.listen_events;
create policy "own listen events delete" on public.listen_events
  for delete using (auth.uid() = user_id);
