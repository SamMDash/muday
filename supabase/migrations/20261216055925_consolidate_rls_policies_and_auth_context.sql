BEGIN;

-- Buyer profiles: combine owner/admin access by operation and remove overlapping ALL policy.
DROP POLICY IF EXISTS "Admins can do everything with buyer profiles" ON public.buyer_profiles;
DROP POLICY IF EXISTS "Users can insert their own buyer profile" ON public.buyer_profiles;
DROP POLICY IF EXISTS "Users can view their own buyer profile" ON public.buyer_profiles;
DROP POLICY IF EXISTS "Users can update their own buyer profile" ON public.buyer_profiles;

CREATE POLICY "Owners and admins can view buyer profiles"
ON public.buyer_profiles FOR SELECT TO authenticated
USING (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Owners and admins can insert buyer profiles"
ON public.buyer_profiles FOR INSERT TO authenticated
WITH CHECK (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Owners and admins can update buyer profiles"
ON public.buyer_profiles FOR UPDATE TO authenticated
USING (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())))
WITH CHECK (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Admins can delete buyer profiles"
ON public.buyer_profiles FOR DELETE TO authenticated
USING (public.is_admin((SELECT auth.uid())));

-- Profiles: remove duplicate update policies and combine owner/admin access.
DROP POLICY IF EXISTS "Admins can view all profiles" ON public.profiles;
DROP POLICY IF EXISTS "Users can view their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Admins can update any profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile" ON public.profiles;
DROP POLICY IF EXISTS "Users can update their own profile." ON public.profiles;

CREATE POLICY "Owners and admins can view profiles"
ON public.profiles FOR SELECT TO authenticated
USING (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Owners and admins can update profiles"
ON public.profiles FOR UPDATE TO authenticated
USING (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())))
WITH CHECK (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

ALTER POLICY "Admins can delete any profile" ON public.profiles TO authenticated
USING (public.is_admin((SELECT auth.uid())));
ALTER POLICY "Users can insert their own profile." ON public.profiles TO authenticated
WITH CHECK ((SELECT auth.uid()) = id);

-- Seller profiles: public users see only approved sellers; authenticated owners/admins
-- can access the records needed for account management.
DROP POLICY IF EXISTS "Admins can do everything with seller profiles" ON public.seller_profiles;
DROP POLICY IF EXISTS "Users can insert their own seller profile" ON public.seller_profiles;
DROP POLICY IF EXISTS "Anyone can view approved seller profiles" ON public.seller_profiles;
DROP POLICY IF EXISTS "Users can update their own seller profile" ON public.seller_profiles;

CREATE POLICY "Public can view approved seller profiles"
ON public.seller_profiles FOR SELECT TO anon
USING (approval_status = 'approved');

CREATE POLICY "Authenticated users can view approved or owned seller profiles"
ON public.seller_profiles FOR SELECT TO authenticated
USING (
  approval_status = 'approved'
  OR id = (SELECT auth.uid())
  OR public.is_admin((SELECT auth.uid()))
);

CREATE POLICY "Owners and admins can insert seller profiles"
ON public.seller_profiles FOR INSERT TO authenticated
WITH CHECK (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Owners and admins can update seller profiles"
ON public.seller_profiles FOR UPDATE TO authenticated
USING (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())))
WITH CHECK (id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Admins can delete seller profiles"
ON public.seller_profiles FOR DELETE TO authenticated
USING (public.is_admin((SELECT auth.uid())));

-- Products: separate anonymous catalogue access from authenticated seller/admin access.
DROP POLICY IF EXISTS "Admins can do everything with products" ON public.products;
DROP POLICY IF EXISTS "Sellers can delete their own products" ON public.products;
DROP POLICY IF EXISTS "Sellers can insert their own products" ON public.products;
DROP POLICY IF EXISTS "Anyone can view approved products" ON public.products;
DROP POLICY IF EXISTS "Sellers can view their own products" ON public.products;
DROP POLICY IF EXISTS "Sellers can update their own products" ON public.products;

CREATE POLICY "Public can view approved products"
ON public.products FOR SELECT TO anon
USING (status = 'approved');

CREATE POLICY "Authenticated users can view approved or owned products"
ON public.products FOR SELECT TO authenticated
USING (
  status = 'approved'
  OR seller_id = (SELECT auth.uid())
  OR public.is_admin((SELECT auth.uid()))
);

CREATE POLICY "Sellers and admins can insert products"
ON public.products FOR INSERT TO authenticated
WITH CHECK (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Sellers and admins can update products"
ON public.products FOR UPDATE TO authenticated
USING (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())))
WITH CHECK (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

CREATE POLICY "Sellers and admins can delete products"
ON public.products FOR DELETE TO authenticated
USING (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

-- Chat messages: combine sender-edit and receiver-read updates. The existing trigger
-- still restricts recipients to read-receipt fields only.
DROP POLICY IF EXISTS "Receivers can mark messages as read" ON public.chat_messages;
DROP POLICY IF EXISTS "Senders can edit their own messages" ON public.chat_messages;

CREATE POLICY "Participants can update messages"
ON public.chat_messages FOR UPDATE TO authenticated
USING (
  (SELECT auth.uid()) = sender_id
  OR (SELECT auth.uid()) = receiver_id
)
WITH CHECK (
  (SELECT auth.uid()) = sender_id
  OR ((SELECT auth.uid()) = receiver_id AND is_read IS TRUE)
);

ALTER POLICY "Senders can delete their own messages" ON public.chat_messages TO authenticated
USING ((SELECT auth.uid()) = sender_id);
ALTER POLICY "Users can send messages" ON public.chat_messages TO authenticated
WITH CHECK ((SELECT auth.uid()) = sender_id);
ALTER POLICY "Users can view their messages" ON public.chat_messages TO authenticated
USING ((SELECT auth.uid()) = sender_id OR (SELECT auth.uid()) = receiver_id);

-- Reports: authenticated users can submit their own; admins can review and moderate.
DROP POLICY IF EXISTS "Admins can view and manage reports" ON public.content_reports;
DROP POLICY IF EXISTS "Users can file reports" ON public.content_reports;

CREATE POLICY "Users and admins can file reports"
ON public.content_reports FOR INSERT TO authenticated
WITH CHECK (
  reporter_id = (SELECT auth.uid())
  OR public.is_admin((SELECT auth.uid()))
);

CREATE POLICY "Admins can view reports"
ON public.content_reports FOR SELECT TO authenticated
USING (public.is_admin((SELECT auth.uid())));

CREATE POLICY "Admins can update reports"
ON public.content_reports FOR UPDATE TO authenticated
USING (public.is_admin((SELECT auth.uid())))
WITH CHECK (public.is_admin((SELECT auth.uid())));

CREATE POLICY "Admins can delete reports"
ON public.content_reports FOR DELETE TO authenticated
USING (public.is_admin((SELECT auth.uid())));

GRANT SELECT, INSERT, UPDATE, DELETE ON public.content_reports TO authenticated;

-- Buyer/seller/admin fulfillment visibility in one policy. Service role bypasses RLS;
-- authenticated sellers/admins and buyers retain their intended visibility.
DROP POLICY IF EXISTS "Buyers can view fulfillments for their orders" ON public.order_fulfillments;
DROP POLICY IF EXISTS "Sellers can view own fulfillments" ON public.order_fulfillments;
DROP POLICY IF EXISTS "Service role can insert fulfillments" ON public.order_fulfillments;

CREATE POLICY "Buyers sellers and admins can view fulfillments"
ON public.order_fulfillments FOR SELECT TO authenticated
USING (
  seller_id = (SELECT auth.uid())
  OR public.is_admin((SELECT auth.uid()))
  OR EXISTS (
    SELECT 1
    FROM public.orders o
    WHERE o.id = order_fulfillments.order_id
      AND o.user_id = (SELECT auth.uid())
  )
);

ALTER POLICY "Sellers can update own fulfillments" ON public.order_fulfillments TO authenticated
USING (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())))
WITH CHECK (seller_id = (SELECT auth.uid()) OR public.is_admin((SELECT auth.uid())));

