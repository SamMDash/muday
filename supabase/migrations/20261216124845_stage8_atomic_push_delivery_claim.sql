create or replace function public.claim_push_delivery(
  p_notification_id uuid,
  p_device_token_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  claimed_id uuid;
begin
  insert into public.device_push_deliveries (
    notification_id, device_token_id, status, attempt_count
  ) values (
    p_notification_id, p_device_token_id, 'sending', 1
  )
  on conflict (notification_id, device_token_id) do update
    set status = 'sending',
        attempt_count = public.device_push_deliveries.attempt_count + 1,
        last_error = null,
        created_at = now()
    where public.device_push_deliveries.status = 'failed'
  returning id into claimed_id;

  return claimed_id is not null;
end;
$$;

revoke all on function public.claim_push_delivery(uuid, uuid) from public, anon, authenticated;
grant execute on function public.claim_push_delivery(uuid, uuid) to service_role;
