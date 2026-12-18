-- ============================================================================
-- Migration: 20261117000000_phase2_p1_seller_fulfillment.sql
-- Description: Phase 2 P1 Seller Order Fulfillment Workflow:
--   1. Creates normalized public.order_fulfillments table with RLS and check constraints.
--   2. Provides security-barrier view public.seller_order_fulfillments_view for sellers.
--   3. Enforces valid fulfillment status lifecycle and field immutability at database boundary.
--   4. Derives parent order progress automatically from independent seller fulfillment records.
--   5. Synchronizes order creation and payment confirmation to seller fulfillment records.
--   6. Restricts direct SELECT on public.orders to buyers and admins (sellers query fulfillments).
--   7. Backfills fulfillment records for all existing orders.
-- ============================================================================

-- 1. Create order_fulfillments table
CREATE TABLE IF NOT EXISTS public.order_fulfillments (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    seller_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'processing'
        CHECK (status IN ('pending', 'processing', 'shipped', 'delivered', 'cancelled')),
    items JSONB NOT NULL DEFAULT '[]'::jsonb,
    subtotal DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    tracking_number TEXT,
    shipping_carrier TEXT,
    fulfillment_notes TEXT,
    shipped_at TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT uq_order_seller_fulfillment UNIQUE (order_id, seller_id)
);

-- 2. Indexes
CREATE INDEX IF NOT EXISTS idx_order_fulfillments_seller_id ON public.order_fulfillments(seller_id);
CREATE INDEX IF NOT EXISTS idx_order_fulfillments_order_id ON public.order_fulfillments(order_id);
CREATE INDEX IF NOT EXISTS idx_order_fulfillments_status ON public.order_fulfillments(status);
CREATE INDEX IF NOT EXISTS idx_order_fulfillments_created_at ON public.order_fulfillments(created_at DESC);

-- 3. Row-Level Security on order_fulfillments
ALTER TABLE public.order_fulfillments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Sellers can view own fulfillments" ON public.order_fulfillments;
CREATE POLICY "Sellers can view own fulfillments" ON public.order_fulfillments
    FOR SELECT TO authenticated
    USING (
        seller_id = auth.uid()
        OR public.is_admin(auth.uid())
        OR auth.role() = 'service_role'
    );

DROP POLICY IF EXISTS "Buyers can view fulfillments for their orders" ON public.order_fulfillments;
CREATE POLICY "Buyers can view fulfillments for their orders" ON public.order_fulfillments
    FOR SELECT TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.orders o
            WHERE o.id = order_fulfillments.order_id
            AND o.user_id = auth.uid()
        )
    );

DROP POLICY IF EXISTS "Sellers can update own fulfillments" ON public.order_fulfillments;
CREATE POLICY "Sellers can update own fulfillments" ON public.order_fulfillments
    FOR UPDATE TO authenticated
    USING (
        seller_id = auth.uid()
        OR public.is_admin(auth.uid())
        OR auth.role() = 'service_role'
    )
    WITH CHECK (
        seller_id = auth.uid()
        OR public.is_admin(auth.uid())
        OR auth.role() = 'service_role'
    );

DROP POLICY IF EXISTS "Service role can insert fulfillments" ON public.order_fulfillments;
CREATE POLICY "Service role can insert fulfillments" ON public.order_fulfillments
    FOR INSERT TO authenticated, service_role
    WITH CHECK (
        auth.role() = 'service_role'
        OR public.is_admin(auth.uid())
        OR public.is_privileged_caller()
    );

-- 4. Secure View for Seller Fulfillment List & Detail
CREATE OR REPLACE VIEW public.seller_order_fulfillments_view
WITH (security_barrier = true) AS
SELECT
    f.id AS fulfillment_id,
    f.order_id,
    f.seller_id,
    f.status AS fulfillment_status,
    f.items,
    f.subtotal,
    f.tracking_number,
    f.shipping_carrier,
    f.fulfillment_notes,
    f.shipped_at,
    f.delivered_at,
    f.cancelled_at,
    f.created_at,
    f.updated_at,
    o.created_at AS order_created_at,
    o.status AS order_status,
    o.is_paid,
    o.currency,
    p.name AS buyer_name,
    p.display_name AS buyer_display_name
FROM public.order_fulfillments f
JOIN public.orders o ON o.id = f.order_id
LEFT JOIN public.profiles p ON p.id = o.user_id;

GRANT SELECT ON public.seller_order_fulfillments_view TO authenticated, anon;