-- Grant only the privileges required by the existing per-user policies.
ALTER POLICY "Users can manage their own addresses" ON public.addresses TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

ALTER POLICY "Users can manage their own carts" ON public.carts TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

ALTER POLICY "Users can insert their own orders" ON public.orders TO authenticated
WITH CHECK ((SELECT auth.uid()) = user_id);

ALTER POLICY "Users can view their own notifications" ON public.notifications TO authenticated
USING ((SELECT auth.uid()) = user_id);

ALTER POLICY "Users can update their own notifications" ON public.notifications TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

ALTER POLICY "Users can delete their own notifications" ON public.notifications TO authenticated
USING ((SELECT auth.uid()) = user_id);

GRANT SELECT, UPDATE, DELETE ON public.notifications TO authenticated;

ALTER POLICY "Users can block other users" ON public.user_blocks TO authenticated
WITH CHECK ((SELECT auth.uid()) = blocker_id);

ALTER POLICY "Users can unblock users" ON public.user_blocks TO authenticated
USING ((SELECT auth.uid()) = blocker_id);

ALTER POLICY "Users can view their blocks" ON public.user_blocks TO authenticated
USING ((SELECT auth.uid()) = blocker_id);

GRANT SELECT, INSERT, DELETE ON public.user_blocks TO authenticated;

