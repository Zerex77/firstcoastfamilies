-- The Dec 3, 2026 research run added 23 places that were already on the site under older ids.
-- This keeps the original listing (with its photo, tickets link and any edits you made), copies over
-- hours or a photo only where the original has none, then removes the duplicate and clears it from Review.
-- Run once in Supabase → SQL Editor. Safe to re-run.

with pairs(dup, keep) as (values
  ('place-jacksonville-zoo',                'jax-zoo'),
  ('place-st-augustine-alligator-farm',     'alligator-farm'),
  ('place-st-augustine-lighthouse',         'st-aug-lighthouse'),
  ('place-castillo-de-san-marcos',          'castillo'),
  ('place-fort-matanzas',                   'fort-matanzas-national-monument'),
  ('place-fort-clinch-state-park',          'fort-clinch'),
  ('place-kingsley-plantation',             'kingsley-plantation'),
  ('place-tree-hill-nature-center',         'tree-hill'),
  ('place-jacksonville-arboretum',          'jax-arboretum'),
  ('place-gtm-reserve-visitor-center',      'gtm-visitor-center'),
  ('place-beaches-museum',                  'beaches-museum'),
  ('place-amelia-island-museum-of-history', 'amelia-island-museum-of-history'),
  ('place-hanna-park',                      'hanna-park'),
  ('place-huguenot-memorial-park',          'huguenot-park'),
  ('place-anastasia-state-park',            'anastasia-state-park'),
  ('place-fort-mose-historic-state-park',   'fort-mose-historic-state-park'),
  ('place-treaty-park',                     'treaty-park'),
  ('place-sjc-ocean-pier-park',             'st-johns-county-ocean-pier-park'),
  ('place-vilano-beachfront-park',          'vilano-beachfront-park'),
  ('place-micklers-landing-beachfront-park','micklers-landing-beachfront-park'),
  ('place-alpine-groves-park',              'alpine-groves-park'),
  ('place-main-beach-park-fernandina',      'main-beach-park-fernandina'),
  ('place-the-little-social-ponte-vedra',   'the-little-social')
),
fill as (
  update public.listings k
     set hours     = coalesce(k.hours, d.hours),
         image_url = coalesce(k.image_url, d.image_url)
    from pairs p join public.listings d on d.id = p.dup
   where k.id = p.keep
  returning k.id
),
gone as (
  delete from public.listings d
   using pairs p
   where d.id = p.dup
     and exists (select 1 from public.listings k where k.id = p.keep)
  returning d.id
),
queue as (
  update public.submissions s
     set status = 'rejected'
    from pairs p
   where s.sweep_key = p.dup and s.status = 'pending'
  returning s.id
)
select (select count(*) from gone)  as duplicates_removed,
       (select count(*) from queue) as review_items_cleared,
       (select count(*) from fill)  as originals_checked;

-- Any other places that still share a name (should be none):
select regexp_replace(regexp_replace(lower(name), '\m(the|and)\M', '', 'g'), '[^a-z0-9]', '', 'g') as same_name, array_agg(id) as ids
  from public.listings where kind = 'place'
 group by 1 having count(*) > 1;
