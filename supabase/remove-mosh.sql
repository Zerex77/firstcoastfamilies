-- MOSH (Museum of Science & History) closed Sept 1, 2025; the Southbank building is being demolished and the new museum opens around 2028.
-- Removes its listings and keeps its research finds from coming back through Review.
-- Run once in Supabase → SQL Editor. Safe to re-run.

delete from public.listings
 where id like 'mosh-%' or id = 'place-mosh'
    or name ~* '\mMOSH\M|museum of science (&|and) history'
    or venue ~* '1025 museum cir';

update public.submissions set status = 'rejected'
 where status = 'pending'
   and (sweep_key like 'mosh-%' or sweep_key = 'place-mosh'
        or item::text ~* '\mMOSH\M|museum of science (&|and) history|1025 museum cir');

select count(*) as mosh_listings_left from public.listings
 where name ~* '\mMOSH\M|museum of science (&|and) history' or venue ~* '1025 museum cir';