-- 5. Trigger: Enforce Fulfillment Immutability & Status Transitions at Database Boundary
CREATE OR REPLACE FUNCTION public.protect_order_fulfillment_update()
RETURNS TRIGGER AS $$
BEGIN
    -- Core fields cannot be modified
    IF NEW.id <> OLD.id THEN
        RAISE EXCEPTION 'Fulfillment ID is immutable.';
    END IF;

    IF NEW.order_id <> OLD.order_id THEN
        RAISE EXCEPTION 'Order ID reference on fulfillment is immutable.';
    END IF;

    IF NEW.seller_id <> OLD.seller_id THEN
        RAISE EXCEPTION 'Seller ID on fulfillment is immutable.';
    END IF;

    IF NEW.items IS DISTINCT FROM OLD.items THEN
        RAISE EXCEPTION 'Fulfillment items are immutable.';
    END IF;

    IF NEW.subtotal IS DISTINCT FROM OLD.subtotal THEN
        RAISE EXCEPTION 'Fulfillment subtotal is immutable.';
    END IF;

    -- Status transition validation
    IF NEW.status IS DISTINCT FROM OLD.status THEN
        IF OLD.status = 'pending' THEN
            -- Pending orders cannot be fulfilled until paid
            IF NEW.status <> 'processing' AND NOT public.is_privileged_caller() THEN
                RAISE EXCEPTION 'Cannot fulfill order before payment confirmation.';
            END IF;
        ELSIF OLD.status = 'processing' THEN
            IF NEW.status NOT IN ('shipped', 'cancelled') THEN
                RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', NEW.status;
            END IF;
            IF NEW.status = 'shipped' THEN
                NEW.shipped_at := COALESCE(NEW.shipped_at, NOW());
            ELSIF NEW.status = 'cancelled' THEN
                NEW.cancelled_at := COALESCE(NEW.cancelled_at, NOW());
            END IF;
        ELSIF OLD.status = 'shipped' THEN
            IF NEW.status NOT IN ('delivered') THEN
                RAISE EXCEPTION 'Invalid status transition from shipped to % (allowed: delivered).', NEW.status;
            END IF;
            IF NEW.status = 'delivered' THEN
                NEW.delivered_at := COALESCE(NEW.delivered_at, NOW());
            END IF;
        ELSIF OLD.status IN ('delivered', 'cancelled') THEN
            RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', OLD.status, NEW.status;
        END IF;
    END IF;

    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_protect_order_fulfillment_update ON public.order_fulfillments;
CREATE TRIGGER trigger_protect_order_fulfillment_update
    BEFORE UPDATE ON public.order_fulfillments
    FOR EACH ROW
    EXECUTE FUNCTION public.protect_order_fulfillment_update();

-- 6. Trigger: Synchronize Parent Order Progress From Independent Seller Fulfillments
CREATE OR REPLACE FUNCTION public.sync_order_fulfillment_progress()
RETURNS TRIGGER AS $$
DECLARE
    v_target_order_id UUID;
    v_total_fulfillments INT;
    v_delivered_count INT;
    v_shipped_count INT;
    v_cancelled_count INT;
    v_processing_count INT;
    v_new_order_status TEXT;
    v_is_delivered BOOLEAN := FALSE;
    v_parent_order RECORD;
BEGIN
    v_target_order_id := COALESCE(NEW.order_id, OLD.order_id);

    SELECT * INTO v_parent_order
    FROM public.orders
    WHERE id = v_target_order_id;

    IF NOT FOUND THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE status = 'delivered'),
        COUNT(*) FILTER (WHERE status = 'shipped'),
        COUNT(*) FILTER (WHERE status = 'cancelled'),
        COUNT(*) FILTER (WHERE status = 'processing')
    INTO
        v_total_fulfillments,
        v_delivered_count,
        v_shipped_count,
        v_cancelled_count,
        v_processing_count
    FROM public.order_fulfillments
    WHERE order_id = v_target_order_id;

    IF v_total_fulfillments = 0 THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    -- Derive parent order status:
    -- 1. If all fulfillments are cancelled -> parent is cancelled
    IF v_cancelled_count = v_total_fulfillments THEN
        v_new_order_status := 'cancelled';
        v_is_delivered := FALSE;
    -- 2. If all active fulfillments are delivered (at least one delivered, rest cancelled) -> parent is delivered
    ELSIF v_delivered_count > 0 AND (v_delivered_count + v_cancelled_count) = v_total_fulfillments THEN
        v_new_order_status := 'delivered';
        v_is_delivered := TRUE;
    -- 3. If any fulfillment is shipped or delivered -> parent is shipped (partially shipped across sellers)
    ELSIF (v_shipped_count + v_delivered_count) > 0 THEN
        v_new_order_status := 'shipped';
        v_is_delivered := FALSE;
    -- 4. If any fulfillment is processing -> parent is processing
    ELSIF v_processing_count > 0 THEN
        v_new_order_status := 'processing';
        v_is_delivered := FALSE;
    ELSE
        v_new_order_status := 'pending';
        v_is_delivered := FALSE;
    END IF;

    -- Avoid recursive updates if parent status and delivery state already match
    IF v_parent_order.status = v_new_order_status AND v_parent_order.is_delivered = v_is_delivered THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    -- Update parent order status without triggering user cancellation checks
    UPDATE public.orders
    SET status = v_new_order_status,
        is_delivered = v_is_delivered,
        delivered_at = CASE WHEN v_is_delivered AND delivered_at IS NULL THEN NOW() ELSE delivered_at END,
        updated_at = NOW()
    WHERE id = v_target_order_id;

    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_sync_order_fulfillment_progress ON public.order_fulfillments;
