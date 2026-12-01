-- Money features: sponsors (Lights Map, home page, camp guide), featured listings that expire,
-- ticket links that earn a commission, and a camp guide.
-- Run once in Supabase → SQL Editor. Safe to re-run.

-- 1) Listings: ticket link + featured end date (camps are events tagged "Camp")
alter table public.listings add column if not exists booking_url text;
alter table public.listings add column if not exists featured_until date;
alter table public.listings drop constraint if exists listings_booking_url_check;
alter table public.listings add constraint listings_booking_url_check
  check (booking_url is null or booking_url = 'none' or (booking_url ~* '^https://' and length(booking_url) < 600));

-- 2) Site settings the admin page can change (affiliate IDs, prices shown to businesses)
create table if not exists public.site_settings (
  key        text primary key check (key ~ '^[a-z_]{2,40}$'),
  value      text check (length(value) < 300),
  updated_at timestamptz not null default now()
);
alter table public.site_settings enable row level security;
drop policy if exists "settings read"  on public.site_settings;
drop policy if exists "settings admin" on public.site_settings;
create policy "settings read"  on public.site_settings for select using (true);
create policy "settings admin" on public.site_settings for all to authenticated using (public.is_admin()) with check (public.is_admin());
insert into public.site_settings (key, value) values
  ('viator_pid', ''), ('viator_mcid', ''), ('gyg_partner_id', '')
on conflict (key) do nothing;

-- 3) Sponsors
create table if not exists public.sponsors (
  id         uuid primary key default gen_random_uuid(),
  slot       text not null check (slot in ('lights','home','camps')),
  name       text not null check (length(name) between 1 and 80),
  tagline    text check (length(tagline) <= 140),
  url        text check (url is null or (url ~* '^https?://' and length(url) < 400)),
  logo_url   text check (logo_url is null or (logo_url ~* '^https://' and length(logo_url) < 500)),
  address    text check (length(address) < 220),
  lat        double precision,
  lng        double precision,
  starts     date,
  ends       date,
  created_at timestamptz not null default now()
);
alter table public.sponsors enable row level security;
drop policy if exists "sponsors read"  on public.sponsors;
drop policy if exists "sponsors admin" on public.sponsors;
create policy "sponsors read"  on public.sponsors for select using (true);
create policy "sponsors admin" on public.sponsors for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- 4) Featured listings switch off by themselves when their paid time ends (daily, 1:05 am ET)
create or replace function public.fcf_expire_featured()
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update listings set sponsored = false where sponsored and featured_until is not null and featured_until < current_date;
  get diagnostics n = row_count;
  return n;
end $$;
revoke all on function public.fcf_expire_featured() from public, anon, authenticated;

select cron.unschedule('fcf-expire-featured') where exists (select 1 from cron.job where jobname = 'fcf-expire-featured');
select cron.schedule('fcf-expire-featured', '5 6 * * *', $$ select public.fcf_expire_featured(); $$);

select 'Money features ready' as result;
