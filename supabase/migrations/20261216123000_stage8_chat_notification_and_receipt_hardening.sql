-- Tighten read-receipt ownership and route message notifications to the real inbox.

CREATE OR REPLACE FUNCTION public.protect_chat_message_read_receipts()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF (SELECT auth.uid()) = OLD.receiver_id
     AND (SELECT auth.uid()) <> OLD.sender_id THEN
    IF (to_jsonb(NEW) - ARRAY['is_read', 'read_at'])
       IS DISTINCT FROM
       (to_jsonb(OLD) - ARRAY['is_read', 'read_at']) THEN
      RAISE EXCEPTION 'Recipients may only update message read receipts.'
        USING ERRCODE = '42501';
    END IF;

    IF NEW.is_read IS DISTINCT FROM TRUE THEN
      RAISE EXCEPTION 'Recipients may only mark messages as read.'
        USING ERRCODE = '42501';
    END IF;

    NEW.read_at := COALESCE(OLD.read_at, NOW());
  ELSIF (SELECT auth.uid()) = OLD.sender_id THEN
    IF NEW.is_read IS DISTINCT FROM OLD.is_read
       OR NEW.read_at IS DISTINCT FROM OLD.read_at THEN
      RAISE EXCEPTION 'Senders cannot alter recipient read receipts.'
        USING ERRCODE = '42501';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.protect_chat_message_read_receipts()
  FROM PUBLIC, anon, authenticated;

CREATE OR REPLACE FUNCTION public.validate_chat_message_and_notify()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
DECLARE
  v_preferences jsonb;
  v_message_preview text;
BEGIN
  IF NEW.sender_id = NEW.receiver_id THEN
    RAISE EXCEPTION 'You cannot send a message to yourself.'
      USING ERRCODE = '23514';
  END IF;
  IF NEW.type NOT IN ('text', 'product_reference') THEN
    RAISE EXCEPTION 'Unsupported message type.'
      USING ERRCODE = '23514';
  END IF;
  IF length(btrim(NEW.message)) > 4000 THEN
    RAISE EXCEPTION 'Message exceeds the 4000 character limit.'
      USING ERRCODE = '23514';
  END IF;
  IF EXISTS (
    SELECT 1 FROM public.user_blocks b
    WHERE (b.blocker_id = NEW.sender_id AND b.blocked_id = NEW.receiver_id)
       OR (b.blocker_id = NEW.receiver_id AND b.blocked_id = NEW.sender_id)
  ) THEN
    RAISE EXCEPTION 'Messaging is unavailable for this conversation.'
      USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(p.notification_preferences, '{}'::jsonb)
    INTO v_preferences
  FROM public.profiles p
  WHERE p.id = NEW.receiver_id;

  IF COALESCE((v_preferences ->> 'pauseAll')::boolean, false)
     OR COALESCE((v_preferences ->> 'messageAlerts')::boolean, true) = false THEN
    RETURN NEW;
  END IF;

  v_message_preview := NULLIF(btrim(NEW.message), '');
  IF v_message_preview IS NULL THEN
    v_message_preview := 'Sent you an attachment.';
  ELSIF length(v_message_preview) > 140 THEN
    v_message_preview := left(v_message_preview, 137) || '...';
  END IF;

  INSERT INTO public.notifications (
    user_id, title, body, type, data, is_read, dedupe_key
  )
  VALUES (
    NEW.receiver_id,
    'New message',
    v_message_preview,
    'message',
    jsonb_build_object(
      'path', '/chats',
      'messageId', NEW.id,
      'productId', NEW.product_id,
      'senderId', NEW.sender_id
    ),
    false,
    'chat-message:' || NEW.id::text
  )
  ON CONFLICT (user_id, dedupe_key)
    WHERE dedupe_key IS NOT NULL
  DO NOTHING;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.validate_chat_message_and_notify()
  FROM PUBLIC, anon, authenticated;