CREATE TRIGGER trigger_sync_order_fulfillment_progress
    AFTER INSERT OR UPDATE OF status ON public.order_fulfillments
    FOR EACH ROW
    EXECUTE FUNCTION public.sync_order_fulfillment_progress();

-- 7. Update protect_order_update to permit fulfillment progress updates
CREATE OR REPLACE FUNCTION public.protect_order_update()
RETURNS TRIGGER AS $$
BEGIN
    IF NOT public.is_privileged_caller() THEN
        -- Prevent changing is_paid, amounts, currency, or payment confirmation
        IF NEW.is_paid IS DISTINCT FROM OLD.is_paid
           OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
           OR NEW.payment_result IS DISTINCT FROM OLD.payment_result
           OR NEW.total_price IS DISTINCT FROM OLD.total_price
           OR NEW.tax_price IS DISTINCT FROM OLD.tax_price
           OR NEW.currency IS DISTINCT FROM OLD.currency
           OR NEW.order_items IS DISTINCT FROM OLD.order_items THEN
            RAISE EXCEPTION 'Unauthorized: Order payment status, totals, and currency can only be updated by the payment service or administrator.';
        END IF;

        -- Status transitions
        IF NEW.status IS DISTINCT FROM OLD.status THEN
            -- 1. Buyer can cancel their own pending order
            IF (OLD.status = 'pending' AND NEW.status = 'cancelled' AND auth.uid() = OLD.user_id) THEN
                -- Allowed
                NULL;
            -- 2. Fulfillment progress update (from order_fulfillments trigger)
            ELSIF (
                OLD.is_paid = TRUE
                AND NEW.is_paid = OLD.is_paid
                AND NEW.total_price = OLD.total_price
                AND NEW.status IN ('processing', 'shipped', 'delivered', 'cancelled')
                AND EXISTS (
                    SELECT 1 FROM public.order_fulfillments f
                    WHERE f.order_id = OLD.id
                    AND (f.seller_id = auth.uid() OR public.is_order_seller(OLD.order_items, auth.uid()))
                )
            ) THEN
                -- Allowed
                NULL;
            ELSE
                RAISE EXCEPTION 'Unauthorized: Users may only cancel their own pending orders.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- 8. Helper & Trigger to Synchronize Orders to Order Fulfillments
CREATE OR REPLACE FUNCTION public.sync_order_to_fulfillments()
RETURNS TRIGGER AS $$
DECLARE
    v_rec RECORD;
BEGIN
    IF NEW.order_items IS NULL OR jsonb_typeof(NEW.order_items) <> 'array' THEN
        RETURN NEW;
    END IF;

    -- Aggregate items per seller
    FOR v_rec IN
        SELECT
            p.seller_id,
            jsonb_agg(
                jsonb_build_object(
                    'product', item->>'product',
                    'name', COALESCE(item->>'name', p.name, 'Product'),
                    'qty', COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1),
                    'price', COALESCE((item->>'price')::numeric, p.price, 0.0),
                    'image', COALESCE(item->>'image', p.thumbnail_url, '')
                )
            ) AS items,
            SUM(
                COALESCE((item->>'price')::numeric, p.price, 0.0) *
                COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1)
            ) AS subtotal
        FROM jsonb_array_elements(NEW.order_items) item
        JOIN public.products p ON p.id = (item->>'product')::uuid
        WHERE p.seller_id IS NOT NULL
        GROUP BY p.seller_id
    LOOP
        INSERT INTO public.order_fulfillments (
            order_id,
            seller_id,
            status,
            items,
            subtotal
        )
        VALUES (
            NEW.id,
            v_rec.seller_id,
            CASE
                WHEN NEW.is_delivered THEN 'delivered'
                WHEN NEW.status = 'cancelled' THEN 'cancelled'
                WHEN NEW.is_paid THEN 'processing'
                ELSE 'pending'
            END,
            v_rec.items,
            v_rec.subtotal
        )
        ON CONFLICT (order_id, seller_id) DO UPDATE
        SET
            status = CASE
                WHEN public.order_fulfillments.status = 'pending' AND NEW.is_paid THEN 'processing'
                WHEN NEW.status = 'cancelled' THEN 'cancelled'
                ELSE public.order_fulfillments.status
            END,
            items = EXCLUDED.items,
            subtotal = EXCLUDED.subtotal,
            updated_at = NOW();
    END LOOP;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

