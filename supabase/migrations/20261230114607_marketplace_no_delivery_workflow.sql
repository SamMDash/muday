-- Muday marketplace model: buyers and sellers arrange exchange independently.
-- Keep order_fulfillments as the seller/order ledger used by inventory, settlement and returns.
-- Remove shipping requirements and allow sellers to confirm completion directly.

DO $$
DECLARE
  v_def TEXT;
  v_old TEXT;
BEGIN
  v_def := pg_get_functiondef('public.protect_order_insert()'::regprocedure);
  v_old := $old$    -- Resolve a supplied address or fall back to the user's default/most recent saved address.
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
$old$;
  IF position(v_old in v_def) = 0 THEN
    RAISE EXCEPTION 'Could not safely patch protect_order_insert: address block changed.';
  END IF;
  v_def := replace(v_def, v_old, '    v_shipping_address := ''{}''::JSONB;' || chr(10) || '    v_zone := NULL;' || chr(10));
  v_old := $old$    v_delivery_fee := CASE
        WHEN v_subtotal >= 5000 THEN 0
        WHEN v_zone = 'addis' THEN 150
        ELSE 250
    END;

    v_shipping_address := v_shipping_address || jsonb_build_object(
        'country', 'Ethiopia',
        'delivery_zone', v_zone,
        'delivery_fee', v_delivery_fee
    );
$old$;
  IF position(v_old in v_def) = 0 THEN
    RAISE EXCEPTION 'Could not safely patch protect_order_insert: fee block changed.';
  END IF;
  v_def := replace(v_def, v_old, '    v_delivery_fee := 0;' || chr(10) || '    v_shipping_address := ''{}''::JSONB;' || chr(10));
  v_def := replace(v_def, 'NEW.total_price := v_subtotal + v_delivery_fee;', 'NEW.total_price := v_subtotal;');
  EXECUTE v_def;
END $$;

-- Processing may now be completed directly; shipped rows remain readable for history.
-- Preserve the hardened RPC checks added by the inventory-integrity migration,
-- changing only the active status set and removing the courier requirement.
DO $$
DECLARE v_def TEXT; v_old TEXT;
BEGIN
  v_def := pg_get_functiondef('public.update_seller_fulfillment_status(uuid,text,text,text,text)'::regprocedure);
  v_def := replace(v_def, 'v_new_status NOT IN (''processing'',''shipped'',''delivered'',''cancelled'')', 'v_new_status NOT IN (''processing'',''delivered'',''cancelled'')');
  v_old := $old$  IF v_new_status = 'shipped' AND (v_tracking IS NULL OR v_carrier IS NULL) THEN
    RAISE EXCEPTION 'SHIPPING_DETAILS_REQUIRED: Enter the carrier and tracking number before dispatch.';
  END IF;
$old$;
  IF position(v_old in v_def) = 0 THEN RAISE EXCEPTION 'Could not safely patch shipping validation in seller fulfillment RPC.'; END IF;
  v_def := replace(v_def, v_old, '');
  v_old := $old$  ELSIF v_fulfillment.status = 'processing' THEN
    IF v_new_status NOT IN ('shipped','cancelled') THEN
      RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', v_new_status;
    END IF;
$old$;
  IF position(v_old in v_def) = 0 THEN RAISE EXCEPTION 'Could not safely patch processing transition in seller fulfillment RPC.'; END IF;
  v_def := replace(v_def, v_old, $new$  ELSIF v_fulfillment.status = 'processing' THEN
    IF v_new_status NOT IN ('delivered','cancelled') THEN
      RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: delivered, cancelled).', v_new_status;
    END IF;
$new$);
  EXECUTE v_def;
END $$;

REVOKE ALL ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;


-- Keep direct database updates subject to the same transition rule as the RPC.
DO $$
DECLARE v_def TEXT; v_old TEXT;
BEGIN
  v_def := pg_get_functiondef('public.protect_order_fulfillment_update()'::regprocedure);
  v_old := $old$        ELSIF OLD.status = 'processing' THEN
            IF NEW.status NOT IN ('shipped', 'cancelled') THEN
                RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', NEW.status;
            END IF;
            IF NEW.status = 'shipped' THEN
                NEW.shipped_at := COALESCE(NEW.shipped_at, NOW());
            ELSIF NEW.status = 'cancelled' THEN
                NEW.cancelled_at := COALESCE(NEW.cancelled_at, NOW());
            END IF;
$old$;
  IF position(v_old in v_def) = 0 THEN RAISE EXCEPTION 'Could not safely patch fulfillment transition trigger.'; END IF;
  v_def := replace(v_def, v_old, $new$        ELSIF OLD.status = 'processing' THEN
            IF NEW.status NOT IN ('delivered', 'cancelled') THEN
                RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: delivered, cancelled).', NEW.status;
            END IF;
            IF NEW.status = 'delivered' THEN
                NEW.delivered_at := COALESCE(NEW.delivered_at, NOW());
            ELSIF NEW.status = 'cancelled' THEN
                NEW.cancelled_at := COALESCE(NEW.cancelled_at, NOW());
            END IF;
$new$);
  EXECUTE v_def;
END $$;

-- Partial completion of a multi-seller order is still in progress, not shipped.
DO $patch$
DECLARE v_def TEXT; v_old TEXT;
BEGIN
  v_def := pg_get_functiondef('public.sync_order_fulfillment_progress()'::regprocedure);
  v_old := $old$    ELSIF (v_shipped_count + v_delivered_count) > 0 THEN
        v_new_order_status := 'shipped';
        v_is_delivered := FALSE;
$old$;
  IF position(v_old in v_def) = 0 THEN
    RAISE EXCEPTION 'Could not safely patch parent order progress aggregation.';
  END IF;
  v_def := replace(v_def, v_old, $new$    ELSIF (v_shipped_count + v_delivered_count) > 0 THEN
        v_new_order_status := 'processing';
        v_is_delivered := FALSE;
$new$);
  EXECUTE v_def;
END $patch$;

COMMENT ON TABLE public.order_fulfillments IS
  'Seller order ledger for processing, completion, cancellation, direct settlement and returns. Muday does not provide physical delivery or courier services.';
