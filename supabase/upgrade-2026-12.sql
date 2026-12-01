-- December 2026 upgrade: photos on listings and light displays, and signed-in saves that sync across devices.
-- Run once in Supabase → SQL Editor. Safe to re-run.

alter table public.listings       add column if not exists image_url text check (image_url ~* '^https://' and length(image_url) < 500);
alter table public.light_displays add column if not exists image_url text check (image_url ~* '^https://' and length(image_url) < 500);

-- Each signed-in family's saved events and places.
create table if not exists public.user_saves (
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  listing_id text not null check (length(listing_id) < 200),
  created_at timestamptz not null default now(),
  primary key (user_id, listing_id)
);
alter table public.user_saves enable row level security;
drop policy if exists "own saves" on public.user_saves;
create policy "own saves" on public.user_saves for all to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