DROP TRIGGER IF EXISTS trigger_sync_order_to_fulfillments ON public.orders;
CREATE TRIGGER trigger_sync_order_to_fulfillments
    AFTER INSERT OR UPDATE OF order_items, is_paid ON public.orders
    FOR EACH ROW
    EXECUTE FUNCTION public.sync_order_to_fulfillments();

-- 9. Backfill existing orders into order_fulfillments
DO $$
DECLARE
    v_order RECORD;
    v_rec RECORD;
BEGIN
    FOR v_order IN SELECT * FROM public.orders WHERE order_items IS NOT NULL LOOP
        FOR v_rec IN
            SELECT
                p.seller_id,
                jsonb_agg(
                    jsonb_build_object(
                        'product', item->>'product',
                        'name', COALESCE(item->>'name', p.name, 'Product'),
                        'qty', COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1),
                        'price', COALESCE((item->>'price')::numeric, p.price, 0.0),
                        'image', COALESCE(item->>'image', p.thumbnail_url, '')
                    )
                ) AS items,
                SUM(
                    COALESCE((item->>'price')::numeric, p.price, 0.0) *
                    COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1)
                ) AS subtotal
            FROM jsonb_array_elements(v_order.order_items) item
            JOIN public.products p ON p.id = (item->>'product')::uuid
            WHERE p.seller_id IS NOT NULL
            GROUP BY p.seller_id
        LOOP
            INSERT INTO public.order_fulfillments (
                order_id,
                seller_id,
                status,
                items,
                subtotal,
                tracking_number,
                shipped_at,
                delivered_at
            )
            VALUES (
                v_order.id,
                v_rec.seller_id,
                CASE
                    WHEN v_order.is_delivered THEN 'delivered'
                    WHEN v_order.status = 'cancelled' THEN 'cancelled'
                    WHEN v_order.is_paid THEN 'processing'
                    ELSE 'pending'
                END,
                v_rec.items,
                v_rec.subtotal,
                v_order.tracking_number,
                CASE WHEN v_order.tracking_number IS NOT NULL THEN v_order.updated_at ELSE NULL END,
                v_order.delivered_at
            )
            ON CONFLICT (order_id, seller_id) DO NOTHING;
        END LOOP;
    END LOOP;
END $$;

