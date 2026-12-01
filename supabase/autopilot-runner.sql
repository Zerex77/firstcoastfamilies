-- Fixes "canceling statement due to statement timeout" on Run now / Find photos.
-- Requests from the website are cut off after a few seconds, so those buttons now queue a run,
-- and the database starts it within a minute from its own scheduler, where long jobs are allowed.
-- Run once in Supabase → SQL Editor. Safe to re-run.

set statement_timeout = '10min';

-- Admin buttons call this: it only records the request (instant).
create or replace function public.fcf_request_run(p_job text)
returns void
language plpgsql security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'admins only'; end if;
  if p_job not in ('autopilot', 'photos') then raise exception 'unknown job'; end if;
  if not exists (select 1 from autopilot_log where action = 'requested' and detail = p_job) then
    insert into autopilot_log(action, detail) values ('requested', p_job);
  end if;
end $$;
revoke all on function public.fcf_request_run(text) from public, anon;
grant execute on function public.fcf_request_run(text) to authenticated;

-- The scheduler calls this every minute: runs whatever was requested.
create or replace function public.fcf_run_requested()
returns void
language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in select id, detail from autopilot_log where action = 'requested' order by at loop
    update autopilot_log set action = 'started' where id = r.id;
    begin
      if r.detail = 'autopilot' then perform public.fcf_autopilot();
      elsif r.detail = 'photos' then perform public.fcf_find_photos(40);
      end if;
    exception when others then
      insert into autopilot_log(action, detail) values ('error', r.detail || ': ' || sqlerrm);
    end;
    delete from autopilot_log where id = r.id;
  end loop;
end $$;
revoke all on function public.fcf_run_requested() from public, anon, authenticated;

-- Give every scheduled job room to finish.
select cron.unschedule(j) from unnest(array['fcf-run-requested', 'fcf-autopilot', 'fcf-find-photos']) j
 where exists (select 1 from cron.job where jobname = j);
select cron.schedule('fcf-run-requested', '* * * * *', $$ set statement_timeout = '10min'; select public.fcf_run_requested(); $$);
select cron.schedule('fcf-autopilot', '40 11,23 * * *', $$ set statement_timeout = '10min'; select public.fcf_autopilot(); $$);
select cron.schedule('fcf-find-photos', '20 */3 * * *', $$ set statement_timeout = '10min'; select public.fcf_find_photos(25); $$);

-- Do a full run right now (imports the 98 new items from the research run; takes a minute or two).
select public.fcf_autopilot();
