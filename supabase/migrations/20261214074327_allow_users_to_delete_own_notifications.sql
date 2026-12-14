-- Allow users to remove only their own in-app notifications.
-- The notifications table already has RLS enabled; this policy matches its
-- existing owner-scoped SELECT and UPDATE policies.
CREATE POLICY "Users can delete their own notifications"
ON public.notifications
FOR DELETE
TO authenticated
USING (auth.uid() = user_id);
