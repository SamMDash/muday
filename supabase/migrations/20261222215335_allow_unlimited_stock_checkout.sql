-- Treat NULL product stock consistently as unlimited during checkout.
-- Finite stock remains row-locked, validated, and decremented transactionally.
CREATE OR REPLACE FUNCTION public.protect_order_insert()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
    v_user_id UUID;
    v_profile_role TEXT;
    v_line RECORD;
    v_product RECORD;
    v_product_currency TEXT;
    v_effective_price NUMERIC;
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
            p.discount,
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

        IF COALESCE(v_product.discount, 0) < 0 OR COALESCE(v_product.discount, 0) >= 100 THEN
            RAISE EXCEPTION 'INVALID_PRODUCT_DISCOUNT: % has an invalid discount percentage.', v_product.name;
        END IF;
        v_effective_price := v_product.price * (1 - COALESCE(v_product.discount, 0) / 100.0);
        IF v_effective_price <= 0 THEN
            RAISE EXCEPTION 'INVALID_PRODUCT_PRICE: % has no payable price after discount.', v_product.name;
        END IF;

        IF v_product.count_in_stock IS NOT NULL
           AND v_product.count_in_stock < v_line.quantity THEN
            RAISE EXCEPTION 'OUT_OF_STOCK: Not enough stock is available for %.', v_product.name;
        END IF;

        v_product_currency := UPPER(COALESCE(NULLIF(v_product.currency, ''), 'ETB'));
        IF v_currency IS NULL THEN
            v_currency := v_product_currency;
        ELSIF v_currency <> v_product_currency THEN
            RAISE EXCEPTION 'MIXED_CURRENCIES: All products in one order must use the same currency.';
        END IF;

        v_subtotal := v_subtotal + (v_effective_price * v_line.quantity);

        v_order_items := v_order_items || jsonb_build_array(
            jsonb_build_object(
                'id', v_product.id::TEXT,
                'product_id', v_product.id::TEXT,
                'product', '/product/' || COALESCE(v_product.slug, v_product.id::TEXT),
                'name', v_product.name,
                'qty', v_line.quantity,
                'quantity', v_line.quantity,
                'image', COALESCE(v_product.images[1], v_product.thumbnail_url, ''),
                'price', v_effective_price,
                'original_price', v_product.price,
                'discount', COALESCE(v_product.discount, 0),
                'currency', v_product_currency
            )
        );

        -- NULL stock is the platform's unlimited-stock sentinel.
        -- Reserve finite inventory only; do not turn unlimited into a negative count.
        IF v_product.count_in_stock IS NOT NULL THEN
            UPDATE public.products
            SET count_in_stock = count_in_stock - v_line.quantity
            WHERE id = v_product.id;
        END IF;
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
$function$;

COMMENT ON FUNCTION public.protect_order_insert() IS
'Validates and reserves finite stock at direct checkout; NULL count_in_stock denotes unlimited inventory and is never decremented.';
