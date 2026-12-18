ALTER TABLE public.orders
  ADD COLUMN IF NOT EXISTS idempotency_key UUID,
  ADD COLUMN IF NOT EXISTS inventory_reserved BOOLEAN NOT NULL DEFAULT FALSE;

ALTER TABLE public.order_fulfillments
  ADD COLUMN IF NOT EXISTS inventory_reserved BOOLEAN NOT NULL DEFAULT FALSE;

CREATE UNIQUE INDEX IF NOT EXISTS orders_user_id_idempotency_key_uidx
  ON public.orders(user_id, idempotency_key)
  WHERE idempotency_key IS NOT NULL;

CREATE INDEX IF NOT EXISTS order_fulfillments_reserved_by_order_idx
  ON public.order_fulfillments(order_id)
  WHERE inventory_reserved IS TRUE;

COMMENT ON COLUMN public.orders.inventory_reserved IS
  'True while stock remains allocated to this order; false after cancellation releases it.';
COMMENT ON COLUMN public.orders.idempotency_key IS
  'Client-generated request key, unique per user, to prevent duplicate order creation.';
COMMENT ON COLUMN public.order_fulfillments.inventory_reserved IS
  'True while this seller package still holds allocated stock; cleared when cancelled.';

CREATE OR REPLACE FUNCTION public.guard_client_managed_payment_fields()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    IF public.is_privileged_caller() THEN
        RETURN NEW;
    END IF;

    IF TG_TABLE_NAME = 'orders' THEN
        IF TG_OP = 'INSERT' THEN
            NEW.is_paid := FALSE;
            NEW.paid_at := NULL;
            NEW.payment_result := NULL;
            NEW.inventory_reserved := FALSE;
        ELSIF TG_OP = 'UPDATE' THEN
            IF NEW.is_paid IS DISTINCT FROM OLD.is_paid
                OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
                OR NEW.payment_result IS DISTINCT FROM OLD.payment_result THEN
                RAISE EXCEPTION 'Order payment state can only be changed by verified payment processing.';
            END IF;

            IF NEW.inventory_reserved IS DISTINCT FROM OLD.inventory_reserved
               AND COALESCE(current_setting('app.inventory_maintenance', TRUE), '') <> 'true' THEN
                RAISE EXCEPTION 'Order inventory allocation is server-managed.';
            END IF;
        END IF;
    ELSIF TG_TABLE_NAME = 'buyer_profiles' THEN
        IF TG_OP = 'INSERT' THEN
            NEW.registration_fee_paid := FALSE;
            NEW.registration_payment_method := NULL;
            NEW.membership_status := 'inactive';
            NEW.membership_expires_at := NULL;
            NEW.active_subscription_id := NULL;
        ELSIF TG_OP = 'UPDATE' THEN
            IF NEW.registration_fee_paid IS DISTINCT FROM OLD.registration_fee_paid
                OR NEW.registration_payment_method IS DISTINCT FROM OLD.registration_payment_method
                OR NEW.membership_status IS DISTINCT FROM OLD.membership_status
                OR NEW.membership_expires_at IS DISTINCT FROM OLD.membership_expires_at
                OR NEW.active_subscription_id IS DISTINCT FROM OLD.active_subscription_id THEN
                RAISE EXCEPTION 'Buyer membership state can only be changed by verified store purchase processing.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.protect_order_insert()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_user_id UUID;
    v_profile_role TEXT;
    v_line RECORD;
    v_product RECORD;
    v_product_currency TEXT;
    v_currency TEXT;
    v_subtotal NUMERIC := 0;
    v_delivery_fee NUMERIC := 0;
    v_zone TEXT;
    v_country TEXT;
    v_shipping_address JSONB;
    v_default_address JSONB;
    v_order_items JSONB := '[]'::JSONB;
