-- Better map pins for Christmas light displays.
-- OpenStreetMap doesn't know many Florida house numbers, so this tries the U.S. Census
-- address lookup first (built for house addresses), then OpenStreetMap, then the street alone.
-- Run once in Supabase → SQL Editor. It creates fcf_pin_lights() (the admin "Pin missing
-- locations" button now uses it) and pins every display that's missing a location.

create extension if not exists http with schema extensions;

create or replace function public.fcf_pin_lights()
returns jsonb
language plpgsql security definer set search_path = public, extensions as $$
declare
  r record; g jsonb; a text; street text; v_lat float; v_lng float;
  n_ok int := 0; missing text[] := '{}';
begin
  if auth.uid() is not null and not public.is_admin() then
    raise exception 'admins only';
  end if;
  for r in select id, name, address from light_displays where lat is null and address is not null order by created_at limit 40 loop
    v_lat := null; v_lng := null;
    -- drop a leading place name like "Seawalk Pavilion, 75 1st Street North, ..."
    a := regexp_replace(r.address, '^[^0-9,]*[A-Za-z][^0-9,]*,\s*(?=\d)', '');
    begin
      -- 1) U.S. Census geocoder
      select content::jsonb into g from http_get(
        'https://geocoding.geo.census.gov/geocoder/locations/onelineaddress?benchmark=Public_AR_Current&format=json&address=' ||
        replace(replace(replace(a || case when a ~* '\mFL\M|Florida' then '' else ', FL' end, '&', '%26'), '#', '%23'), ' ', '+'));
      if jsonb_array_length(g->'result'->'addressMatches') > 0 then
        v_lng := (g->'result'->'addressMatches'->0->'coordinates'->>'x')::float;
        v_lat := (g->'result'->'addressMatches'->0->'coordinates'->>'y')::float;
      end if;
    exception when others then null;
    end;
    if v_lat is null then
      -- 2) OpenStreetMap, full address, then the street without the house number
      foreach street in array array[a, regexp_replace(a, '^\d+\s+', '')] loop
        exit when v_lat is not null;
        begin
          perform pg_sleep(1.1);
          select content::jsonb into g from http((
            'GET', 'https://nominatim.openstreetmap.org/search?format=json&limit=1&countrycodes=us&q=' ||
                   replace(replace(street || case when street ~* '\mFL\M|Florida' then '' else ', FL' end, '&', '%26'), ' ', '+'),
            array[http_header('User-Agent', 'FirstCoastFamilies/1.0 (firstcoastfamilies.com)')], null, null)::http_request);
          if jsonb_array_length(g) > 0 then
            v_lat := (g->0->>'lat')::float; v_lng := (g->0->>'lon')::float;
          end if;
        exception when others then null;
        end;
      end loop;
    end if;
    if v_lat is not null and abs(v_lat - 30.2) < 1.2 and abs(v_lng + 81.5) < 1.2 then
      update light_displays set lat = v_lat, lng = v_lng where id = r.id;
      n_ok := n_ok + 1;
    else
      missing := missing || r.name;
    end if;
  end loop;
  return jsonb_build_object('pinned', n_ok, 'missing', to_jsonb(missing));
end $$;

revoke all on function public.fcf_pin_lights() from public, anon;
grant execute on function public.fcf_pin_lights() to authenticated;

set statement_timeout = '5min';
select public.fcf_pin_lights() as result;
