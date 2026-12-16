-- Keep the user-block invariant at the database boundary as well as in the client.
do $$
begin
  if exists (
    select 1 from public.user_blocks
    where blocker_id = blocked_id
  ) then
    raise exception 'Cannot add self-block constraint: self-block rows already exist';
  end if;
end;
$$;

alter table public.user_blocks
  add constraint user_blocks_no_self_block
  check (blocker_id <> blocked_id);
