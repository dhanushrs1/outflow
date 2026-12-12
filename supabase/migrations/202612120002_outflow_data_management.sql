-- Additive Phase 7 migration. Apply after 202612120001_outflow_cloud.sql.
begin;
create function public.outflow_clear_expense_data() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare owner uuid := auth.uid();
begin
  if owner is null then raise exception 'Not authenticated' using errcode = '42501'; end if;
  perform private.lock_owner(owner);
  -- Every client-created date was valid in some supported timezone. Use the
  -- maximum supported local day so travel cannot prevent clearing prior records.
  perform set_config('outflow.utc_offset_minutes','840',true);
  delete from public.expenses where user_id = owner;
  delete from public.zero_spending_days where user_id = owner;
  return jsonb_build_object('expenses','[]'::jsonb,'zero_days','[]'::jsonb);
end;
$$;
revoke all on function public.outflow_clear_expense_data() from public, anon;
grant execute on function public.outflow_clear_expense_data() to authenticated;
commit;
