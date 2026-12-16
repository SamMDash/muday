-- Sent messages are immutable; recipients may only acknowledge receipt.
CREATE OR REPLACE FUNCTION public.protect_chat_message_read_receipts()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = pg_catalog, public
AS $$
BEGIN
  IF (SELECT auth.uid()) = OLD.sender_id THEN
    IF to_jsonb(NEW) IS DISTINCT FROM to_jsonb(OLD) THEN
      RAISE EXCEPTION 'Sent messages cannot be edited.'
        USING ERRCODE = '42501';
    END IF;
  ELSIF (SELECT auth.uid()) = OLD.receiver_id THEN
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
  END IF;

  RETURN NEW;
END;
$$;

REVOKE ALL ON FUNCTION public.protect_chat_message_read_receipts()
  FROM PUBLIC, anon, authenticated;
