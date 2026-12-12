-- Disposable database only, after both migrations. Any exception is a failure.
begin;
insert into auth.users(id,email,raw_user_meta_data) values
 ('50000000-0000-4000-8000-000000000001','phase7-alice@example.invalid','{}'),
 ('50000000-0000-4000-8000-000000000002','phase7-bob@example.invalid','{}');
set local role authenticated;
select set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000001',true);
select public.outflow_save_expense('60000000-0000-4000-8000-000000000001',100,'food','cash',current_date - 3,null,true,0);
select public.outflow_set_zero_day(current_date - 2,false,0);
select set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000002',true);
select public.outflow_save_expense('60000000-0000-4000-8000-000000000002',200,'food','cash',current_date - 3,null,true,0);
select public.outflow_set_zero_day(current_date - 2,false,0);
select set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000001',true);
select public.outflow_clear_expense_data();
select public.outflow_clear_expense_data();
do $$ begin
  if exists(select 1 from public.expenses) or exists(select 1 from public.zero_spending_days) then
    raise exception 'Own financial rows were not cleared';
  end if;
  if not exists(select 1 from public.profiles) then raise exception 'Profile was removed'; end if;
end $$;
select set_config('request.jwt.claim.sub','50000000-0000-4000-8000-000000000002',true);
do $$ begin
  if (select count(*) from public.expenses) <> 1 or (select count(*) from public.zero_spending_days) <> 1 then
    raise exception 'Another account was affected';
  end if;
end $$;
set local role anon;
select set_config('request.jwt.claim.sub','',true);
do $$ begin
  begin
    perform public.outflow_clear_expense_data();
  exception when insufficient_privilege then return;
  end;
  raise exception 'Anonymous deletion was allowed';
end $$;
reset role;
do $$ begin
  if (select count(*) from auth.users where id in ('50000000-0000-4000-8000-000000000001','50000000-0000-4000-8000-000000000002')) <> 2 then
    raise exception 'Authentication account was removed';
  end if;
end $$;
rollback;
