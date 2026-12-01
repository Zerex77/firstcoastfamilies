-- Traffic tracking for the admin Traffic tab.
-- Run once in Supabase → SQL Editor. Safe to re-run.
-- Privacy: no IP addresses, names or emails are stored. Each browser gets a random id so we can count unique visitors.

create table if not exists public.page_events (
  id       bigserial primary key,
  at       timestamptz not null default now(),
  visitor  text not null check (visitor ~ '^[a-z0-9-]{8,40}$'),
  page     text not null check (length(page) <= 60),
  event    text not null default 'view' check (event in
             ('view','save','share','directions','calendar','website','search','near_me','signup','tour','vote','lights_add','event_add','ad_inquiry')),
  target   text check (length(target) <= 160),
  referrer text check (length(referrer) <= 100),
  device   text check (device in ('phone','tablet','desktop'))
);
create index if not exists page_events_at on public.page_events (at);

alter table public.page_events enable row level security;
drop policy if exists "log events"   on public.page_events;
drop policy if exists "admin events" on public.page_events;
create policy "log events"   on public.page_events for insert to anon, authenticated with check (at > now() - interval '5 minutes');
create policy "admin events" on public.page_events for select to authenticated using (public.is_admin());

-- One call returns everything the Traffic tab shows. Admins only.
create or replace function public.admin_traffic(p_days int default 30)
returns json
language plpgsql stable security definer set search_path = public as $$
declare
  since timestamptz := date_trunc('day', now() at time zone 'America/New_York') at time zone 'America/New_York' - make_interval(days => greatest(1, least(p_days, 365)) - 1);
  prev  timestamptz := since - make_interval(days => greatest(1, least(p_days, 365)));
begin
  if not public.is_admin() then raise exception 'admins only'; end if;
  return json_build_object(
    'visitors',      (select count(distinct visitor) from page_events where at >= since),
    'views',         (select count(*) from page_events where at >= since and event = 'view'),
    'actions',       (select count(*) from page_events where at >= since and event <> 'view'),
    'prev_visitors', (select count(distinct visitor) from page_events where at >= prev and at < since),
    'prev_views',    (select count(*) from page_events where at >= prev and at < since and event = 'view'),
    'today',         (select count(distinct visitor) from page_events where at >= date_trunc('day', now() at time zone 'America/New_York') at time zone 'America/New_York'),
    'returning',     (select count(*) from (select visitor from page_events where at >= since group by visitor
                        having count(distinct (at at time zone 'America/New_York')::date) > 1) v),
    'daily', coalesce((select json_agg(d order by d.day) from (
        select g::date as day,
               (select count(distinct visitor) from page_events e where (e.at at time zone 'America/New_York')::date = g::date) as visitors,
               (select count(*) from page_events e where (e.at at time zone 'America/New_York')::date = g::date and e.event = 'view') as views
        from generate_series((since at time zone 'America/New_York')::date, (now() at time zone 'America/New_York')::date, interval '1 day') g) d), '[]'),
    'pages', coalesce((select json_agg(x) from (select page as k, count(*) as n from page_events
        where at >= since and event = 'view' group by page order by n desc limit 8) x), '[]'),
    'referrers', coalesce((select json_agg(x) from (select coalesce(referrer, 'Direct or app') as k, count(distinct visitor) as n from page_events
        where at >= since and event = 'view' group by 1 order by n desc limit 8) x), '[]'),
    'devices', coalesce((select json_agg(x) from (select coalesce(device, 'unknown') as k, count(distinct visitor) as n from page_events
        where at >= since group by 1 order by n desc) x), '[]'),
    'actions_by', coalesce((select json_agg(x) from (select event as k, count(*) as n from page_events
        where at >= since and event <> 'view' group by event order by n desc) x), '[]'),
    'top_listings', coalesce((select json_agg(x) from (select target as k, count(*) as n from page_events
        where at >= since and event in ('save','share','directions','calendar','website') and target is not null
        group by target order by n desc limit 10) x), '[]'),
    'searches', coalesce((select json_agg(x) from (select lower(target) as k, count(*) as n from page_events
        where at >= since and event = 'search' and target is not null group by 1 order by n desc limit 10) x), '[]')
  );
end $$;
grant execute on function public.admin_traffic(int) to authenticated;

-- Keep six months of history.
select cron.unschedule('fcf-trim-page-events') where exists (select 1 from cron.job where jobname = 'fcf-trim-page-events');
select cron.schedule('fcf-trim-page-events', '40 9 * * *', $$ delete from public.page_events where at < now() - interval '180 days'; $$);