-- 10. RPC: update_seller_fulfillment_status
CREATE OR REPLACE FUNCTION public.update_seller_fulfillment_status(
    p_fulfillment_id UUID,
    p_status TEXT,
    p_tracking_number TEXT DEFAULT NULL,
    p_shipping_carrier TEXT DEFAULT NULL,
    p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_fulfillment RECORD;
    v_caller_id UUID;
    v_is_admin BOOLEAN;
    v_new_status TEXT;
BEGIN
    v_caller_id := auth.uid();
    v_is_admin := public.is_admin(v_caller_id);

    IF v_caller_id IS NULL AND auth.role() <> 'service_role' THEN
        RAISE EXCEPTION 'Not authenticated.';
    END IF;

    -- Lock fulfillment row for update
    SELECT * INTO v_fulfillment
    FROM public.order_fulfillments
    WHERE id = p_fulfillment_id
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Fulfillment record % not found.', p_fulfillment_id;
    END IF;

    -- Authorization check: caller must be the seller or admin or service_role
    IF auth.role() <> 'service_role' AND NOT v_is_admin AND v_fulfillment.seller_id <> v_caller_id THEN
        RAISE EXCEPTION 'Unauthorized: You can only update your own fulfillment records.';
    END IF;

    v_new_status := LOWER(TRIM(p_status));

    -- Validate status transition
    IF v_fulfillment.status = v_new_status THEN
        -- Allow updating tracking info while in current status
        UPDATE public.order_fulfillments
        SET tracking_number = COALESCE(p_tracking_number, tracking_number),
            shipping_carrier = COALESCE(p_shipping_carrier, shipping_carrier),
            fulfillment_notes = COALESCE(p_notes, fulfillment_notes),
            updated_at = NOW()
        WHERE id = p_fulfillment_id;

        RETURN jsonb_build_object(
            'success', true,
            'fulfillment_id', p_fulfillment_id,
            'status', v_new_status,
            'message', 'Fulfillment details updated.'
        );
    END IF;

    -- Enforce valid transitions
    IF v_fulfillment.status = 'pending' THEN
        RAISE EXCEPTION 'Cannot fulfill order before payment confirmation.';
    ELSIF v_fulfillment.status = 'processing' THEN
        IF v_new_status NOT IN ('shipped', 'cancelled') THEN
            RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', v_new_status;
        END IF;
    ELSIF v_fulfillment.status = 'shipped' THEN
        IF v_new_status NOT IN ('delivered') THEN
            RAISE EXCEPTION 'Invalid status transition from shipped to % (allowed: delivered).', v_new_status;
        END IF;
    ELSIF v_fulfillment.status IN ('delivered', 'cancelled') THEN
        RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', v_fulfillment.status, v_new_status;
    ELSE
        RAISE EXCEPTION 'Unknown fulfillment status %.', v_fulfillment.status;
    END IF;

    -- Apply status update
    UPDATE public.order_fulfillments
    SET status = v_new_status,
        tracking_number = COALESCE(p_tracking_number, tracking_number),
        shipping_carrier = COALESCE(p_shipping_carrier, shipping_carrier),
        fulfillment_notes = COALESCE(p_notes, fulfillment_notes),
        shipped_at = CASE WHEN v_new_status = 'shipped' AND shipped_at IS NULL THEN NOW() ELSE shipped_at END,
        delivered_at = CASE WHEN v_new_status = 'delivered' AND delivered_at IS NULL THEN NOW() ELSE delivered_at END,
        cancelled_at = CASE WHEN v_new_status = 'cancelled' AND cancelled_at IS NULL THEN NOW() ELSE cancelled_at END,
        updated_at = NOW()
    WHERE id = p_fulfillment_id;

    RETURN jsonb_build_object(
        'success', true,
        'fulfillment_id', p_fulfillment_id,
        'status', v_new_status,
        'message', format('Fulfillment status updated to %s.', v_new_status)
    );
END;
$$;

-- 11. RPC: get_seller_fulfillment_summary
CREATE OR REPLACE FUNCTION public.get_seller_fulfillment_summary()
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_seller_id UUID;
    v_total INT;
    v_processing INT;
    v_shipped INT;
    v_delivered INT;
    v_cancelled INT;
    v_total_revenue NUMERIC;
BEGIN
    v_seller_id := auth.uid();
    IF v_seller_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated.';
    END IF;

    SELECT
        COUNT(*),
        COUNT(*) FILTER (WHERE status = 'processing'),
        COUNT(*) FILTER (WHERE status = 'shipped'),
        COUNT(*) FILTER (WHERE status = 'delivered'),
        COUNT(*) FILTER (WHERE status = 'cancelled'),
        COALESCE(SUM(subtotal) FILTER (WHERE status IN ('processing', 'shipped', 'delivered')), 0.00)
    INTO
        v_total,
        v_processing,
        v_shipped,
        v_delivered,
        v_cancelled,
        v_total_revenue
    FROM public.order_fulfillments
    WHERE seller_id = v_seller_id;

    RETURN jsonb_build_object(
        'total_orders', v_total,
        'processing', v_processing,
        'shipped', v_shipped,
        'delivered', v_delivered,
        'cancelled', v_cancelled,
        'total_revenue', v_total_revenue
    );
END;
$$;

-- 12. Update orders RLS policy to protect other sellers' order details
-- Direct SELECT on orders is restricted to buyers, admins, and service_role.
-- Sellers retrieve their own items and fulfillments via order_fulfillments and seller_order_fulfillments_view.
DROP POLICY IF EXISTS "Buyers, sellers, and admins can view orders" ON public.orders;
DROP POLICY IF EXISTS "Buyers and admins can view orders" ON public.orders;
CREATE POLICY "Buyers and admins can view orders" ON public.orders
    FOR SELECT USING (
        auth.role() = 'service_role'
        OR auth.uid() = user_id
        OR public.is_admin(auth.uid())
    );

-- Permissions
GRANT SELECT, INSERT, UPDATE, DELETE ON public.order_fulfillments TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.update_seller_fulfillment_status TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_seller_fulfillment_summary TO authenticated, service_role;
