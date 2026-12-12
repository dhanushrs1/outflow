-- Run as postgres in a disposable Supabase project AFTER the migration.
-- Every fixture and helper is rolled back. Any unexpected exception is a failure.
begin;
create function pg_temp.assert_true(ok boolean, message text) returns void language plpgsql as $$
begin
  if not coalesce(ok, false) then raise exception 'ASSERTION FAILED: %', message; end if;
end;
$$;
create function pg_temp.expect_state(command text, expected text) returns void language plpgsql as $$
declare actual text;
begin
  begin
    execute command;
  exception when others then
    get stacked diagnostics actual = returned_sqlstate;
    if actual = expected then return; end if;
    raise exception 'Expected SQLSTATE %, got %', expected, actual;
  end;
  raise exception 'Expected SQLSTATE %, but statement succeeded', expected;
end;
$$;

insert into auth.users(id,email,raw_user_meta_data) values
 ('10000000-0000-4000-8000-000000000001','outflow-test-alice@example.invalid','{"name":"Alice"}'),
 ('10000000-0000-4000-8000-000000000002','outflow-test-bob@example.invalid','{"name":"Bob"}');

set local role authenticated;
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select pg_temp.assert_true((select count(*) = 1 from public.profiles), 'profile isolation for Alice');
select public.outflow_profile('Alice',null);
select public.outflow_set_zero_day(current_date - 3,false,0);
select public.outflow_set_zero_day(current_date - 3,false,0);
select pg_temp.assert_true((select count(*) = 1 from public.zero_spending_days), 'zero retries are idempotent');
select public.outflow_save_expense('20000000-0000-4000-8000-000000000001',12345,'food','cash',current_date - 3,'  lunch  ',true,0);
select public.outflow_save_expense('20000000-0000-4000-8000-000000000001',12345,'food','cash',current_date - 3,'lunch',true,0);
select pg_temp.assert_true((select count(*) = 1 from public.expenses), 'create retries keep one row');
select pg_temp.assert_true((select count(*) = 0 from public.zero_spending_days), 'expense atomically removes zero');
select pg_temp.assert_true((select amount_paise = 12345 and note = 'lunch' from public.expenses), 'exact paise and trimmed note');
select pg_temp.expect_state('select public.outflow_set_zero_day(current_date - 3,false,0)', '23514');
select public.outflow_set_zero_day(current_date - 2,false,0);
select public.outflow_save_expense('20000000-0000-4000-8000-000000000001',999999999,'personal_care','bank_transfer',current_date - 2,null,false,0);
select pg_temp.assert_true((select count(*) = 0 from public.zero_spending_days), 'move removes destination zero');
select pg_temp.assert_true(not exists(select 1 from public.expenses where expense_date = current_date - 3), 'move leaves old day unrecorded');
select pg_temp.expect_state('update public.expenses set user_id = ''10000000-0000-4000-8000-000000000002''', '42501');
select pg_temp.expect_state('update public.expenses set created_at = now() - interval ''1 year''', '42501');
select pg_temp.expect_state('update public.profiles set id = ''10000000-0000-4000-8000-000000000002''', '42501');
select pg_temp.expect_state('insert into public.expenses(user_id,amount_paise,category,payment_method,expense_date) values (''10000000-0000-4000-8000-000000000002'',1,''food'',''cash'',current_date - 4)', '42501');
select pg_temp.expect_state('update public.expenses set amount_paise = 0', '23514');
select pg_temp.expect_state('update public.expenses set amount_paise = 1000000000', '23514');
select pg_temp.expect_state('update public.expenses set category = ''unsupported''', '23514');
select pg_temp.expect_state('update public.expenses set payment_method = ''wallet''', '23514');
select pg_temp.expect_state('update public.expenses set note = repeat(''x'',281)', '23514');
select pg_temp.expect_state('select public.outflow_set_zero_day(current_date + 2,false,0)', '23514');
select pg_temp.expect_state('update public.expenses set expense_date = current_date + 2', '23514');
select pg_temp.expect_state('truncate public.expenses', '42501');
select pg_temp.expect_state('select private.lock_owner(''10000000-0000-4000-8000-000000000001'')', '42501');
select pg_temp.expect_state('select * from private.user_write_locks', '42501');

select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000002',true);
select pg_temp.assert_true(not exists(select 1 from public.expenses), 'Bob cannot SELECT Alice expenses');
select pg_temp.assert_true((select display_name = 'Bob' from public.profiles), 'Bob sees only his profile');
with changed as (update public.expenses set amount_paise=1 where id='20000000-0000-4000-8000-000000000001' returning id)
 select pg_temp.assert_true((select count(*)=0 from changed), 'Bob cannot UPDATE Alice expense');
with changed as (delete from public.expenses where id='20000000-0000-4000-8000-000000000001' returning id)
 select pg_temp.assert_true((select count(*)=0 from changed), 'Bob cannot DELETE Alice expense');
select pg_temp.expect_state('select public.outflow_save_expense(''20000000-0000-4000-8000-000000000001'',1,''food'',''cash'',current_date - 2,null,true,0)', '42501');
select public.outflow_set_zero_day(current_date - 2,false,0);
select pg_temp.assert_true((select count(*)=1 from public.zero_spending_days), 'different owners can independently mark the same day');
select set_config('request.jwt.claim.sub','10000000-0000-4000-8000-000000000001',true);
select pg_temp.assert_true(not exists(select 1 from public.zero_spending_days), 'Alice cannot read Bob zero markers');
with changed as (delete from public.zero_spending_days returning id)
 select pg_temp.assert_true((select count(*)=0 from changed), 'Alice cannot delete Bob marker');
with changed as (update public.zero_spending_days set spending_date=current_date - 5 returning id)
 select pg_temp.assert_true((select count(*)=0 from changed), 'Alice cannot update Bob marker');
with changed as (delete from public.profiles where id='10000000-0000-4000-8000-000000000002' returning id)
 select pg_temp.assert_true((select count(*)=0 from changed), 'Alice cannot delete Bob profile');
select pg_temp.expect_state('insert into public.zero_spending_days(user_id,spending_date) values (''10000000-0000-4000-8000-000000000002'',current_date - 5)', '42501');
select public.outflow_delete_expense('20000000-0000-4000-8000-000000000001',0);
select public.outflow_delete_expense('20000000-0000-4000-8000-000000000001',0);
select pg_temp.assert_true(not exists(select 1 from public.expenses) and not exists(select 1 from public.zero_spending_days), 'last expense deletion leaves unrecorded');

set local role anon;
select set_config('request.jwt.claim.sub','',true);
select pg_temp.expect_state('select * from public.expenses', '42501');
select pg_temp.expect_state('select * from public.zero_spending_days', '42501');
select pg_temp.expect_state('select * from public.profiles', '42501');
select pg_temp.expect_state('select public.outflow_snapshot()', '42501');
select pg_temp.expect_state('select public.outflow_set_zero_day(current_date - 3,false,0)', '42501');

reset role;
delete from auth.users where id in ('10000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000002');
select pg_temp.assert_true(not exists(select 1 from public.profiles where id in ('10000000-0000-4000-8000-000000000001','10000000-0000-4000-8000-000000000002')), 'auth deletion cascades profiles');
select pg_temp.assert_true(not exists(select 1 from public.zero_spending_days where user_id='10000000-0000-4000-8000-000000000002'), 'auth deletion cascades financial rows');
rollback;
