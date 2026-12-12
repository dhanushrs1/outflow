-- Start this FIRST, then start concurrency_zero.sql while pg_sleep is running.
begin;
set local role authenticated;
select set_config('request.jwt.claim.sub','30000000-0000-4000-8000-000000000001',true);
select public.outflow_save_expense('40000000-0000-4000-8000-000000000001',100,'food','cash',current_date - 5,null,true,0);
select pg_sleep(10);
commit;
