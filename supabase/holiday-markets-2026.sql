-- Holiday and Christmas markets, Dec 2026, including the St. Augustine Christmas Market at Colonial Quarter.
-- Run once in Supabase → SQL Editor. Safe to re-run: it updates these rows if they exist. Map pins are filled in by the autopilot.

insert into public.listings (id, kind, name, county, area, venue, pinned, price, price_note, price_detail, age_note, tips, ages, io, start_date, end_date, repeat_days, time_text, description, tags, url, sponsored, source) values
('christmas-market-colonial-quarter-2026','event','The Christmas Market at Colonial Quarter','St. Johns','sa','Colonial Quarter, 33 St. George St, St. Augustine, FL 32084',false,
  0,null,'Kids 13 and under free; $5 ages 14 and up. Locals can buy a $10 season pass.','All ages','Pair it with a walk down St. George Street to see the Nights of Lights.',
  array['tot','little','big','teen']::text[],'out','2026-11-21','2026-12-24',null,'Nightly 5–10 pm',
  'A glowing evening Christmas market in the historic district, with local makers, live music, kids'' activities, holiday photo spots and visits with Santa. The entrance is by the Bull & Crown on St. George Street.',
  array['Holiday','Market','Santa']::text[],'https://www.visitstaugustine.com/event/nights-lights-holiday-market',false,'manual'),

('ram-holiday-market-2026','event','RAM Holiday Market','Duval','jax','Riverside Arts Market, 715 Riverside Ave, Jacksonville, FL 32204',false,
  0,null,null,'All ages','The Artist Walk ice rink is right next door if the kids want to skate.',
  array['tot','little','big','teen']::text[],'out','2026-11-27','2026-12-27',array[5,6,0]::smallint[],'Fri 5–8 pm; Sat & Sun 11 am–4 pm',
  'Riverside Arts Market''s winter market under the Fuller Warren Bridge, with holiday vendors and family activities next to the Artist Walk ice rink.',
  array['Holiday','Market']::text[],'https://www.riversideartsmarket.com',false,'manual'),

('cummer-holiday-market-2026','event','Holiday Market at the Cummer Museum','Duval','jax','Cummer Museum of Art and Gardens, 829 Riverside Ave, Jacksonville, FL 32204',false,
  0,null,null,'All ages',null,
  array['tot','little','big','teen']::text[],'out','2026-12-05','2026-12-05',null,'10 am–4 pm',
  'The winter edition of the Cummer''s Front Lawn Market: local makers and holiday gifts on the museum lawn by the river. It''s also Free First Saturday, so the museum is free that day.',
  array['Holiday','Market']::text[],'https://www.cummermuseum.org',false,'manual'),

('grace-umc-artisan-market-2026','event','Christmas Artisan Market with Santa at Grace United Methodist','St. Johns','sa','Grace United Methodist Church, 8 Carrera St, St. Augustine, FL 32084',false,
  null,'Free to browse',null,'All ages','Right after the Christmas Parade, a short walk from the parade route.',
  array['tot','little','big','teen']::text[],'out','2026-12-05','2026-12-05',null,'11 am–4 pm',
  'A downtown artisan market after the St. Augustine Christmas Parade, with face painting, gingerbread, and meet-and-greets with Santa and Mrs. Claus.',
  array['Holiday','Market','Santa']::text[],'https://www.visitstaugustine.com/article/christmas-markets-st-augustine',false,'manual'),

('st-aug-beach-holiday-market-2026','event','Holiday Market at the Pier','St. Johns','sa','St. Johns County Ocean Pier Park, 350 A1A Beach Blvd, St. Augustine Beach, FL 32080',false,
  0,null,null,'All ages','Stay past sunset to see the beach''s holiday light displays.',
  array['tot','little','big','teen']::text[],'out','2026-12-12','2026-12-12',null,'3–7 pm',
  'St. Augustine Beach''s free holiday market at Pier Park, with local makers, food and a Grinch photo booth. Watch for the Grinch himself sneaking around.',
  array['Holiday','Market']::text[],'https://www.staugbch.com/events',false,'manual'),

