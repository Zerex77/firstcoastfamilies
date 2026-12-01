-- Photos for everything: upgrades the automatic photo finder (supabase/photos-auto.sql) to also search
-- Wikimedia Commons, so every place, event and public light display ends up with a photo.
-- Run once in Supabase → SQL Editor. Safe to re-run. Then it keeps running every 3 hours by itself.
--
-- Order tried for each listing without a photo (or with only a PNG graphic):
--   1. the host page's share photo
--   2. places: the Wikipedia photo for that place (article must be located in Northeast Florida)
--   3. Wikimedia Commons photos of the place or venue by name
--   4. a Wikimedia Commons photo of the kind of activity (storytime, beach, Santa, 5K, theater…), so no card is left bare
-- Commons photos are free to use with credit; cards show "Photo: Wikimedia Commons" linking to the file.

create extension if not exists http with schema extensions;
set statement_timeout = '10min';
create table if not exists public.autopilot_log (
  id bigserial primary key, at timestamptz not null default now(), action text not null, listing_id text, name text, detail text);
alter table public.autopilot_log enable row level security;
drop policy if exists "admin log" on public.autopilot_log;
create policy "admin log" on public.autopilot_log for select to authenticated using (public.is_admin());
alter table public.listings       add column if not exists photo_checked timestamptz;
alter table public.light_displays add column if not exists image_url text check (image_url ~* '^https://' and length(image_url) < 500);
alter table public.light_displays add column if not exists photo_checked timestamptz;

-- One Commons search → the best landscape JPEG, as a 960px link with its credit tag. Internal helper.
create or replace function public.fcf_commons_photo(q text)
returns text
language plpgsql security definer set search_path = public, extensions as $$
declare j jsonb; pg jsonb; ii jsonb;
begin
  if coalesce(trim(q), '') = '' then return null; end if;
  select content::jsonb into j from http((
    'GET', 'https://commons.wikimedia.org/w/api.php?action=query&format=json&generator=search&gsrnamespace=6&gsrlimit=10&prop=imageinfo&iiprop=url%7Cmime%7Csize&iiurlwidth=960&gsrsearch='
           || replace(replace(replace(replace(q, '&', 'and'), '#', ''), '?', ''), ' ', '+'),
    array[http_header('User-Agent', 'FirstCoastFamilies/1.0 (firstcoastfamilies.com)')], null, null)::http_request);
  for pg in select value from jsonb_each(coalesce(j->'query'->'pages', '{}'::jsonb)) order by (value->>'index')::int loop
    ii := pg->'imageinfo'->0;
    continue when ii is null or ii->>'mime' <> 'image/jpeg' or ii->>'thumburl' is null;
    continue when (ii->>'width')::int < 800 or (ii->>'width')::int < (ii->>'height')::int;           -- landscape, decent size
    continue when pg->>'title' ~* 'logo|map|seal|flag|diagram|plan|chart|sign|poster|portrait|headshot|scan|document|aerial view of';
    return (ii->>'thumburl') || '#wm=' || replace(substring(pg->>'title' from 6), ' ', '_');
  end loop;
  return null;
exception when others then return null;
end $$;
revoke all on function public.fcf_commons_photo(text) from public, anon, authenticated;

-- What kind of activity is this? → a Commons search for a fitting, people-light photo.
create or replace function public.fcf_activity_query(t text)
returns text language sql immutable as $$
  select case
    when t ~* 'christmas light|holiday light|zoolights|luminar|glowing' then 'Christmas lights display night'
    when t ~* 'santa|breakfast with' then 'Christmas tree ornaments decorations'
    when t ~* 'christmas|holiday|nutcracker|carol|hanukkah|menorah' then 'Christmas decorations wreath'
    when t ~* 'storytime|story time|library|lapsit|read' then 'children''s library books shelves'
    when t ~* 'sensory|trampoline|jump|indoor play|bounce' then 'trampoline park'
    when t ~* '5k|run\M|race|dash|marathon' then 'fun run runners road race'
    when t ~* 'bike|bicycle' then 'bicycles parked'
    when t ~* 'cruise|boat|kayak|paddl' then 'Cumberland Island wild horses'
    when t ~* 'beach|surf|pier' then 'Jacksonville Beach Florida'
    when t ~* 'splash' then 'splash pad fountain'
    when t ~* 'zoo|animal|farm|wildlife|alligator' then 'giraffe zoo'
    when t ~* 'museum|history|fort|exhibit' then 'St. Augustine Florida historic'
    when t ~* 'theat|show|ballet|musical|puppet|stage|dinner' then 'theatre stage curtain'
    when t ~* 'cook|baking|candy|chocolate' then 'baking cookies'
    when t ~* 'craft|art\M|paint|class|camp|stem|science' then 'children art supplies crayons'
    when t ~* 'garden|arboretum|trail|nature|hike|preserve|reserve' then 'Florida nature trail boardwalk'
    when t ~* 'playground|park' then 'playground slide'
    else 'family day out Florida park'
  end $$;

