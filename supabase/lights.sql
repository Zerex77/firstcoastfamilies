-- Christmas Lights Map (lights.html).
-- Run once in Supabase → SQL Editor. Safe to re-run: it skips seed rows that already exist.
-- After running, open admin.html → Christmas lights → "Pin missing locations" to put the seed displays on the map.

create table if not exists public.light_displays (
  id          uuid primary key default gen_random_uuid(),
  name        text not null check (length(name) between 1 and 140),
  kind        text not null check (kind in ('house','street','walk','ticketed')),
  address     text check (length(address) < 220),
  area        text check (area in ('jax','beaches','pv','wgv','sa','amelia','clay')),
  lat         double precision,
  lng         double precision,
  starts      date,
  ends        date,
  hours       text check (length(hours) < 120),
  radio       text check (length(radio) < 20),
  price_text  text check (length(price_text) < 120),
  description text check (length(description) < 700),
  tips        text check (length(tips) < 300),
  url         text check (url ~* '^https?://' and length(url) < 300),
  featured    boolean not null default false,
  source      text not null default 'community' check (source in ('curated','community')),
  created_at  timestamptz not null default now()
);
create unique index if not exists light_displays_name_addr on public.light_displays (lower(name), lower(coalesce(address,'')));

alter table public.light_displays enable row level security;
drop policy if exists "lights read"  on public.light_displays;
drop policy if exists "lights admin" on public.light_displays;
create policy "lights read"  on public.light_displays for select using (true);
create policy "lights admin" on public.light_displays for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Upvotes ("Lit!"). One per browser per display. Rows are private; counts come from the functions below.
create table if not exists public.light_votes (
  display_id uuid not null references public.light_displays(id) on delete cascade,
  voter      uuid not null,
  created_at timestamptz not null default now(),
  primary key (display_id, voter)
);
alter table public.light_votes enable row level security;
drop policy if exists "light votes admin" on public.light_votes;
create policy "light votes admin" on public.light_votes for all to authenticated using (public.is_admin()) with check (public.is_admin());

create or replace function public.light_vote_counts()
returns table (display_id uuid, votes bigint)
language sql stable security definer set search_path = public as $$
  select display_id, count(*) from public.light_votes group by display_id;
$$;

-- Adds the vote if it isn't there, removes it if it is. Returns the new count.
create or replace function public.light_toggle_vote(p_display uuid, p_voter uuid)
returns bigint
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from public.light_displays where id = p_display) then
    raise exception 'unknown display';
  end if;
  if exists (select 1 from public.light_votes where display_id = p_display and voter = p_voter) then
    delete from public.light_votes where display_id = p_display and voter = p_voter;
  else
    -- light brake on ballot stuffing: one browser id can't vote more than 60 times
    if (select count(*) from public.light_votes where voter = p_voter) >= 60 then
      raise exception 'vote limit';
    end if;
    insert into public.light_votes (display_id, voter) values (p_display, p_voter);
  end if;
  return (select count(*) from public.light_votes where display_id = p_display);
end $$;

grant execute on function public.light_vote_counts() to anon, authenticated;
grant execute on function public.light_toggle_vote(uuid, uuid) to anon, authenticated;

-- Remove displays a week after their last night, every morning.
select cron.unschedule('fcf-remove-past-lights') where exists (select 1 from cron.job where jobname = 'fcf-remove-past-lights');
select cron.schedule('fcf-remove-past-lights', '25 9 * * *', $$
  delete from public.light_displays where ends is not null and ends < (now() at time zone 'America/New_York')::date - 7;
$$);

-- ---------- 2026 season seed (displays with 2026 dates published by local guides, Nov 2026) ----------
insert into public.light_displays (name, kind, address, area, starts, ends, hours, radio, price_text, description, tips, url, source) values
('Blackhawk Bluff', 'street', '1435 Blackhawk Trail East, Jacksonville, FL 32225', 'jax', '2026-11-27', '2027-01-01', 'Dusk–10 PM', null, 'Free',
 'The whole neighborhood off Girvin Road hangs lights in its trees. A Jacksonville favorite for more than 15 years.', 'Drive through slowly with headlights low. Weekends get busy.', null, 'curated'),
('Arbor Glade Christmas Town', 'street', 'Backwind Drive, Jacksonville, FL 32258', 'jax', '2026-12-01', '2027-01-01', 'Dusk–10 PM', null, 'Free',
 'Free drive-through neighborhood display off Old St. Augustine Road, between I-95 and I-295.', null, null, 'curated'),
('Beauclerc Christmas Lights', 'house', '3710 Beauclerc Road, Jacksonville, FL 32257', 'jax', '2026-12-01', '2027-01-01', null, null, 'Free',
 'Over a million lights across an acre, with the house covered in lights and inflatables. Featured on The Great Christmas Light Fight.', 'You can walk or drive through.', null, 'curated'),
