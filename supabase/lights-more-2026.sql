-- More Christmas light displays for the 2026 season (added Dec 1, 2026).
-- Run once in Supabase → SQL Editor. Safe to re-run: existing displays are skipped.
-- At the end it looks up map pins for any display that doesn't have one yet (about a minute).

insert into public.light_displays (name, kind, address, area, starts, ends, hours, radio, price_text, description, tips, url, source) values
-- Listed with 2026 dates
('Nocatee Christmas Light Show', 'walk', '245 Nocatee Center Way, Ponte Vedra, FL 32081', 'pv', '2026-12-06', '2026-12-31', '6–9 PM nightly', null, 'Free',
 'A music-synced light show inside the Spray Water Park at Nocatee Town Center. Open to the public, not just residents.', 'Shows start on the hour. Park at Nocatee Town Center and walk over.', null, 'curated'),
('Candi''s Lighted D''Lites', 'house', '264 Arora Boulevard, Orange Park, FL 32073', 'clay', '2026-11-26', '2026-12-31', 'Nightly after dark', null, 'Free',
 'About 70,000 lights on one Orange Park home, one of the biggest house displays in Clay County.', 'Private home. Stay in your car or on the sidewalk.', null, 'curated'),
('Winding Brook Court Lights', 'house', '1253 Winding Brook Court, Middleburg, FL 32068', 'clay', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A Middleburg family display on a quiet cul-de-sac.', 'Private home. Please don''t block driveways.', null, 'curated'),
('Janiero Street Wonderland', 'house', '4412 Janiero Street, St. Augustine, FL 32084', 'sa', '2026-11-20', '2027-01-11', 'Nightly after dark', null, 'Free',
 'A St. Augustine home lit up from mid-November into January. An easy add-on to a Nights of Lights evening.', null, null, 'curated'),
('FazzTastic Light Show', 'house', '231 Deerfield Glen Drive, St. Augustine, FL 32086', 'sa', '2026-11-01', '2027-01-08', 'Nightly after dark', null, 'Free',
 'About 11,000 lights at a south St. Augustine home, running one of the longest seasons around.', null, null, 'curated'),
('Lights on Delcie', 'house', '917 Delcie Drive, St. Augustine, FL 32086', 'sa', '2026-11-29', '2027-01-01', 'Nightly after dark', null, 'Free',
 'Around 50,000 lights at a south St. Augustine home.', 'Private home. View from the street.', null, 'curated'),
('Old Town Trolley Nights of Lights Tour', 'ticketed', '10 West Castillo Drive, St. Augustine, FL 32084', 'sa', '2026-11-22', '2027-01-18', 'Evening tours, times vary', null, 'From about $73 for a trolley row of 1–4 guests',
 'A narrated trolley ride past the Nights of Lights displays, with no parking hunt downtown.', 'Book ahead on weekends. Bring a blanket on cold nights.', 'https://www.trolleytours.com/st-augustine', 'curated'),
('Downtown Fernandina Holiday Lights', 'walk', 'Centre Street, Fernandina Beach, FL 32034', 'amelia', '2026-11-25', '2026-12-31', 'Dusk nightly', null, 'Free',
 'Historic Centre Street is strung with thousands of white lights, with lit storefronts and decorated Victorian homes nearby.', 'Park near the marina and walk Centre Street. Stroller friendly.', 'https://www.ameliaisland.com/festivals-events/amelia-island-christmas/', 'curated'),
('Omni Amelia Island Shops Holiday Lights', 'walk', '6800 First Coast Highway, Fernandina Beach, FL 32034', 'amelia', '2026-11-27', '2026-12-31', 'Evenings', null, 'Free',
 'The village shops at Omni Amelia Island are lit for the season around a big Christmas tree.', null, 'https://www.ameliaisland.com/festivals-events/amelia-island-christmas/', 'curated'),
('Ritz-Carlton Amelia Island Christmas Tree', 'walk', '4750 Amelia Island Parkway, Fernandina Beach, FL 32034', 'amelia', '2026-11-25', '2026-12-31', 'Evenings', null, 'Free to look',
 'A 40-foot Christmas tree on the oceanfront lawn, with the entrance drive lined in white lights.', 'Valet or self-park, then walk out to the lawn.', null, 'curated'),
('St. Augustine Lighthouse Luminary Night', 'ticketed', '100 Red Cox Drive, St. Augustine, FL 32080', 'sa', '2026-12-02', '2026-12-02', '6–9 PM, one night only', null, 'See lighthouse website',
 'The lighthouse grounds glow with luminaries for one family evening.', null, 'https://www.staugustinelighthouse.org', 'curated'),
('Riverside Avondale Luminaria', 'street', '2623 Herschel Street, Jacksonville, FL 32204', 'jax', '2026-12-20', '2026-12-20', 'Dusk, one night only', null, 'Free',
 'Thousands of luminaria line the streets of historic Riverside and Avondale. A Jacksonville tradition for more than 35 years.', 'Walk it rather than drive. The Cummer Museum hosts its own luminaria walk the same evening.', null, 'curated'),
-- Returning home shows from recent local guides (2025 lists); dates are the usual season
('Southcreek Lights', 'house', '1749 Southcreek Drive, St. Johns, FL 32259', 'wgv', '2026-11-27', '2026-12-31', '5:30 PM–midnight', '103.1 FM', 'Free',
 'About 5,000 lights on 64 channels synced to around 30 Christmas songs. Featured on local TV for years.', 'Tune to 103.1 FM and watch from your car.', null, 'curated'),
('Lights on Grand Parke', 'house', '776 Grand Parke Drive, St. Johns, FL 32259', 'wgv', '2026-12-01', '2026-12-31', '6–10 PM nightly', '88.5 FM', 'Free (donations to a mission in Haiti)',
 'A music-synced show that raises money for Mercyland Christian Mission.', 'Tune to 88.5 FM.', null, 'curated'),
('Bridges Family Lights in Dolphin Cove', 'house', '3 Bonita Drive, Ponte Vedra Beach, FL 32082', 'pv', '2026-12-01', '2026-12-31', '6–10:30 PM nightly', null, 'Free',
 'A husband-and-wife display in Dolphin Cove with a North Pole mailbox for letters to Santa.', 'Bring the kids'' Santa letters for the mailbox.', null, 'curated'),
('Eagle Moon Lake Lights', 'house', '141 Eagle Moon Lake Drive, St. Augustine, FL 32092', 'wgv', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A World Golf Village area home featured in the Times-Union''s best holiday lights.', 'Private home. View from the street.', null, 'curated'),
('Loretto Road Light Show', 'house', '3258 Loretto Road, Jacksonville, FL 32223', 'jax', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A computer-controlled light show set to music in Mandarin.', null, null, 'curated'),
('Rivergate Drive Lights', 'house', '1423 Rivergate Drive, Jacksonville, FL', 'jax', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A Jacksonville home picked for the Times-Union''s best holiday lights.', 'Private home. View from the street.', null, 'curated'),
('Hawksmore Lane Lights', 'house', '14299 Hawksmore Lane, Jacksonville, FL', 'jax', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A Jacksonville home picked for the Times-Union''s best holiday lights.', 'Private home. View from the street.', null, 'curated'),
('Harborton Drive Lights', 'house', '12986 Harborton Drive, Jacksonville, FL', 'jax', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A Jacksonville home picked for the Times-Union''s best holiday lights.', 'Private home. View from the street.', null, 'curated'),
('Losco Road Walk-Thru Light Show', 'house', '5084 Losco Road, Jacksonville, FL 32257', 'jax', '2026-12-01', '2026-12-31', 'Nightly after dark', null, 'Free',
 'A walk-through display synced to music, which you can hear outside or on the radio from the street.', 'Tune in to the FM station they broadcast at the road.', null, 'curated')
on conflict (lower(name), lower(coalesce(address,''))) do nothing;

-- Put the new displays on the map (OpenStreetMap lookup, about 1 second each).
do $$
declare r record; g jsonb;
begin
  perform set_config('statement_timeout', '5min', true);
  perform set_config('search_path', 'public, extensions', true);
  for r in select id, address from public.light_displays where lat is null and address is not null limit 40 loop
    begin
      select content::jsonb into g from http((
        'GET', 'https://nominatim.openstreetmap.org/search?format=json&limit=1&countrycodes=us&q=' ||
               replace(replace(r.address, ' ', '+'), '&', '%26'),
        array[http_header('User-Agent', 'FirstCoastFamilies/1.0 (firstcoastfamilies.com)')], null, null)::http_request);
      if jsonb_array_length(g) > 0 and abs((g->0->>'lat')::float - 30.2) < 1.2 and abs((g->0->>'lon')::float + 81.5) < 1.2 then
        update public.light_displays set lat = (g->0->>'lat')::float, lng = (g->0->>'lon')::float where id = r.id;
      end if;
    exception when others then null;
    end;
    perform pg_sleep(1.1);
  end loop;
end $$;

select count(*) as total_displays, count(lat) as on_map from public.light_displays;
