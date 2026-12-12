-- Run AFTER both sessions finish, as database administrator. Assertions precede cleanup.
begin;
do $$
begin
  if not exists(select 1 from public.expenses where id='40000000-0000-4000-8000-000000000001') then
    raise exception 'Expense did not commit';
  end if;
  if exists(select 1 from public.expenses e join public.zero_spending_days z
    on e.user_id=z.user_id and e.expense_date=z.spending_date
    where e.user_id='30000000-0000-4000-8000-000000000001') then
    raise exception 'FAIL: expense and zero marker coexist';
  end if;
end;
$$;
delete from auth.users where id='30000000-0000-4000-8000-000000000001';
commit;
