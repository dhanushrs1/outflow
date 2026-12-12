-- Run in a SECOND independent database session during the first session's sleep.
-- Expected: blocks until expense commits, then fails with SQLSTATE 23514.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000001',true);
select public.outflow_set_zero_day(current_date - 5,false,0);
commit;
