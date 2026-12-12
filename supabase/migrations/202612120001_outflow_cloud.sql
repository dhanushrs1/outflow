-- Outflow Phase 6. Apply once via Supabase migrations/SQL editor.
begin;
create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text check (char_length(display_name) <= 100),
  avatar_url text check (avatar_url is null or (char_length(avatar_url) <= 2048 and avatar_url ~ '^https://')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  amount_paise bigint not null check (amount_paise between 1 and 999999999),
  category text not null check (category in ('food','groceries','transport','shopping','entertainment','bills','health','education','travel','personal_care','other')),
  payment_method text not null check (payment_method in ('upi','cash','debit_card','credit_card','bank_transfer','other')),
  expense_date date not null,
  note text check (char_length(note) <= 280 and (note is null or note = btrim(note))),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table public.zero_spending_days (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  spending_date date not null,
  created_at timestamptz not null default now(),
  unique (user_id, spending_date)
);
-- A revision write serializes every financial mutation for an owner, including
-- clients using direct DML. Under repeatable-read a concurrent revision update
-- causes a serialization failure rather than allowing a stale consistency check.
create table private.user_write_locks (
  user_id uuid primary key references auth.users(id) on delete cascade,
  revision bigint not null default 0
);
alter table private.user_write_locks enable row level security;
revoke all on private.user_write_locks from public, anon, authenticated;
create index expenses_owner_date_idx on public.expenses(user_id, expense_date desc, created_at desc, id);
create index expenses_owner_category_idx on public.expenses(user_id, category);
create index expenses_owner_payment_idx on public.expenses(user_id, payment_method);

alter table public.profiles enable row level security;
alter table public.expenses enable row level security;
alter table public.zero_spending_days enable row level security;
revoke all on public.profiles, public.expenses, public.zero_spending_days from public, anon, authenticated;
grant select, insert, update, delete on public.profiles, public.expenses, public.zero_spending_days to authenticated;

create policy profiles_select on public.profiles for select to authenticated using ((select auth.uid()) = id);
create policy profiles_insert on public.profiles for insert to authenticated with check ((select auth.uid()) = id);
create policy profiles_update on public.profiles for update to authenticated using ((select auth.uid()) = id) with check ((select auth.uid()) = id);
create policy profiles_delete on public.profiles for delete to authenticated using ((select auth.uid()) = id);
create policy expenses_select on public.expenses for select to authenticated using ((select auth.uid()) = user_id);
create policy expenses_insert on public.expenses for insert to authenticated with check ((select auth.uid()) = user_id);
create policy expenses_update on public.expenses for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy expenses_delete on public.expenses for delete to authenticated using ((select auth.uid()) = user_id);
create policy zero_days_select on public.zero_spending_days for select to authenticated using ((select auth.uid()) = user_id);
create policy zero_days_insert on public.zero_spending_days for insert to authenticated with check ((select auth.uid()) = user_id);
create policy zero_days_update on public.zero_spending_days for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy zero_days_delete on public.zero_spending_days for delete to authenticated using ((select auth.uid()) = user_id);

create function private.local_today() returns date language plpgsql stable set search_path = '' as $$
declare offset_minutes integer;
begin
  offset_minutes := coalesce(nullif(current_setting('outflow.utc_offset_minutes', true), ''), '0')::integer;
  if offset_minutes < -720 or offset_minutes > 840 then raise exception 'Invalid time zone offset'; end if;
  return ((statement_timestamp() at time zone 'UTC') + make_interval(mins => offset_minutes))::date;
end;
$$;
create function private.lock_owner(owner uuid) returns void language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null or auth.uid() <> owner then raise exception 'Not authorized' using errcode = '42501'; end if;
  insert into private.user_write_locks(user_id) values (owner)
    on conflict (user_id) do update set revision = private.user_write_locks.revision + 1;
end;
$$;
create function private.guard_financial_day() returns trigger language plpgsql security definer set search_path = '' as $$
declare owner uuid; day date;
begin
  owner := case when TG_OP = 'DELETE' then OLD.user_id else NEW.user_id end;
  if TG_OP = 'UPDATE' and (NEW.user_id <> OLD.user_id or NEW.id <> OLD.id or NEW.created_at <> OLD.created_at) then
    raise exception 'Ownership and creation metadata are immutable' using errcode = '42501';
  end if;
  -- Cascaded deletes after auth.users removal have no surviving owner.
  if TG_OP = 'DELETE' and not exists (select 1 from auth.users where id = owner) then return OLD; end if;
  perform private.lock_owner(owner);
  if TG_OP = 'INSERT' then
    NEW.created_at := clock_timestamp();
    if TG_TABLE_NAME = 'expenses' then NEW.updated_at := NEW.created_at; end if;
  end if;
  if TG_TABLE_NAME = 'expenses' then
    day := case when TG_OP = 'DELETE' then OLD.expense_date else NEW.expense_date end;
    if day > private.local_today() then raise exception 'Future dates cannot be changed' using errcode = '23514'; end if;
    if TG_OP <> 'DELETE' then
      NEW.note := nullif(btrim(NEW.note), '');
      -- This delete and the expense write are in the same transaction.
      delete from public.zero_spending_days where user_id = owner and spending_date = day;
      if TG_OP = 'UPDATE' then NEW.updated_at := clock_timestamp(); end if;
    end if;
  else
    day := case when TG_OP = 'DELETE' then OLD.spending_date else NEW.spending_date end;
    if day > private.local_today() then raise exception 'Future dates cannot be changed' using errcode = '23514'; end if;
    if TG_OP <> 'DELETE' and exists (select 1 from public.expenses where user_id = owner and expense_date = day) then
      raise exception 'This day already has expenses' using errcode = '23514';
    end if;
  end if;
  if TG_OP = 'DELETE' then return OLD; end if;
  return NEW;
end;
$$;
create trigger expenses_day_guard before insert or update or delete on public.expenses for each row execute function private.guard_financial_day();
create trigger zero_days_guard before insert or update or delete on public.zero_spending_days for each row execute function private.guard_financial_day();

create function private.touch_profile() returns trigger language plpgsql set search_path = '' as $$
begin
  if TG_OP = 'INSERT' then
    NEW.created_at := clock_timestamp();
  elsif NEW.id <> OLD.id or NEW.created_at <> OLD.created_at then
    raise exception 'Profile ownership is immutable' using errcode = '42501';
  end if;
  NEW.updated_at := clock_timestamp();
  return NEW;
end;
$$;
create trigger profiles_updated before insert or update on public.profiles for each row execute function private.touch_profile();
create function private.initialize_profile() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles(id, display_name, avatar_url) values (
    NEW.id, left(coalesce(NEW.raw_user_meta_data->>'full_name', NEW.raw_user_meta_data->>'name'),100),
    case when NEW.raw_user_meta_data->>'avatar_url' ~ '^https://' then left(NEW.raw_user_meta_data->>'avatar_url',2048) else null end
  ) on conflict (id) do nothing;
  return NEW;
end;
$$;
create trigger outflow_profile_created after insert on auth.users for each row execute function private.initialize_profile();

-- One SQL statement produces a consistent snapshot of both financial tables.
create function public.outflow_snapshot() returns jsonb language sql volatile security invoker set search_path = '' as $$
  select jsonb_build_object(
    'expenses', coalesce((select jsonb_agg(to_jsonb(e) order by e.expense_date desc, e.created_at desc, e.id)
      from public.expenses e where e.user_id = auth.uid()), '[]'::jsonb),
    'zero_days', coalesce((select jsonb_agg(to_jsonb(z) order by z.spending_date)
      from public.zero_spending_days z where z.user_id = auth.uid()), '[]'::jsonb)
  );
$$;
create function public.outflow_save_expense(
  p_id uuid, p_amount_paise bigint, p_category text, p_payment_method text,
  p_expense_date date, p_note text, p_create boolean, p_utc_offset_minutes integer
) returns jsonb language plpgsql security invoker set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Not authenticated' using errcode = '42501'; end if;
  if p_utc_offset_minutes is null or p_utc_offset_minutes not between -720 and 840 then raise exception 'Invalid time zone offset'; end if;
  perform set_config('outflow.utc_offset_minutes', p_utc_offset_minutes::text, true);
  if p_create then
    insert into public.expenses(id,user_id,amount_paise,category,payment_method,expense_date,note)
      values (p_id,auth.uid(),p_amount_paise,p_category,p_payment_method,p_expense_date,nullif(btrim(p_note),''))
      on conflict (id) do update set amount_paise = excluded.amount_paise, category = excluded.category,
        payment_method = excluded.payment_method, expense_date = excluded.expense_date, note = excluded.note
        where public.expenses.user_id = auth.uid();
    if not found then raise exception 'Expense unavailable' using errcode = '42501'; end if;
  else
    update public.expenses set amount_paise = p_amount_paise, category = p_category,
      payment_method = p_payment_method, expense_date = p_expense_date, note = nullif(btrim(p_note),'')
      where id = p_id and user_id = auth.uid();
    if not found then raise exception 'Expense unavailable' using errcode = 'P0002'; end if;
  end if;
  return public.outflow_snapshot();
end;
$$;
create function public.outflow_delete_expense(p_id uuid, p_utc_offset_minutes integer) returns jsonb language plpgsql security invoker set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Not authenticated' using errcode = '42501'; end if;
  if p_utc_offset_minutes is null or p_utc_offset_minutes not between -720 and 840 then raise exception 'Invalid time zone offset'; end if;
  perform set_config('outflow.utc_offset_minutes',p_utc_offset_minutes::text,true);
  delete from public.expenses where id = p_id and user_id = auth.uid();
  return public.outflow_snapshot();
end;
$$;
create function public.outflow_set_zero_day(p_date date, p_remove boolean, p_utc_offset_minutes integer) returns jsonb language plpgsql security invoker set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Not authenticated' using errcode = '42501'; end if;
  if p_utc_offset_minutes is null or p_utc_offset_minutes not between -720 and 840 then raise exception 'Invalid time zone offset'; end if;
  perform set_config('outflow.utc_offset_minutes',p_utc_offset_minutes::text,true);
  if p_date > private.local_today() then raise exception 'Future dates cannot be changed' using errcode = '23514'; end if;
  if p_remove then
    delete from public.zero_spending_days where user_id = auth.uid() and spending_date = p_date;
  else
    insert into public.zero_spending_days(user_id, spending_date) values (auth.uid(), p_date)
      on conflict (user_id, spending_date) do nothing;
  end if;
  return public.outflow_snapshot();
end;
$$;
-- Profile initialization is also available for accounts created before this migration.
create function public.outflow_profile(p_display_name text, p_avatar_url text) returns jsonb language plpgsql security invoker set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'Not authenticated' using errcode = '42501'; end if;
  insert into public.profiles(id,display_name,avatar_url)
    values (auth.uid(),left(p_display_name,100),case when p_avatar_url ~ '^https://' then left(p_avatar_url,2048) else null end)
    on conflict (id) do nothing;
  return (select to_jsonb(p) from public.profiles p where id = auth.uid());
end;
$$;
-- Private trigger helpers are not public APIs. Only local_today is callable by RPC
-- invokers; it reads no data. private schema is never exposed by PostgREST.
revoke all on function private.local_today(), private.lock_owner(uuid),
  private.guard_financial_day(), private.touch_profile(), private.initialize_profile()
  from public, anon, authenticated;
grant usage on schema private to authenticated;
grant execute on function private.local_today() to authenticated;
revoke all on function public.outflow_snapshot() from public, anon;
revoke all on function public.outflow_save_expense(uuid,bigint,text,text,date,text,boolean,integer) from public, anon;
revoke all on function public.outflow_delete_expense(uuid,integer) from public, anon;
revoke all on function public.outflow_set_zero_day(date,boolean,integer) from public, anon;
revoke all on function public.outflow_profile(text,text) from public, anon;
grant execute on function public.outflow_snapshot() to authenticated;
grant execute on function public.outflow_save_expense(uuid,bigint,text,text,date,text,boolean,integer) to authenticated;
grant execute on function public.outflow_delete_expense(uuid,integer) to authenticated;
grant execute on function public.outflow_set_zero_day(date,boolean,integer) to authenticated;
grant execute on function public.outflow_profile(text,text) to authenticated;
commit;

