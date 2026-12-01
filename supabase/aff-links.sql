-- Ticket links (Viator) for listings and light displays. Your partner ID from admin → Money
-- is added to these automatically when a visitor taps them. Run once in Supabase → SQL Editor. Safe to re-run.

-- Calendar listings
update public.listings set booking_url = 'https://www.viator.com/St-Augustine-tours/Christmas/d823-g7-c22'
 where id = 'nights-of-lights-2026';                                   -- trolley, boat and cart light tours
update public.listings set booking_url = 'https://www.viator.com/tours/St-Augustine/Two-Day-History-Mystery-Package/d823-208668P3'
 where id = 'st-augustine-pirate-treasure-museum';                     -- 2-day history pass that includes the Pirate Museum
update public.listings set booking_url = 'https://www.viator.com/tours/St-Augustine/St-Augustine-Hop-On-Hop-Off-Trolley-Tour/d823-5046STA_OTT'
 where id = 'castillo';                                                -- trolley stops at the Castillo

-- Christmas Lights Map: the Old Town Trolley lights tour books through Viator
update public.light_displays set url = 'https://www.viator.com/tours/St-Augustine/St-Augustine-Nights-of-Lights-Tour/d823-5046P15'
 where name = 'Old Town Trolley Nights of Lights Tour';

select id, name, booking_url from public.listings where booking_url is not null order by name;