('jax-holiday-market-unf-2026','event','Jacksonville Holiday Market at UNF','Duval','jax','UNF Adam W. Herbert University Center, 12000 Alumni Dr, Jacksonville, FL 32224',false,
  0,null,'Free; reserving a free ticket online enters you in a drawing for market bucks.','All ages',null,
  array['tot','little','big','teen']::text[],'in','2026-12-12','2026-12-12',null,'11 am–3 pm',
  'More than 70 local makers and shops indoors and out, with a Santa meet-and-greet, food and swag bags for the first guests.',
  array['Holiday','Market','Santa']::text[],'https://www.fairsandfestivals.net/events/details/2026-jacksonville-holiday-market',false,'manual'),

('holiday-market-in-the-south-2026','event','Holiday Market in the South','Clay','clay','Thrasher-Horne Center, 283 College Dr, Orange Park, FL 32065',false,
  null,'See site',null,'All ages',null,
  array['tot','little','big','teen']::text[],'in','2026-12-05','2026-12-05',null,'10 am–3 pm',
  'An indoor holiday gift market at the Thrasher-Horne Center with local vendors.',
  array['Holiday','Market']::text[],'https://www.thrasherhorne.com',false,'manual'),

('lightner-holiday-market-2026','event','Lightner After Hours & Holiday Market','St. Johns','sa','Lightner Museum, 75 King St, St. Augustine, FL 32084',false,
  0,null,null,'Best for ages 5 and up',null,
  array['little','big','teen']::text[],'in','2026-12-03','2026-12-03',null,'5–8 pm',
  'An evening holiday market inside the Lightner Museum, set up in the old indoor pool and on the balconies of the former Alcazar Hotel.',
  array['Holiday','Market']::text[],'https://www.visitstaugustine.com/event/lightner-after-hours-and-holiday-market',false,'manual'),

('winter-night-market-amphitheatre-2026','event','Winter Night Market at the St. Augustine Amphitheatre','St. Johns','sa','St. Augustine Amphitheatre, 1340C A1A S, St. Augustine, FL 32080',false,
  null,'See site',null,'All ages',null,
  array['tot','little','big','teen']::text[],'out','2026-12-08','2026-12-08',null,'5–9 pm',
  'An evening holiday market on the Amphitheatre grounds with local vendors and food.',
  array['Holiday','Market']::text[],'https://www.staugamphitheatre.com',false,'manual'),

('very-merry-christmas-market-2026','event','A Very Merry Christmas Market','Duval','jax','Lakewood Church of Jacksonville, 6133 San Jose Blvd, Jacksonville, FL 32217',false,
  0,null,null,'All ages',null,
  array['tot','little','big','teen']::text[],'out','2026-12-04','2026-12-04',null,'5–9 pm',
  'A free Friday-night Christmas market with live music, hot chocolate and family photos.',
  array['Holiday','Market']::text[],'https://oazis.app/en/event/a-very-merry-christmas-market',false,'manual'),

('christmas-in-the-city-2026','event','Christmas in the City Market','Duval','jax','City Bible Church, 711 St. Johns Bluff Rd N, Jacksonville, FL 32225',false,
  null,'$5 admission',null,'All ages',null,
  array['tot','little','big','teen']::text[],'in','2026-12-05','2026-12-05',null,'10 am–5 pm',
  'A one-day holiday market with more than 60 hand-picked vendors.',
  array['Holiday','Market']::text[],'https://fun4firstcoastkids.com/Whats-Happening/Holiday-Shopping-Events/',false,'manual')
on conflict (id) do update set name = excluded.name, venue = excluded.venue, price = excluded.price, price_note = excluded.price_note, price_detail = excluded.price_detail,
  age_note = excluded.age_note, tips = excluded.tips, ages = excluded.ages, io = excluded.io, start_date = excluded.start_date, end_date = excluded.end_date,
  repeat_days = excluded.repeat_days, time_text = excluded.time_text, description = excluded.description, tags = excluded.tags, url = excluded.url;

select count(*) as holiday_markets from public.listings where id in ('christmas-market-colonial-quarter-2026','ram-holiday-market-2026','cummer-holiday-market-2026',
  'grace-umc-artisan-market-2026','st-aug-beach-holiday-market-2026','jax-holiday-market-unf-2026','holiday-market-in-the-south-2026','lightner-holiday-market-2026',
  'winter-night-market-amphitheatre-2026','very-merry-christmas-market-2026','christmas-in-the-city-2026');
