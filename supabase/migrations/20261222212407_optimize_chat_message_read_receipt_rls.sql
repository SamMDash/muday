-- Evaluate auth.uid() once per statement instead of once per candidate row.
-- Preserve the existing recipient-only read-receipt transition constraints.
DROP POLICY IF EXISTS "Recipients can mark received messages read" ON public.chat_messages;

CREATE POLICY "Recipients can mark received messages read"
ON public.chat_messages
FOR UPDATE
TO authenticated
USING (
  (SELECT auth.uid()) = receiver_id
  AND COALESCE(is_read, false) = false
)
WITH CHECK (
  (SELECT auth.uid()) = receiver_id
  AND is_read IS TRUE
  AND read_at IS NOT NULL
);
