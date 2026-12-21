-- Permit new Muday package IDs while retaining legacy installations during migration.
-- Allow authenticated users to register or remove their current device token
-- without weakening direct table RLS or exposing service-role credentials.
create or replace function public.register_device_push_token(
  p_token text,
  p_platform text,
  p_app_identifier text
)
returns uuid
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid := auth.uid();
  v_token_id uuid;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_token is null or length(trim(p_token)) < 20 or length(p_token) > 4096 then
    raise exception 'Invalid push token' using errcode = '22023';
  end if;
  if p_platform not in ('android', 'ios') then
    raise exception 'Unsupported push platform' using errcode = '22023';
  end if;
  if p_app_identifier not in ('com.mudayshop.app', 'com.mudayshop.app.debug', 'com.hibir.zemen', 'com.hibir.zemen.debug') then
    raise exception 'Unsupported application identifier' using errcode = '22023';
  end if;

  insert into public.device_push_tokens (
    user_id, token, platform, app_identifier, updated_at, last_seen_at
  ) values (
    v_user_id, trim(p_token), p_platform, p_app_identifier, now(), now()
  )
  on conflict (token) do update set
    user_id = excluded.user_id,
    platform = excluded.platform,
    app_identifier = excluded.app_identifier,
    updated_at = now(),
    last_seen_at = now()
  returning id into v_token_id;

  return v_token_id;
end;
$$;

create or replace function public.unregister_device_push_token(p_token text)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_user_id uuid := auth.uid();
  v_deleted integer;
begin
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '28000';
  end if;
  if p_token is null or length(p_token) = 0 then
    return false;
  end if;

  delete from public.device_push_tokens
  where user_id = v_user_id and token = p_token;
  get diagnostics v_deleted = row_count;
  return v_deleted > 0;
end;
$$;

revoke all on function public.register_device_push_token(text, text, text) from public, anon;
revoke all on function public.unregister_device_push_token(text) from public, anon;
grant execute on function public.register_device_push_token(text, text, text) to authenticated;
grant execute on function public.unregister_device_push_token(text) to authenticated;
