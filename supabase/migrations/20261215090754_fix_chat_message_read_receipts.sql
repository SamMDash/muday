-- Allow message recipients to acknowledge messages without granting them
-- permission to alter message content, participants, or product context.
CREATE POLICY "Receivers can mark messages as read"
ON public.chat_messages
FOR UPDATE
TO authenticated
USING ((SELECT auth.uid()) = receiver_id)
WITH CHECK (
  (SELECT auth.uid()) = receiver_id
  AND is_read IS TRUE
);

CREATE OR REPLACE FUNCTION public.protect_chat_message_read_receipts()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  -- A recipient may only change the read-receipt fields on a message.
  -- Sender-owned updates retain the existing sender policy and behavior.
  IF (SELECT auth.uid()) = OLD.receiver_id
     AND (SELECT auth.uid()) <> OLD.sender_id THEN
    IF (to_jsonb(NEW) - ARRAY['is_read', 'read_at'])
       IS DISTINCT FROM
       (to_jsonb(OLD) - ARRAY['is_read', 'read_at']) THEN
      RAISE EXCEPTION 'Recipients may only update message read receipts.';
    END IF;

    IF NEW.is_read IS DISTINCT FROM TRUE THEN
      RAISE EXCEPTION 'Recipients may only mark messages as read.';
    END IF;

    NEW.read_at := COALESCE(NEW.read_at, NOW());
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS protect_chat_message_read_receipts
ON public.chat_messages;

CREATE TRIGGER protect_chat_message_read_receipts
BEFORE UPDATE ON public.chat_messages
FOR EACH ROW
EXECUTE FUNCTION public.protect_chat_message_read_receipts();

CREATE INDEX IF NOT EXISTS idx_chat_messages_unread_by_receiver
ON public.chat_messages (receiver_id, created_at DESC)
WHERE is_read IS NOT TRUE;
