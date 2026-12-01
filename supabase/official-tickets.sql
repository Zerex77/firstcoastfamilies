-- "Buy tickets" buttons that go to each attraction's own ticket page (no commission; helps parents).
-- Viator doesn't sell admission to these. Run once in Supabase → SQL Editor. Safe to re-run.
update public.listings set booking_url = 'https://alligatorfarm.com/tickets-info'                 where id = 'alligator-farm';
update public.listings set booking_url = 'https://www.jacksonvillezoo.org/plan-your-visit'        where id = 'jax-zoo';
update public.listings set booking_url = 'https://www.staugustinelighthouse.org/visit/'          where id = 'st-aug-lighthouse';
update public.listings set booking_url = 'https://www.thepiratemuseum.com/visit'                 where id = 'st-augustine-pirate-treasure-museum';
-- (The 2-day history pass that includes the Pirate Museum stays bookable through Viator as its own listing.)

select id, name, booking_url from public.listings where booking_url is not null order by booking_url like '%viator%', name;
