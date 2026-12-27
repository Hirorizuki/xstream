-- ==========================================
-- 1. Existing User Tables
-- ==========================================
create table if not exists public.watchlist (
  id uuid primary key default gen_random_uuid(),
  firebase_uid text not null,
  anime_id text not null,
  title text not null,
  poster text,
  status text default 'PLANNING',
  created_at timestamptz default now(),
  unique(firebase_uid, anime_id)
);

create table if not exists public.favorites (
  id uuid primary key default gen_random_uuid(),
  firebase_uid text not null,
  anime_id text not null,
  title text not null,
  poster text,
  created_at timestamptz default now(),
  unique(firebase_uid, anime_id)
);

create table if not exists public.watch_history (
  id uuid primary key default gen_random_uuid(),
  firebase_uid text not null,
  anime_id text not null,
  anime_title text not null,
  poster text,
  episode_id text not null,
  episode_number text not null,
  position_seconds integer default 0,
  duration_seconds integer default 0,
  updated_at timestamptz default now(),
  unique(firebase_uid, anime_id)
);

create index if not exists idx_watchlist_uid on public.watchlist(firebase_uid);
create index if not exists idx_favorites_uid on public.favorites(firebase_uid);
create index if not exists idx_history_uid on public.watch_history(firebase_uid);

-- ==========================================
-- 2. Poster Cache Table (for server.js L2)
-- ==========================================
create table if not exists public.poster_cache (
  title_key text primary key,
  title text not null,
  image_url text,
  source text default 'anilist',
  updated_at timestamptz default now()
);

create index if not exists idx_poster_cache_updated_at on public.poster_cache(updated_at desc);

alter table public.poster_cache enable row level security;

drop policy if exists "Allow read poster_cache" on public.poster_cache;
create policy "Allow read poster_cache"
on public.poster_cache
for select
to anon, authenticated
using (true);

drop policy if exists "Allow insert poster_cache" on public.poster_cache;
create policy "Allow insert poster_cache"
on public.poster_cache
for insert
to anon, authenticated
with check (true);

drop policy if exists "Allow update poster_cache" on public.poster_cache;
create policy "Allow update poster_cache"
on public.poster_cache
for update
to anon, authenticated
using (true)
with check (true);

-- ==========================================
-- 3. Row Level Security (wajib)
-- Aktifkan dulu: Authentication > Third-Party Auth > Firebase
-- (project id: xstream-3faa7).
-- ==========================================
do $$
declare t text;
begin
  foreach t in array array['watchlist', 'favorites', 'watch_history'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists owner_all on public.%I', t);
    execute format($p$
      create policy owner_all on public.%I for all to anon, authenticated
      using (auth.jwt()->>'iss' = 'https://securetoken.google.com/xstream-3faa7'
             and auth.jwt()->>'sub' = firebase_uid)
      with check (auth.jwt()->>'iss' = 'https://securetoken.google.com/xstream-3faa7'
             and auth.jwt()->>'sub' = firebase_uid)
    $p$, t);
  end loop;
end $$;

-- ==========================================
-- 4. Salinan daftar komunitas
-- Sumber utama tetap Firestore. Hanya super admin yang boleh menulis.
-- ==========================================
create table if not exists public.community_channels (
  id text primary key,
  name text not null,
  slug text not null,
  description text default '',
  type text default 'custom',
  write_role text default 'all',
  sort_order bigint default 0,
  created_at timestamptz default now()
);

alter table public.community_channels enable row level security;

drop policy if exists super_admin_all on public.community_channels;
create policy super_admin_all on public.community_channels
for all to anon, authenticated
using (
  auth.jwt()->>'iss' = 'https://securetoken.google.com/xstream-3faa7'
  and auth.jwt()->>'email' = 'blood.demon.cry@gmail.com'
  and auth.jwt()->>'email_verified' = 'true'
)
with check (
  auth.jwt()->>'iss' = 'https://securetoken.google.com/xstream-3faa7'
  and auth.jwt()->>'email' = 'blood.demon.cry@gmail.com'
  and auth.jwt()->>'email_verified' = 'true'
);