ALTER POLICY "Users can manage their own wishlists" ON public.wishlists TO authenticated
USING ((SELECT auth.uid()) = user_id)
WITH CHECK ((SELECT auth.uid()) = user_id);

-- Cache JWT context once per statement for remaining policies that still call auth helpers.
DO $$
DECLARE
  p RECORD;
  v_qual TEXT;
  v_check TEXT;
  v_sql TEXT;
BEGIN
  FOR p IN
    SELECT * FROM pg_policies
    WHERE schemaname = 'public'
  LOOP
    v_qual := p.qual;
    v_check := p.with_check;

    IF v_qual IS NOT NULL THEN
      IF POSITION('select auth.uid()' IN LOWER(v_qual)) = 0 THEN
        v_qual := REPLACE(v_qual, 'auth.uid()', '(SELECT auth.uid())');
      END IF;
      IF POSITION('select auth.role()' IN LOWER(v_qual)) = 0 THEN
        v_qual := REPLACE(v_qual, 'auth.role()', '(SELECT auth.role())');
      END IF;
    END IF;

    IF v_check IS NOT NULL THEN
      IF POSITION('select auth.uid()' IN LOWER(v_check)) = 0 THEN
        v_check := REPLACE(v_check, 'auth.uid()', '(SELECT auth.uid())');
      END IF;
      IF POSITION('select auth.role()' IN LOWER(v_check)) = 0 THEN
        v_check := REPLACE(v_check, 'auth.role()', '(SELECT auth.role())');
      END IF;
    END IF;

    IF v_qual IS DISTINCT FROM p.qual OR v_check IS DISTINCT FROM p.with_check THEN
      v_sql := FORMAT('ALTER POLICY %I ON %I.%I', p.policyname, p.schemaname, p.tablename);
      IF v_qual IS NOT NULL THEN
        v_sql := v_sql || FORMAT(' USING (%s)', v_qual);
      END IF;
      IF v_check IS NOT NULL THEN
        v_sql := v_sql || FORMAT(' WITH CHECK (%s)', v_check);
      END IF;
      EXECUTE v_sql;
    END IF;
  END LOOP;
END
$$;

COMMIT;
