-- Materialize per-user conversation summaries in the durable feed.
-- The client receives one complete snapshot per conversation, so inbox previews
-- and per-conversation unread counts survive missed realtime events and restarts.

alter table public.user_sync_changes
  drop constraint if exists user_sync_changes_entity_type_check;

alter table public.user_sync_changes
  add constraint user_sync_changes_entity_type_check
  check (entity_type in (
    'cart_snapshot',
    'wishlist_snapshot',
    'chat_message',
    'chat_conversation',
    'chat_unread_count'
  ));

create or replace function private.capture_chat_message_sync_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_sender uuid;
  v_receiver uuid;
  v_product_id uuid;
  v_message_payload jsonb;
  v_deleted_at bigint;
  v_user uuid;
  v_other uuid;
  v_message_id uuid;
  v_conversation_id text;
  v_latest public.chat_messages%rowtype;
  v_product jsonb;
  v_other_name text;
  v_other_role text;
  v_sender_name text;
  v_current_user_name text;
  v_unread_count integer;
  v_total_unread integer;
  v_other_is_seller boolean;
  v_summary jsonb;
begin
  if tg_op = 'DELETE' then
    v_sender := old.sender_id;
    v_receiver := old.receiver_id;
    v_product_id := old.product_id;
    v_message_payload := '{}'::jsonb;
    v_deleted_at := (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint;
    v_message_id := old.id;
  else
    v_sender := new.sender_id;
    v_receiver := new.receiver_id;
    v_product_id := new.product_id;
    v_message_payload := pg_catalog.to_jsonb(new);
    v_deleted_at := null;
    v_message_id := new.id;
  end if;

  -- Acquire both participant locks in a stable order. Opposite-direction
  -- messages between the same users must not deadlock by taking locks reversed.
  for v_user in
    select participant_id
      from pg_catalog.unnest(array[v_sender, v_receiver]) as participants(participant_id)
     where participant_id is not null
     order by participant_id
  loop
    perform pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(v_user::text, 0)
    );

    insert into public.user_sync_changes (
      user_id, entity_type, entity_id, payload, deleted_at
    ) values (
      v_user,
      'chat_message',
      v_message_id::text,
      v_message_payload,
      v_deleted_at
    );

    v_other := case when v_user = v_sender then v_receiver else v_sender end;
    if v_other is null then
      continue;
    end if;

    v_conversation_id := coalesce(v_product_id::text, 'null') || ':' || v_other::text;

    select count(*)::integer
      into v_unread_count
      from public.chat_messages m
     where m.product_id is not distinct from v_product_id
       and m.sender_id = v_other
       and m.receiver_id = v_user
       and (m.is_read is false or m.is_read is null);

    select m.*
      into v_latest
      from public.chat_messages m
     where m.product_id is not distinct from v_product_id
       and (
         (m.sender_id = v_user and m.receiver_id = v_other)
         or
         (m.sender_id = v_other and m.receiver_id = v_user)
       )
     order by m.created_at desc, m.id desc
     limit 1;

    if not found then
      insert into public.user_sync_changes (
        user_id, entity_type, entity_id, payload, deleted_at
      ) values (
        v_user,
        'chat_conversation',
        v_conversation_id,
        '{}'::jsonb,
        (extract(epoch from pg_catalog.clock_timestamp()) * 1000)::bigint
      );

      select count(*)::integer
        into v_total_unread
        from public.chat_messages m
       where m.receiver_id = v_user
         and (m.is_read is false or m.is_read is null);

      insert into public.user_sync_changes (
        user_id, entity_type, entity_id, payload, deleted_at
      ) values (
        v_user, 'chat_unread_count', 'total',
        pg_catalog.jsonb_build_object('count', coalesce(v_total_unread, 0)),
        null
      );
      continue;
    end if;

    select pg_catalog.jsonb_build_object(
      'id', p.id,
      'name', p.name,
      'thumbnail_url', p.thumbnail_url
    )
      into v_product
      from public.products p
     where p.id = v_product_id;
    if v_product is null then
      v_product := pg_catalog.jsonb_build_object(
        'id', v_product_id,
        'name', 'Product',
        'thumbnail_url', null
      );
    end if;

    select coalesce(p.display_name, p.name), p.role
      into v_other_name, v_other_role
      from public.public_profiles p
     where p.id = v_other;

    select coalesce(p.display_name, p.name)
      into v_current_user_name
      from public.public_profiles p
     where p.id = v_user;

    select coalesce(p.display_name, p.name)
      into v_sender_name
      from public.public_profiles p
     where p.id = v_latest.sender_id;

    v_other_is_seller := lower(coalesce(v_other_role, '')) = 'seller';

    v_summary := pg_catalog.jsonb_build_object(
      'conversation_id', v_conversation_id,
      'product_id', v_product_id,
      'product', v_product,
      'buyer_id', case when v_other_is_seller then v_user else v_other end,
      'seller_id', case when v_other_is_seller then v_other else v_user end,
      'is_current_user_seller', not v_other_is_seller,
      'seller_name', case
        when v_other_is_seller then v_other_name
        else v_current_user_name
      end,
      'buyer_name', case
        when v_other_is_seller then v_current_user_name
        else v_other_name
      end,
      'unread_count', coalesce(v_unread_count, 0),
      'last_message', pg_catalog.jsonb_build_object(
        'id', v_latest.id,
        'message', v_latest.message,
        'sender_id', v_latest.sender_id,
        'sender_name', v_sender_name,
        'created_at', v_latest.created_at,
        'is_read', v_latest.is_read
      )
    );

    insert into public.user_sync_changes (
      user_id, entity_type, entity_id, payload, deleted_at
    ) values (
      v_user,
      'chat_conversation',
      v_conversation_id,
      v_summary,
      null
    );

    select count(*)::integer
      into v_total_unread
      from public.chat_messages m
     where m.receiver_id = v_user
       and (m.is_read is false or m.is_read is null);

    insert into public.user_sync_changes (
      user_id, entity_type, entity_id, payload, deleted_at
    ) values (
      v_user, 'chat_unread_count', 'total',
      pg_catalog.jsonb_build_object('count', coalesce(v_total_unread, 0)),
      null
    );
  end loop;

  if tg_op = 'DELETE' then return old; else return new; end if;
end;
$$;

revoke all on function private.capture_chat_message_sync_change()
  from public, anon, authenticated;
