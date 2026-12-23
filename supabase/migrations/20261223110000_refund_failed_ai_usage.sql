create or replace function public.refund_ai_usage(
  p_user_id uuid,
  p_action text,
  p_usage_date date
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_user_id is null or p_action is null or
    p_action not in ('analysis', 'question') or p_usage_date is null then
    return false;
  end if;

  delete from public.ai_usage_daily
  where user_id = p_user_id
    and usage_date = p_usage_date
    and action = p_action
    and used_count = 1;
  if found then
    return true;
  end if;

  update public.ai_usage_daily
  set used_count = used_count - 1
  where user_id = p_user_id
    and usage_date = p_usage_date
    and action = p_action
    and used_count > 1;

  return found;
end;
$$;

revoke all on function public.refund_ai_usage(uuid, text, date)
  from public, anon, authenticated;
grant execute on function public.refund_ai_usage(uuid, text, date)
  to service_role;
