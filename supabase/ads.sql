-- Ads system: a product catalog advertisers buy from (advertise.html) and orders you manage in admin → Ads.
-- Run once in Supabase → SQL Editor, after monetize.sql. Safe to re-run (keeps your edited prices and links).

-- 1) What you sell
create table if not exists public.ad_products (
  id          text primary key check (id ~ '^[a-z0-9-]{2,40}$'),
  kind        text not null check (kind in ('featured','sponsor_lights','sponsor_home','sponsor_camps','camp_featured')),
  name        text not null check (length(name) between 1 and 80),
  blurb       text check (length(blurb) < 400),
  price_cents integer not null check (price_cents >= 0),
  unit        text check (length(unit) < 40),               -- shown after the price: "per week", "for the season"
  weeks       integer check (weeks between 1 and 104),      -- default run length; null = until season_end
  season_end  date,                                         -- for seasonal spots (Lights Map ends Jan 1)
  pay_url     text check (pay_url is null or (pay_url ~* '^https://' and length(pay_url) < 400)),  -- Stripe Payment Link
  active      boolean not null default true,
  sort        integer not null default 0
);
alter table public.ad_products enable row level security;
drop policy if exists "ad products read"  on public.ad_products;
drop policy if exists "ad products admin" on public.ad_products;
create policy "ad products read"  on public.ad_products for select using (active or public.is_admin());
create policy "ad products admin" on public.ad_products for all to authenticated using (public.is_admin()) with check (public.is_admin());

insert into public.ad_products (id, kind, name, blurb, price_cents, unit, weeks, season_end, sort) values
  ('featured-week',  'featured',       'Featured listing · 1 week',  'Your event or place gets a gold ★ and the top spot in Today, Events and Places, with a highlighted card.', 4000, 'per week', 1, null, 10),
  ('featured-month', 'featured',       'Featured listing · 4 weeks', 'Same as above for four weeks, at a better rate. Best for camps, classes, party venues and play spaces.', 15000, 'for 4 weeks', 4, null, 20),
  ('lights-sponsor', 'sponsor_lights', 'Christmas Lights Map sponsor', '"Presented by" banner on the Lights Map plus your own gold ★ pin and pop-up with your link, through New Year''s Day.', 35000, 'for the season', null, '2027-01-01', 30),
  ('home-sponsor',   'sponsor_home',   'Today page sponsor', '"Today is brought to you by…" on the Today planner, the first screen every visitor sees.', 20000, 'per month', 4, null, 40),
  ('camps-sponsor',  'sponsor_camps',  'Camp guide sponsor', '"Presented by" banner at the top of the camp guide through camp season (January–August).', 50000, 'for the season', null, '2027-08-31', 50),
  ('camp-featured',  'camp_featured',  'Featured camp', 'Your camp gets a gold ★ and a top spot in the camp guide for the season. Basic camp listings stay free.', 7500, 'per camp, per season', null, '2027-08-31', 60)
on conflict (id) do nothing;

-- 2) Orders: one per ad someone asks for (or you add by hand)
create table if not exists public.ad_orders (
  id           uuid primary key default gen_random_uuid(),
  created_at   timestamptz not null default now(),
  product_id   text references public.ad_products(id) on delete set null,
  status       text not null default 'requested' check (status in ('requested','approved','paid','active','ended','cancelled')),
  business     text not null check (length(business) between 1 and 150),
  contact_name text check (length(contact_name) < 120),
  email        text not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' and length(email) < 200),
  phone        text check (length(phone) < 40),
  website      text check (website is null or (website ~* '^https?://' and length(website) < 400)),
  tagline      text check (length(tagline) <= 140),
  logo_url     text check (logo_url is null or (logo_url ~* '^https://' and length(logo_url) < 500)),
  address      text check (length(address) < 220),
  listing_id   text,                                        -- the listing to feature, when it's on the site
  listing_name text check (length(listing_name) < 200),     -- what they typed, if it isn't listed yet
  starts       date,
  ends         date,
  message      text check (length(message) < 1500),
  paid_at      timestamptz,
  admin_note   text check (length(admin_note) < 1000),
  sponsor_id   uuid
);
alter table public.ad_orders enable row level security;
drop policy if exists "ad orders insert" on public.ad_orders;
drop policy if exists "ad orders admin"  on public.ad_orders;
create policy "ad orders insert" on public.ad_orders for insert to anon, authenticated
  with check (status = 'requested' and paid_at is null and sponsor_id is null and admin_note is null);
create policy "ad orders admin"  on public.ad_orders for all to authenticated using (public.is_admin()) with check (public.is_admin());
create index if not exists ad_orders_status on public.ad_orders (status, created_at desc);

grant select on public.ad_products to anon, authenticated;
grant all on public.ad_products to authenticated;
grant insert on public.ad_orders to anon, authenticated;
grant all on public.ad_orders to authenticated;

alter table public.sponsors add column if not exists order_id uuid;
alter table public.listings add column if not exists featured_order uuid;

-- 3) Daily tidy-up: featured stars come off, finished orders are marked ended
create or replace function public.fcf_expire_featured()
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  update listings set sponsored = false where sponsored and featured_until is not null and featured_until < current_date;
  get diagnostics n = row_count;
  update ad_orders set status = 'ended' where status = 'active' and ends is not null and ends < current_date;
  return n;
end $$;
revoke all on function public.fcf_expire_featured() from public, anon, authenticated;

select 'Ads system ready' as result, (select count(*) from public.ad_products) as products;