('Deck the Chairs', 'walk', 'Seawalk Pavilion, 75 1st Street North, Jacksonville Beach, FL', 'beaches', '2026-11-25', '2027-01-01', null, null, 'Free',
 'Lifeguard chairs decorated by local businesses and lit up around the Seawalk Pavilion. An award-winning beach tradition.', 'Park downtown and stroll. Easy with a stroller.', null, 'curated'),
('Spring Park Parade of Trees', 'walk', 'Spring Park, 106 St Johns Avenue, Green Cove Springs, FL 32043', 'clay', null, '2026-12-31', null, null, 'Free',
 'About 245 lit Christmas trees with themed decorations along the river park.', null, null, 'curated'),
('Smith''s Lights on Rue', 'house', '4930 Rue Street, Jacksonville, FL 32258', 'jax', '2026-11-26', '2027-01-01', null, null, 'Free',
 'A Mandarin family''s walk-through display, put on for the community.', null, null, 'curated'),
('Wiz Lights', 'house', '1252 Tumbleweed Drive, Orange Park, FL 32065', 'clay', '2026-12-01', '2027-01-01', null, null, 'Free',
 'Over 20,000 lights synced to holiday music.', null, 'https://wizlights.com', 'curated'),
('Christmas on Crystal Springs', 'house', '10580 Crystal Springs Road, Jacksonville, FL 32221', 'jax', '2026-12-01', '2027-01-01', null, null, 'Free',
 'Animated light display set to music at a Westside home.', null, null, 'curated'),
('Snapping Turtle Court Lights', 'house', '402 Snapping Turtle Court East, Atlantic Beach, FL 32233', 'beaches', '2026-12-01', '2026-12-31', null, null, 'Free',
 'About 60,000 lights, inflatables and holiday music.', 'Parking is tight. Park on Oceanwalk Drive West and walk over.', null, 'curated'),
('Joshua''s Christmas Lights', 'street', '1877 Penzance Parkway, Middleburg, FL 32068', 'clay', '2026-12-01', '2026-12-31', null, null, 'Free',
 'More than 10 houses light up together in honor of a neighbor''s son.', null, null, 'curated'),
('Biegun Family Lights', 'house', '6905 Simca Drive, Jacksonville, FL 32277', 'jax', '2026-12-01', '2027-01-01', null, null, 'Free',
 'Show set to music on a loop, with 6,000+ color-changing pixels, leaping arches and inflatables.', null, null, 'curated'),
('Reed Family Christmas Light Show', 'house', '216 Johns Glen Drive, St. Johns, FL 32259', 'wgv', '2026-12-01', '2026-12-31', null, null, 'Free',
 'Over 10,000 lights sequenced to 11 songs.', 'Please don''t block driveways.', null, 'curated'),
('Jack''s Christmas Light Spectacular', 'house', '4204 Garibaldi Avenue, Jacksonville, FL 32210', 'jax', '2026-12-01', '2027-01-01', '6–10 PM nightly, later Christmas week', '90.3 FM', 'Free (raises money for charity)',
 'Over 10,000 lights synced to 14 songs.', 'Tune your car radio to 90.3 FM.', null, 'curated'),
('Rathbone Drive Lights', 'house', '4826 Rathbone Drive, Jacksonville, FL 32257', 'jax', '2026-12-01', '2027-01-01', null, null, 'Free',
 'Lights set to music plus a small walk-through area. Bubbles on busy nights and a mailbox for letters to Santa.', 'Bring a letter for the Santa mailbox.', null, 'curated'),
('ZOOLights at Jacksonville Zoo', 'ticketed', '370 Zoo Parkway, Jacksonville, FL 32218', 'jax', null, null, 'Select nights; entry 6–7:30 or 7:30–9 PM', null, '$30, zoo members $20, 2 and under free',
 'Light tunnels, giant illuminated animals, interactive displays, treats and photos with Santa.', 'Timed entry. Book online and check which nights are open.', 'https://www.jacksonvillezoo.org', 'curated'),
('Glowing Gardens at Jacksonville Arboretum', 'ticketed', '1445 Millcoe Road, Jacksonville, FL 32225', 'jax', '2026-11-27', '2027-01-03', null, null, 'Adults $20, ages 3–13 $12, 2 and under free',
 'A ¾-mile walk-through light trail in the woods.', 'Advance tickets are cheaper than at the door.', null, 'curated'),
('Nights of Lights', 'walk', 'Plaza de la Constitucion, St. Augustine, FL 32084', 'sa', '2026-11-21', '2027-01-18', 'Dusk nightly', null, 'Free',
 'Three million white lights across historic downtown St. Augustine, thickest around the Plaza and the bayfront.', 'Use the free Park & Ride shuttles on peak nights. Weeknights are calmer.', 'https://www.visitstaugustine.com/events/nights-lights', 'curated'),
('City Christmas Tree, James Weldon Johnson Park', 'walk', '135 West Monroe Street, Jacksonville, FL 32202', 'jax', null, null, null, null, 'Free',
 'The City of Jacksonville''s big Christmas tree, lit downtown.', null, null, 'curated')
on conflict (lower(name), lower(coalesce(address,''))) do nothing;
