-- Autopilot: keeps the calendar current without anyone watching.
-- Run once in Supabase → SQL Editor. Safe to re-run.
--
-- Twice a day the database reads data/sweep.json from GitHub (written by the scheduled research task) and:
--   1. publishes new events marked "auto" (verified on the host's own page), queues everything else for review
--   2. updates times, dates and prices on events it already published
--   3. marks cancellations (cards show "Canceled" until the date passes)
--   4. pins new listings on the map from their address (OpenStreetMap)
--   5. removes events two days after they end
-- Every action is written to autopilot_log, shown in admin → Overview → Autopilot.

create extension if not exists http with schema extensions;

alter table public.listings add column if not exists repeat_days smallint[];          -- weekly repeats: 0 = Sunday … 6 = Saturday
alter table public.listings add column if not exists status      text check (status in ('cancelled','changed'));
alter table public.listings add column if not exists status_note text check (length(status_note) < 200);
alter table public.listings add column if not exists pinned      boolean not null default true;  -- false = still at the town centre
alter table public.listings add column if not exists auto        boolean not null default false; -- managed by autopilot

create table if not exists public.autopilot_log (
  id        bigserial primary key,
  at        timestamptz not null default now(),
  action    text not null,        -- run, added, updated, queued, cancelled, pinned, removed, error
  listing_id text,
  name      text,
  detail    text
);
create index if not exists autopilot_log_at on public.autopilot_log (at desc);
alter table public.autopilot_log enable row level security;
drop policy if exists "admin log" on public.autopilot_log;
create policy "admin log" on public.autopilot_log for select to authenticated using (public.is_admin());

-- Name used to spot duplicate places: lower case, letters and digits only, "the" and "and" dropped.
create or replace function public.fcf_norm_name(t text) returns text
language sql immutable as $$
  select regexp_replace(regexp_replace(lower(coalesce(t, '')), '\m(the|and)\M', '', 'g'), '[^a-z0-9]', '', 'g')
$$;

create or replace function public.fcf_autopilot()
returns json
language plpgsql security definer set search_path = public, extensions as $$
declare
  body jsonb; it jsonb; c jsonb; r record; g jsonb;
  today date := (now() at time zone 'America/New_York')::date;
  n_add int := 0; n_upd int := 0; n_q int := 0; n_cx int := 0; n_pin int := 0; n_del int := 0;
  lid text; v_end date; v_start date; v_days smallint[]; v_url text; v_img text; changed boolean;
begin
  -- Called from the site? Admins only. (The nightly schedule runs with no signed-in user.)
  if coalesce(current_setting('request.jwt.claims', true), '') <> '' and not public.is_admin() then
    raise exception 'admins only';
  end if;

  perform http_set_curlopt('CURLOPT_TIMEOUT', '20');
  begin
    select content::jsonb into body from http_get('https://raw.githubusercontent.com/Zerex77/firstcoastfamilies/main/data/sweep.json?t=' || extract(epoch from now())::bigint);
  exception when others then
    insert into autopilot_log(action, detail) values ('error', 'Could not read the sweep file: ' || sqlerrm);
    body := '{}'::jsonb;
  end;

  -- 1 + 2: new and changed events
  for it in select * from jsonb_array_elements(coalesce(body->'items', '[]'::jsonb)) loop
    lid := it->>'id';
    continue when lid is null or coalesce(it->>'name', '') = '' or lid !~ '^[a-z0-9-]{3,120}$';
    v_start := nullif(it->>'start', '')::date;
    v_end   := coalesce(nullif(it->>'end', '')::date, v_start);
    continue when v_end is not null and v_end < today;

    -- A new place whose name matches a place already on the site (same name, or one name starts with the other,
    -- e.g. "St. Augustine Alligator Farm" / "St. Augustine Alligator Farm Zoological Park") is a duplicate: skip it.
    if it->>'kind' = 'place' and not exists (select 1 from listings where id = lid) then
      select l.id, l.name into r from listings l
       where l.kind = 'place'
         and (fcf_norm_name(l.name) = fcf_norm_name(it->>'name')
              or (least(length(fcf_norm_name(l.name)), length(fcf_norm_name(it->>'name'))) >= 10
                  and (fcf_norm_name(it->>'name') like fcf_norm_name(l.name) || '%'
                       or fcf_norm_name(l.name) like fcf_norm_name(it->>'name') || '%')))
       limit 1;
      if found then
        if not exists (select 1 from autopilot_log where action = 'skipped' and listing_id = lid) then
          insert into autopilot_log(action, listing_id, name, detail) values ('skipped', lid, it->>'name', 'Already on the site as ' || r.name);
        end if;
        continue;
      end if;
    end if;

    v_days := case when jsonb_typeof(it->'days') = 'array'
                   then (select array_agg(d::smallint) from jsonb_array_elements_text(it->'days') d where d ~ '^[0-6]$') end;
    v_url := case when it->>'url' ~* '^https?://' then it->>'url' end;
    v_img := case when it->>'image' ~* '^https://' and length(it->>'image') < 500 then it->>'image' end;

    if exists (select 1 from listings where id = lid) then
      -- Only touch listings autopilot itself published; anything you added or edited by hand is left alone.
      select (start_date is distinct from v_start or end_date is distinct from v_end
              or time_text is distinct from nullif(it->>'time','') or price is distinct from nullif(it->>'price','')::numeric
              or venue is distinct from nullif(it->>'venue','') or repeat_days is distinct from v_days)
        into changed from listings where id = lid and auto;
      if coalesce(changed, false) then
        update listings set start_date = v_start, end_date = v_end, time_text = nullif(it->>'time',''),
               price = nullif(it->>'price','')::numeric, price_detail = coalesce(nullif(it->>'priceDetail',''), price_detail),
               venue = coalesce(nullif(it->>'venue',''), venue), repeat_days = v_days, url = coalesce(v_url, url),
               status = case when status = 'cancelled' then status else 'changed' end,
               status_note = coalesce(nullif(it->>'changeNote',''), 'Details updated'), updated_at = now(),
               pinned = case when venue is distinct from nullif(it->>'venue','') then false else pinned end
         where id = lid;
        insert into autopilot_log(action, listing_id, name, detail) values ('updated', lid, it->>'name', coalesce(it->>'changeNote', 'Dates, time, price or place changed'));
        n_upd := n_upd + 1;
      end if;
    elsif coalesce((it->>'auto')::boolean, false) then
      insert into listings (id, kind, name, county, area, venue, lat, lng, pinned, price, price_note, price_detail, hours, age_note, tips,
                            ages, io, start_date, end_date, time_text, description, tags, url, image_url, repeat_days, source, auto)
      values (lid,
              case when it->>'kind' in ('event','concert','place') then it->>'kind' else 'event' end,
              left(it->>'name', 140), nullif(it->>'county',''),
              case when it->>'area' in ('jax','beaches','pv','wgv','sa','amelia','clay') then it->>'area' end,
              nullif(it->>'venue',''), nullif(it->>'lat','')::double precision, nullif(it->>'lng','')::double precision,
              coalesce((it->>'pinned')::boolean, false),
              nullif(it->>'price','')::numeric, nullif(it->>'priceNote',''), nullif(it->>'priceDetail',''), nullif(it->>'hours',''),
              nullif(it->>'ageNote',''), nullif(it->>'tips',''),
              coalesce((select array_agg(a) from jsonb_array_elements_text(coalesce(it->'ages','[]')) a where a in ('tot','little','big','teen')), '{}'),
              case when it->>'io' in ('in','out') then it->>'io' end,
              v_start, v_end, nullif(it->>'time',''), nullif(it->>'desc',''),
              coalesce((select array_agg(t) from (select t from jsonb_array_elements_text(coalesce(it->'tags','[]')) t limit 4) x), '{}'),
              v_url, v_img, v_days, 'autopilot', true);
      insert into autopilot_log(action, listing_id, name, detail) values ('added', lid, it->>'name', coalesce(it->>'start','') || coalesce(' · ' || nullif(it->>'venue',''), ''));
      n_add := n_add + 1;
    elsif not exists (select 1 from submissions where sweep_key = lid) then
      insert into submissions (source, item, sweep_key) values ('sweep', it, lid);
      insert into autopilot_log(action, listing_id, name, detail) values ('queued', lid, it->>'name', 'Needs a quick look before it goes live');
      n_q := n_q + 1;
    end if;
  end loop;

  -- 3: cancellations  [{ "id": "...", "note": "Canceled for weather" }]
  for c in select * from jsonb_array_elements(coalesce(body->'cancellations', '[]'::jsonb)) loop
    update listings set status = 'cancelled', status_note = left(coalesce(c->>'note', 'Canceled by the host'), 190), updated_at = now()
     where id = c->>'id' and status is distinct from 'cancelled';
    if found then
      insert into autopilot_log(action, listing_id, name, detail)
        select 'cancelled', id, name, status_note from listings where id = c->>'id';
      n_cx := n_cx + 1;
    end if;
  end loop;

  -- 4: pin new listings from their address (OpenStreetMap allows about one lookup a second)
  for r in select id, name, venue from listings
            where not pinned and venue is not null and venue !~* 'to confirm' order by created_at desc limit 15 loop
    begin
      select content::jsonb into g from http((
        'GET', 'https://nominatim.openstreetmap.org/search?format=json&limit=1&countrycodes=us&q=' ||
               replace(replace(r.venue || case when r.venue ~* '\mFL\M|Florida' then '' else ', FL' end, ' ', '+'), '&', '%26'),
        array[http_header('User-Agent', 'FirstCoastFamilies/1.0 (firstcoastfamilies.com)')], null, null)::http_request);
      if jsonb_array_length(g) > 0 and abs((g->0->>'lat')::float - 30.2) < 1.2 and abs((g->0->>'lon')::float + 81.5) < 1.2 then
        update listings set lat = (g->0->>'lat')::float, lng = (g->0->>'lon')::float, pinned = true where id = r.id;
        insert into autopilot_log(action, listing_id, name, detail) values ('pinned', r.id, r.name, r.venue);
        n_pin := n_pin + 1;
      else
        update listings set pinned = true where id = r.id;   -- stop retrying; it shows in admin → Needs a location
      end if;
    exception when others then null;
    end;
    perform pg_sleep(1.1);
  end loop;

  -- 5: clear out events two days after they end
  with gone as (
    delete from listings where kind <> 'place' and coalesce(end_date, start_date) < today - 2 returning id, name
  ) select count(*) into n_del from gone;
  if n_del > 0 then insert into autopilot_log(action, detail) values ('removed', n_del || ' past event' || case when n_del = 1 then '' else 's' end); end if;

  -- changed badges fade after a week
  update listings set status = null, status_note = null where status = 'changed' and updated_at < now() - interval '7 days';

  insert into autopilot_log(action, detail)
    values ('run', format('%s added · %s updated · %s for review · %s canceled · %s pinned · %s removed', n_add, n_upd, n_q, n_cx, n_pin, n_del));
  delete from autopilot_log where at < now() - interval '120 days';
  return json_build_object('added', n_add, 'updated', n_upd, 'queued', n_q, 'cancelled', n_cx, 'pinned', n_pin, 'removed', n_del);
end $$;

revoke all on function public.fcf_autopilot() from public, anon;
grant execute on function public.fcf_autopilot() to authenticated;

-- Twice a day: 6:40 am and 6:40 pm Eastern (times below are UTC).
select cron.unschedule('fcf-autopilot') where exists (select 1 from cron.job where jobname = 'fcf-autopilot');
select cron.schedule('fcf-autopilot', '40 11,23 * * *', $$ select public.fcf_autopilot(); $$);

-- First run right now.
select public.fcf_autopilot();