BEGIN
    -- Trusted server-role inserts are reserved for verified backend workflows.
    IF auth.role() = 'service_role' THEN
        NEW.idempotency_key := COALESCE(NEW.idempotency_key, gen_random_uuid());
        RETURN NEW;
    END IF;

    v_user_id := auth.uid();
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED: Sign in before placing an order.';
    END IF;

    SELECT role
    INTO v_profile_role
    FROM public.profiles
    WHERE id = v_user_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'PROFILE_REQUIRED: Complete your account profile before placing an order.';
    END IF;

    IF v_profile_role = 'buyer' AND NOT public.has_active_membership(v_user_id) THEN
        RAISE EXCEPTION 'MEMBERSHIP_REQUIRED: An active buyer membership is required to place orders.';
    END IF;

    IF COALESCE(NEW.payment_method, 'direct') <> 'direct' THEN
        RAISE EXCEPTION 'PAYMENT_METHOD_DISABLED: Online product payments are not enabled yet. Choose direct seller settlement.';
    END IF;

    IF NEW.order_items IS NULL OR jsonb_typeof(NEW.order_items) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'INVALID_ORDER_ITEMS: Order items must be a JSON array.';
    END IF;

    IF jsonb_array_length(NEW.order_items) < 1 OR jsonb_array_length(NEW.order_items) > 50 THEN
        RAISE EXCEPTION 'INVALID_ORDER_ITEMS: An order must contain between 1 and 50 product lines.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM jsonb_array_elements(NEW.order_items) AS e(item)
        WHERE jsonb_typeof(e.item) IS DISTINCT FROM 'object'
           OR COALESCE(e.item->>'product_id', e.item->>'id', e.item->>'product', '')
                !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
           OR COALESCE(e.item->>'qty', e.item->>'quantity', '') !~ '^[1-9][0-9]?$'
    ) THEN
        RAISE EXCEPTION 'INVALID_ORDER_ITEMS: Each line must contain a valid product ID and quantity from 1 to 99.';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM (
            SELECT
                CASE
                    WHEN COALESCE(e.item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                        THEN (e.item->>'product_id')::UUID
                    WHEN COALESCE(e.item->>'id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                        THEN (e.item->>'id')::UUID
                    ELSE (e.item->>'product')::UUID
                END AS product_id,
                SUM(COALESCE(NULLIF(e.item->>'qty', '')::INTEGER, NULLIF(e.item->>'quantity', '')::INTEGER)) AS quantity
            FROM jsonb_array_elements(NEW.order_items) AS e(item)
            GROUP BY 1
        ) grouped_lines
        WHERE grouped_lines.quantity > 99
    ) THEN
        RAISE EXCEPTION 'INVALID_ORDER_ITEMS: Combined quantity for a product cannot exceed 99.';
    END IF;

    -- Resolve a supplied address or fall back to the user's default/most recent saved address.
    v_shipping_address := CASE
        WHEN jsonb_typeof(NEW.shipping_address) = 'object' THEN NEW.shipping_address
        ELSE '{}'::JSONB
    END;

    IF NULLIF(BTRIM(v_shipping_address->>'full_name'), '') IS NULL
       OR NULLIF(BTRIM(v_shipping_address->>'phone_number'), '') IS NULL
       OR NULLIF(BTRIM(v_shipping_address->>'address_line1'), '') IS NULL
       OR NULLIF(BTRIM(v_shipping_address->>'city'), '') IS NULL
       OR NULLIF(BTRIM(v_shipping_address->>'state'), '') IS NULL
       OR NULLIF(BTRIM(v_shipping_address->>'postal_code'), '') IS NULL THEN

        SELECT jsonb_build_object(
            'full_name', a.full_name,
            'phone_number', a.phone_number,
            'address_line1', a.address_line1,
            'address_line2', a.address_line2,
            'city', a.city,
            'state', a.state,
            'postal_code', a.postal_code,
            'country', a.country
        )
        INTO v_default_address
        FROM public.addresses a
        WHERE a.user_id = v_user_id
        ORDER BY a.is_default DESC NULLS LAST, a.created_at DESC
        LIMIT 1;

        IF v_default_address IS NULL THEN
            RAISE EXCEPTION 'ADDRESS_REQUIRED: Add a saved delivery address before placing an order.';
        END IF;

        v_shipping_address := v_default_address || v_shipping_address;
    END IF;

    v_country := COALESCE(NULLIF(BTRIM(v_shipping_address->>'country'), ''), 'Ethiopia');
    IF LOWER(v_country) NOT IN ('ethiopia', 'et') THEN
        RAISE EXCEPTION 'INTERNATIONAL_SHIPPING_UNAVAILABLE: Checkout currently supports delivery addresses in Ethiopia only.';
    END IF;

    v_zone := LOWER(COALESCE(NULLIF(BTRIM(v_shipping_address->>'delivery_zone'), ''), ''));
    IF v_zone IN ('addis', 'addis ababa', 'addis_ababa') THEN
        v_zone := 'addis';
    ELSIF v_zone IN ('regional', 'outside addis') THEN
        v_zone := 'regional';
    ELSIF v_zone = '' THEN
        IF LOWER(CONCAT_WS(' ', v_shipping_address->>'city', v_shipping_address->>'state')) LIKE '%addis%' THEN
            v_zone := 'addis';
        ELSE
            v_zone := 'regional';
        END IF;
    ELSE
        RAISE EXCEPTION 'INVALID_DELIVERY_ZONE: Select Addis Ababa or regional delivery.';
    END IF;

    -- Lock products in a deterministic order to prevent concurrent overselling.
    FOR v_line IN
        SELECT
            CASE
                WHEN COALESCE(e.item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                    THEN (e.item->>'product_id')::UUID
                WHEN COALESCE(e.item->>'id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                    THEN (e.item->>'id')::UUID
                ELSE (e.item->>'product')::UUID
            END AS product_id,
            SUM(COALESCE(NULLIF(e.item->>'qty', '')::INTEGER, NULLIF(e.item->>'quantity', '')::INTEGER))::INTEGER AS quantity
        FROM jsonb_array_elements(NEW.order_items) AS e(item)
        GROUP BY 1
        ORDER BY 1
    LOOP
        SELECT
            p.id,
            p.seller_id,
            p.name,
            p.slug,
            p.price,
            p.currency,
            p.images,
            p.thumbnail_url,
            p.status,
            p.count_in_stock
        INTO v_product
        FROM public.products p
        WHERE p.id = v_line.product_id
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'PRODUCT_UNAVAILABLE: One of the selected products no longer exists.';
        END IF;

        IF v_product.status IS DISTINCT FROM 'approved'
           OR v_product.seller_id IS NULL
           OR NOT EXISTS (
                SELECT 1
                FROM public.seller_profiles sp
                WHERE sp.id = v_product.seller_id
                  AND sp.approval_status = 'approved'
           ) THEN
            RAISE EXCEPTION 'PRODUCT_UNAVAILABLE: % is not currently available for purchase.', v_product.name;
        END IF;

        IF v_product.seller_id = v_user_id THEN
            RAISE EXCEPTION 'SELF_PURCHASE_NOT_ALLOWED: You cannot place an order for your own product.';
        END IF;

        IF v_product.price IS NULL OR v_product.price <= 0 THEN
            RAISE EXCEPTION 'INVALID_PRODUCT_PRICE: % has an invalid price.', v_product.name;
        END IF;

        IF COALESCE(v_product.count_in_stock, 0) < v_line.quantity THEN
            RAISE EXCEPTION 'OUT_OF_STOCK: Not enough stock is available for %.', v_product.name;
        END IF;

        v_product_currency := UPPER(COALESCE(NULLIF(v_product.currency, ''), 'ETB'));
        IF v_currency IS NULL THEN
            v_currency := v_product_currency;
        ELSIF v_currency <> v_product_currency THEN
            RAISE EXCEPTION 'MIXED_CURRENCIES: All products in one order must use the same currency.';
        END IF;

        v_subtotal := v_subtotal + (v_product.price * v_line.quantity);

        v_order_items := v_order_items || jsonb_build_array(
            jsonb_build_object(
                'id', v_product.id::TEXT,
                'product_id', v_product.id::TEXT,
                'product', '/product/' || COALESCE(v_product.slug, v_product.id::TEXT),
                'name', v_product.name,
                'qty', v_line.quantity,
                'quantity', v_line.quantity,
                'image', COALESCE(v_product.images[1], v_product.thumbnail_url, ''),
                'price', v_product.price,
                'currency', v_product_currency
            )
        );

        UPDATE public.products
        SET count_in_stock = COALESCE(count_in_stock, 0) - v_line.quantity
        WHERE id = v_product.id;
    END LOOP;

    v_delivery_fee := CASE
        WHEN v_subtotal >= 5000 THEN 0
        WHEN v_zone = 'addis' THEN 150
        ELSE 250
    END;

    v_shipping_address := v_shipping_address || jsonb_build_object(
        'country', 'Ethiopia',
        'delivery_zone', v_zone,
        'delivery_fee', v_delivery_fee
    );

    NEW.user_id := v_user_id;
    NEW.order_items := v_order_items;
    NEW.payment_method := 'direct';
    NEW.tax_price := 0;
    NEW.total_price := v_subtotal + v_delivery_fee;
    NEW.currency := v_currency;
    NEW.shipping_address := v_shipping_address;
    NEW.is_paid := FALSE;
    NEW.paid_at := NULL;
    NEW.payment_result := NULL;
    NEW.status := 'pending';
    NEW.is_delivered := FALSE;
    NEW.delivered_at := NULL;
    NEW.tracking_number := NULL;
    NEW.inventory_reserved := TRUE;
    NEW.idempotency_key := COALESCE(NEW.idempotency_key, gen_random_uuid());

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.protect_order_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_inventory_maintenance BOOLEAN :=
        COALESCE(current_setting('app.inventory_maintenance', TRUE), '') = 'true';
    v_fulfillment_sync BOOLEAN :=
        COALESCE(current_setting('app.fulfillment_sync', TRUE), '') = 'true';
BEGIN
    IF NOT public.is_privileged_caller() THEN
        IF NEW.user_id IS DISTINCT FROM OLD.user_id
           OR NEW.is_paid IS DISTINCT FROM OLD.is_paid
           OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
           OR NEW.payment_result IS DISTINCT FROM OLD.payment_result
           OR NEW.total_price IS DISTINCT FROM OLD.total_price
           OR NEW.tax_price IS DISTINCT FROM OLD.tax_price
           OR NEW.currency IS DISTINCT FROM OLD.currency
           OR NEW.order_items IS DISTINCT FROM OLD.order_items
           OR NEW.payment_method IS DISTINCT FROM OLD.payment_method
           OR NEW.shipping_address IS DISTINCT FROM OLD.shipping_address
           OR NEW.idempotency_key IS DISTINCT FROM OLD.idempotency_key THEN
            RAISE EXCEPTION 'Unauthorized: Order identity, pricing, payment method, shipping snapshot, and payment state are server-managed.';
        END IF;

        IF NEW.inventory_reserved IS DISTINCT FROM OLD.inventory_reserved AND NOT v_inventory_maintenance THEN
            RAISE EXCEPTION 'Order inventory allocation is server-managed.';
        END IF;

        IF (NEW.is_delivered IS DISTINCT FROM OLD.is_delivered
            OR NEW.delivered_at IS DISTINCT FROM OLD.delivered_at
            OR NEW.tracking_number IS DISTINCT FROM OLD.tracking_number)
           AND NOT v_fulfillment_sync THEN
            RAISE EXCEPTION 'Delivery state can only be changed by fulfillment processing.';
        END IF;

        IF NEW.status IS DISTINCT FROM OLD.status THEN
            IF OLD.status = 'pending'
               AND NEW.status = 'cancelled'
               AND auth.uid() = OLD.user_id THEN
                NULL;
            ELSIF v_fulfillment_sync
               AND NEW.status IN ('processing', 'shipped', 'delivered', 'cancelled') THEN
                NULL;
            ELSE
                RAISE EXCEPTION 'Unauthorized: Buyers may only cancel their own pending orders; fulfillment status is server-managed.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.protect_order_fulfillment_update()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_payment_method TEXT;
    v_order_is_paid BOOLEAN;
    v_inventory_maintenance BOOLEAN :=
        COALESCE(current_setting('app.inventory_maintenance', TRUE), '') = 'true';
BEGIN
    IF NEW.id IS DISTINCT FROM OLD.id THEN
        RAISE EXCEPTION 'Fulfillment ID is immutable.';
    END IF;
    IF NEW.order_id IS DISTINCT FROM OLD.order_id THEN
        RAISE EXCEPTION 'Order ID reference on fulfillment is immutable.';
    END IF;
    IF NEW.seller_id IS DISTINCT FROM OLD.seller_id THEN
        RAISE EXCEPTION 'Seller ID on fulfillment is immutable.';
    END IF;
    IF NEW.items IS DISTINCT FROM OLD.items THEN
        RAISE EXCEPTION 'Fulfillment items are immutable.';
    END IF;
    IF NEW.subtotal IS DISTINCT FROM OLD.subtotal THEN
        RAISE EXCEPTION 'Fulfillment subtotal is immutable.';
    END IF;
    IF NEW.inventory_reserved IS DISTINCT FROM OLD.inventory_reserved AND NOT v_inventory_maintenance THEN
        RAISE EXCEPTION 'Fulfillment inventory allocation is server-managed.';
    END IF;

    IF NEW.status IS DISTINCT FROM OLD.status THEN
        IF OLD.status = 'pending' THEN
            IF NEW.status = 'cancelled' AND v_inventory_maintenance THEN
                NEW.cancelled_at := COALESCE(NEW.cancelled_at, NOW());
            ELSIF NEW.status <> 'processing' AND NOT public.is_privileged_caller() THEN
                RAISE EXCEPTION 'Pending fulfillment may only move to processing or be cancelled with its parent order.';
            END IF;

            IF NEW.status = 'processing' AND NOT public.is_privileged_caller() THEN
                SELECT payment_method, is_paid
                INTO v_payment_method, v_order_is_paid
                FROM public.orders
                WHERE id = OLD.order_id;

                IF NOT COALESCE(v_order_is_paid, FALSE)
                   AND COALESCE(v_payment_method, '') <> 'direct' THEN
                    RAISE EXCEPTION 'Card orders require verified payment before fulfillment.';
                END IF;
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
            IF NEW.status <> 'delivered' THEN
                RAISE EXCEPTION 'Invalid status transition from shipped to % (allowed: delivered).', NEW.status;
            END IF;
            NEW.delivered_at := COALESCE(NEW.delivered_at, NOW());
        ELSIF OLD.status IN ('delivered', 'cancelled') THEN
            RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', OLD.status, NEW.status;
        END IF;
    END IF;

    NEW.updated_at := NOW();
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.sync_order_to_fulfillments()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_rec RECORD;
BEGIN
    IF NEW.order_items IS NULL OR jsonb_typeof(NEW.order_items) <> 'array' THEN
        RETURN NEW;
    END IF;

    FOR v_rec IN
        SELECT
            p.seller_id,
            jsonb_agg(
                jsonb_build_object(
                    'product_id', p.id::TEXT,
                    'id', p.id::TEXT,
                    'product', item->>'product',
                    'name', COALESCE(item->>'name', p.name, 'Product'),
                    'qty', COALESCE((item->>'qty')::INTEGER, (item->>'quantity')::INTEGER, 1),
                    'quantity', COALESCE((item->>'qty')::INTEGER, (item->>'quantity')::INTEGER, 1),
                    'price', COALESCE((item->>'price')::NUMERIC, p.price, 0.0),
                    'image', COALESCE(item->>'image', p.thumbnail_url, '')
                )
            ) AS items,
            SUM(
                COALESCE((item->>'price')::NUMERIC, p.price, 0.0) *
                COALESCE((item->>'qty')::INTEGER, (item->>'quantity')::INTEGER, 1)
            ) AS subtotal
        FROM jsonb_array_elements(NEW.order_items) item
        JOIN public.products p ON p.id = CASE
            WHEN COALESCE(item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'product_id')::UUID
            WHEN COALESCE(item->>'id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'id')::UUID
            WHEN COALESCE(item->>'product', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'product')::UUID
            ELSE NULL::UUID
        END
        WHERE p.seller_id IS NOT NULL
        GROUP BY p.seller_id
    LOOP
        INSERT INTO public.order_fulfillments (
            order_id,
            seller_id,
            status,
            items,
            subtotal,
            inventory_reserved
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
            v_rec.subtotal,
            NEW.inventory_reserved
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
$$;

CREATE OR REPLACE FUNCTION public.sync_order_fulfillment_progress()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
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
    v_previous_sync_setting TEXT;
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

    IF v_cancelled_count = v_total_fulfillments THEN
        v_new_order_status := 'cancelled';
        v_is_delivered := FALSE;
    ELSIF v_delivered_count > 0 AND (v_delivered_count + v_cancelled_count) = v_total_fulfillments THEN
        v_new_order_status := 'delivered';
        v_is_delivered := TRUE;
    ELSIF (v_shipped_count + v_delivered_count) > 0 THEN
        v_new_order_status := 'shipped';
        v_is_delivered := FALSE;
    ELSIF v_processing_count > 0 THEN
        v_new_order_status := 'processing';
        v_is_delivered := FALSE;
    ELSE
        v_new_order_status := 'pending';
        v_is_delivered := FALSE;
    END IF;

    IF v_parent_order.status = v_new_order_status
       AND v_parent_order.is_delivered = v_is_delivered THEN
        RETURN COALESCE(NEW, OLD);
    END IF;

    v_previous_sync_setting := current_setting('app.fulfillment_sync', TRUE);
    PERFORM set_config('app.fulfillment_sync', 'true', TRUE);

    UPDATE public.orders
    SET status = v_new_order_status,
        is_delivered = v_is_delivered,
        delivered_at = CASE WHEN v_is_delivered AND delivered_at IS NULL THEN NOW() ELSE delivered_at END,
        updated_at = NOW()
    WHERE id = v_target_order_id;

    PERFORM set_config('app.fulfillment_sync', COALESCE(v_previous_sync_setting, ''), TRUE);

    RETURN COALESCE(NEW, OLD);
END;
$$;

CREATE OR REPLACE FUNCTION public.release_inventory_on_fulfillment_cancel()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_item JSONB;
    v_product_id UUID;
    v_quantity INTEGER;
    v_previous_setting TEXT;
BEGIN
    IF NEW.status = 'cancelled'
       AND OLD.status IN ('pending', 'processing')
       AND OLD.inventory_reserved IS TRUE THEN

        v_previous_setting := current_setting('app.inventory_maintenance', TRUE);
        PERFORM set_config('app.inventory_maintenance', 'true', TRUE);

        FOR v_item IN
            SELECT value
            FROM jsonb_array_elements(COALESCE(OLD.items, '[]'::JSONB)) AS item(value)
        LOOP
            IF COALESCE(v_item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
                v_product_id := (v_item->>'product_id')::UUID;
                v_quantity := COALESCE(
                    NULLIF(v_item->>'qty', '')::INTEGER,
                    NULLIF(v_item->>'quantity', '')::INTEGER,
                    0
                );

                IF v_quantity > 0 THEN
                    UPDATE public.products
                    SET count_in_stock = COALESCE(count_in_stock, 0) + v_quantity
                    WHERE id = v_product_id;
                END IF;
            END IF;
        END LOOP;

        UPDATE public.order_fulfillments
        SET inventory_reserved = FALSE
        WHERE id = OLD.id AND inventory_reserved IS TRUE;

        IF NOT EXISTS (
            SELECT 1
            FROM public.order_fulfillments
            WHERE order_id = OLD.order_id
              AND inventory_reserved IS TRUE
              AND id <> OLD.id
        ) THEN
            UPDATE public.orders
            SET inventory_reserved = FALSE
            WHERE id = OLD.order_id
              AND inventory_reserved IS TRUE;
        END IF;

        PERFORM set_config('app.inventory_maintenance', COALESCE(v_previous_setting, ''), TRUE);
    END IF;

    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION public.cancel_pending_order_fulfillments()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_previous_setting TEXT;
BEGIN
    IF OLD.status = 'pending'
       AND NEW.status = 'cancelled'
       AND OLD.inventory_reserved IS TRUE THEN

        v_previous_setting := current_setting('app.inventory_maintenance', TRUE);
        PERFORM set_config('app.inventory_maintenance', 'true', TRUE);

        UPDATE public.order_fulfillments
        SET status = 'cancelled',
            cancelled_at = COALESCE(cancelled_at, NOW()),
            updated_at = NOW()
        WHERE order_id = NEW.id
          AND status = 'pending'
          AND inventory_reserved IS TRUE;

        UPDATE public.orders
        SET inventory_reserved = FALSE
        WHERE id = NEW.id
          AND inventory_reserved IS TRUE;

        PERFORM set_config('app.inventory_maintenance', COALESCE(v_previous_setting, ''), TRUE);
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trigger_release_inventory_on_fulfillment_cancel ON public.order_fulfillments;
CREATE TRIGGER trigger_release_inventory_on_fulfillment_cancel
AFTER UPDATE OF status ON public.order_fulfillments
FOR EACH ROW
EXECUTE FUNCTION public.release_inventory_on_fulfillment_cancel();

DROP TRIGGER IF EXISTS trigger_cancel_pending_order_fulfillments ON public.orders;
CREATE TRIGGER trigger_cancel_pending_order_fulfillments
AFTER UPDATE OF status ON public.orders
FOR EACH ROW
EXECUTE FUNCTION public.cancel_pending_order_fulfillments();

CREATE OR REPLACE FUNCTION public.create_order_with_inventory(
    p_lines JSONB,
    p_shipping_address JSONB,
    p_delivery_zone TEXT,
    p_payment_method TEXT,
    p_idempotency_key UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_key UUID := COALESCE(p_idempotency_key, gen_random_uuid());
    v_shipping_address JSONB := COALESCE(p_shipping_address, '{}'::JSONB);
    v_existing RECORD;
    v_order RECORD;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'AUTH_REQUIRED: Sign in before placing an order.';
    END IF;

    IF COALESCE(p_payment_method, 'direct') <> 'direct' THEN
        RAISE EXCEPTION 'PAYMENT_METHOD_DISABLED: Online product payments are not enabled yet. Choose direct seller settlement.';
    END IF;

    IF jsonb_typeof(p_lines) IS DISTINCT FROM 'array' THEN
        RAISE EXCEPTION 'INVALID_ORDER_ITEMS: Order lines must be a JSON array.';
    END IF;

    PERFORM pg_advisory_xact_lock(hashtextextended(v_user_id::TEXT || ':' || v_key::TEXT, 0));

    SELECT id, total_price, currency, shipping_address, order_items
    INTO v_existing
    FROM public.orders
    WHERE user_id = v_user_id
      AND idempotency_key = v_key;

    IF FOUND THEN
        RETURN jsonb_build_object(
            'order_id', v_existing.id,
            'total_price', v_existing.total_price,
            'currency', v_existing.currency,
            'shipping_address', v_existing.shipping_address,
            'order_items', v_existing.order_items,
            'idempotent_replay', TRUE
        );
    END IF;

    IF p_delivery_zone IS NOT NULL AND BTRIM(p_delivery_zone) <> '' THEN
        v_shipping_address := v_shipping_address || jsonb_build_object('delivery_zone', p_delivery_zone);
    END IF;

    INSERT INTO public.orders (
        user_id,
        order_items,
        payment_method,
        shipping_address,
        idempotency_key,
        total_price,
        tax_price,
        currency,
        status,
        is_paid
    )
    VALUES (
        v_user_id,
        p_lines,
        'direct',
        v_shipping_address,
        v_key,
        0,
        0,
        'ETB',
        'pending',
        FALSE
    )
    RETURNING id, total_price, currency, shipping_address, order_items
    INTO v_order;

    RETURN jsonb_build_object(
        'order_id', v_order.id,
        'total_price', v_order.total_price,
        'currency', v_order.currency,
        'shipping_address', v_order.shipping_address,
        'order_items', v_order.order_items,
        'idempotent_replay', FALSE
    );
END;
$$;

REVOKE ALL ON FUNCTION public.create_order_with_inventory(JSONB, JSONB, TEXT, TEXT, UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_order_with_inventory(JSONB, JSONB, TEXT, TEXT, UUID) TO authenticated, service_role;