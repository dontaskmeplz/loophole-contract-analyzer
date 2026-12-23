-- Lock each contract object to its owner and row ID. The filename alphabet
-- matches ContractRepository._safeFileName, and rejects traversal segments.
alter table public.contracts
  add constraint contracts_storage_path_strict check (
    storage_path ~ ('^' || user_id::text || '/' || id::text || '/[A-Za-z0-9._ ()-]+$')
    and position('..' in storage_path) = 0
  );

grant delete on table public.contracts to authenticated;

create policy "Users can delete their own contracts"
  on public.contracts for delete to authenticated
  using (user_id = (select auth.uid()));

-- Daily server-side quota. Limits are 3 analyses and 20 questions per user
-- per UTC day; only Edge Functions using the service role can reserve usage.
create table public.ai_usage_daily (
  user_id uuid not null references auth.users (id) on delete cascade,
  usage_date date not null,
  action text not null check (action in ('analysis', 'question')),
  used_count smallint not null check (used_count > 0),
  primary key (user_id, usage_date, action)
);

alter table public.ai_usage_daily enable row level security;
revoke all on table public.ai_usage_daily from public, anon, authenticated;
grant select, insert, update, delete on table public.ai_usage_daily to service_role;

create or replace function public.reserve_ai_usage(
  p_user_id uuid,
  p_action text
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_limit integer;
begin
  if p_user_id is null or p_action is null or
    p_action not in ('analysis', 'question') then
    return false;
  end if;

  v_limit := case p_action
    when 'analysis' then 3
    when 'question' then 20
  end;

  insert into public.ai_usage_daily as usage (
    user_id,
    usage_date,
    action,
    used_count
  ) values (
    p_user_id,
    timezone('utc', now())::date,
    p_action,
    1
  )
  on conflict (user_id, usage_date, action) do update
    set used_count = usage.used_count + 1
    where usage.used_count < v_limit;

  return found;
end;
$$;

revoke all on function public.reserve_ai_usage(uuid, text)
  from public, anon, authenticated;
grant execute on function public.reserve_ai_usage(uuid, text) to service_role;
