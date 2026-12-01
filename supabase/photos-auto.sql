-- Automatic photos: every 3 hours the database looks for a photo for listings that don't have one.
-- Run once in Supabase → SQL Editor. Safe to re-run.
--   Events: the share photo on the host's own page (og:image / twitter:image).
--   Places: the same, then Wikipedia's photo for that place (only if the article is located in Northeast Florida), credited on the card.
-- Concerts are skipped so performer photos don't end up on cards. Each listing is tried at most once every 14 days.
-- Results show in admin → Overview → Autopilot.

create extension if not exists http with schema extensions;
alter table public.listings add column if not exists photo_checked timestamptz;

create or replace function public.fcf_find_photos(p_limit int default 20)
returns int
language plpgsql security definer set search_path = public, extensions as $$
declare
  r record; body text; img text; j jsonb; pg jsonb; n int := 0;
  today date := (now() at time zone 'America/New_York')::date;
begin
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' and not public.is_admin() then
    raise exception 'admins only';
  end if;
  perform http_set_curlopt('CURLOPT_TIMEOUT', '8');

  for r in
    select id, kind, name, url from listings
     where (image_url is null or image_url ~* '\.png([?#]|$)')
       and kind <> 'concert'
       and (kind = 'place' or coalesce(end_date, start_date) >= today)
       and (photo_checked is null or photo_checked < now() - interval '14 days')
     order by (kind = 'place'), coalesce(start_date, today)
     limit greatest(1, least(p_limit, 40))
  loop
    img := null; body := null;

    -- 1. the host page's share photo
    if r.url ~* '^https://' then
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

    -- 2. places: Wikipedia, only when the article is located in Northeast Florida
    if img is null and r.kind = 'place' then
      begin
        select content::jsonb into j from http_get(
          'https://en.wikipedia.org/w/api.php?action=query&format=json&generator=search&gsrlimit=3&prop=pageimages%7Ccoordinates&piprop=thumbnail%7Cname&pithumbsize=960&gsrsearch='
          || replace(replace(regexp_replace(r.name, '\s[–—-]\s.*$', ''), '&', 'and'), ' ', '+') || '+Florida');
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

    if img is not null and length(img) < 500 then
      update listings set image_url = img, photo_checked = now() where id = r.id;
      insert into autopilot_log(action, listing_id, name, detail) values ('photo', r.id, r.name, case when img like '%#wm=%' then 'From Wikipedia' else 'From the host''s page' end);
      n := n + 1;
    else
      update listings set photo_checked = now() where id = r.id;
    end if;
    perform pg_sleep(0.5);
  end loop;
  return n;
end $$;

revoke all on function public.fcf_find_photos(int) from public, anon;
grant execute on function public.fcf_find_photos(int) to authenticated;

select cron.unschedule('fcf-find-photos') where exists (select 1 from cron.job where jobname = 'fcf-find-photos');
select cron.schedule('fcf-find-photos', '20 */3 * * *', $$ select public.fcf_find_photos(20); $$);

-- First pass right now (up to 40 listings; takes a minute or two).
select public.fcf_find_photos(40) as photos_added;