create or replace function public.fcf_find_photos(p_limit int default 20)
returns int
language plpgsql security definer set search_path = public, extensions as $$
declare
  r record; body text; img text; j jsonb; pg jsonb; n int := 0; nm text; ven text;
  today date := (now() at time zone 'America/New_York')::date;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' and not public.is_admin() then
    raise exception 'admins only';
  end if;
  perform http_set_curlopt('CURLOPT_TIMEOUT', '8');

  -- Listings: events soonest first, then places.
  for r in
    select id, kind, name, url, venue, description, tags from listings
     where (image_url is null or image_url ~* '\.png([?#]|$)')
       and (kind = 'place' or coalesce(end_date, start_date) >= today)
       and (photo_checked is null or photo_checked < now() - interval '14 days')
     order by (kind = 'place'), coalesce(start_date, today)
     limit greatest(1, least(p_limit, 40))
  loop
    img := null; body := null;
    nm  := regexp_replace(r.name, '\s[–—-]\s.*$', '');
    ven := split_part(coalesce(r.venue, ''), ',', 1);

    -- 1. host page share photo (skipped for concerts: those are usually performer photos)
    if r.kind <> 'concert' and r.url ~* '^https://' then
      begin
        select content into body from http((
          'GET', r.url, array[http_header('User-Agent', 'Mozilla/5.0 (compatible; FirstCoastFamilies/1.0; +https://firstcoastfamilies.com)')], null, null)::http_request);
      exception when others then body := null;
      end;
      if body is not null then
        img := substring(body from '<meta[^>]+property=["'']og:image(?::secure_url)?["''][^>]*content=["'']([^"'']+)');
        if img is null then img := substring(body from '<meta[^>]+content=["'']([^"'']+)["''][^>]*property=["'']og:image'); end if;
        if img is null then img := substring(body from '<meta[^>]+name=["'']twitter:image["''][^>]*content=["'']([^"'']+)'); end if;
        if img is not null then
          img := replace(img, '&amp;', '&');
          if img like '//%' then img := 'https:' || img; end if;
          if img like '/%' then img := substring(r.url from '^https://[^/]+') || img; end if;
          if img !~* '^https://' or img ~* '\.svg|logo|favicon|icon|placeholder|dummy|\.png([?#]|$)' or length(img) >= 480 then img := null; end if;
        end if;
      end if;
    end if;

    -- 2. places: Wikipedia, only when the article sits in Northeast Florida
    if img is null and r.kind = 'place' then
      begin
        select content::jsonb into j from http_get(
          'https://en.wikipedia.org/w/api.php?action=query&format=json&generator=search&gsrlimit=3&prop=pageimages%7Ccoordinates&piprop=thumbnail%7Cname&pithumbsize=960&gsrsearch='
          || replace(replace(nm, '&', 'and'), ' ', '+') || '+Florida');
        for pg in select value from jsonb_each(coalesce(j->'query'->'pages', '{}'::jsonb)) order by (value->>'index')::int loop
          if pg->'thumbnail' is not null and pg->'coordinates' is not null
             and abs((pg->'coordinates'->0->>'lat')::float - 30.2) < 1.2 and abs((pg->'coordinates'->0->>'lon')::float + 81.5) < 1.2
             and coalesce(pg->>'pageimage', '') !~* '\.svg|map|logo|seal|flag|locator' then
            img := (pg->'thumbnail'->>'source') || '#wm=' || replace(pg->>'pageimage', ' ', '_');
            exit;
          end if;
        end loop;
      exception when others then null;
      end;
    end if;

    -- 3. Commons photos of the place, or of the event's venue (not for concerts)
    if img is null and r.kind = 'place' then img := fcf_commons_photo(nm || ' Florida'); end if;
    if img is null and r.kind = 'event' and length(ven) > 5 and ven !~* 'to confirm' then img := fcf_commons_photo(ven || ' Florida'); end if;

    -- 4. a photo of the kind of activity
    if img is null then
      img := fcf_commons_photo(fcf_activity_query(r.name || ' ' || coalesce(array_to_string(r.tags, ' '), '') || ' ' || coalesce(r.description, '')));
    end if;

    if img is not null and length(img) < 500 then
      update listings set image_url = img, photo_checked = now() where id = r.id;
      insert into autopilot_log(action, listing_id, name, detail)
        values ('photo', r.id, r.name, case when img like '%#wm=%' then 'From Wikimedia' else 'From the host''s page' end);
      n := n + 1;
    else
      update listings set photo_checked = now() where id = r.id;
    end if;
    perform pg_sleep(0.4);
  end loop;

  -- Christmas lights map: public displays by name, homes get a general holiday-lights photo.
  for r in
    select id, name, kind from light_displays
     where image_url is null and (photo_checked is null or photo_checked < now() - interval '14 days')
     limit 20
  loop
    img := null;
    if r.kind in ('walk', 'ticketed') then img := fcf_commons_photo(r.name || ' Florida'); end if;
    if img is null then img := fcf_commons_photo(case when r.kind = 'street' then 'Christmas lights neighborhood houses night' else 'Christmas lights house night' end); end if;
    update light_displays set image_url = img, photo_checked = now() where id = r.id;
    if img is not null then
      insert into autopilot_log(action, name, detail) values ('photo', r.name, 'Lights map · From Wikimedia');
      n := n + 1;
    end if;
    perform pg_sleep(0.4);
  end loop;

  return n;
end $$;

revoke all on function public.fcf_find_photos(int) from public, anon;
grant execute on function public.fcf_find_photos(int) to authenticated;

select cron.unschedule('fcf-find-photos') where exists (select 1 from cron.job where jobname = 'fcf-find-photos');
select cron.schedule('fcf-find-photos', '20 */3 * * *', $$ select public.fcf_find_photos(25); $$);

-- Retry everything now, including listings checked earlier that found nothing.
update public.listings set photo_checked = null where image_url is null or image_url ~* '\.png([?#]|$)';
select public.fcf_find_photos(40) as photos_added;
