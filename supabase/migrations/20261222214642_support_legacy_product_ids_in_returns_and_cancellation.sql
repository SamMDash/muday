-- Preserve legacy product-ID snapshot compatibility across return and cancellation paths.

CREATE OR REPLACE FUNCTION public.request_order_return(
  p_fulfillment_id UUID,
  p_items JSONB,
  p_reason TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_f RECORD;
  v_item JSONB;
  v_product_id UUID;
  v_quantity INTEGER;
  v_sold_quantity INTEGER;
  v_already_requested INTEGER;
  v_return RECORD;
  v_reason TEXT := LEFT(TRIM(COALESCE(p_reason,'')), 2000);
BEGIN
  IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to request a return.'; END IF;
  IF char_length(v_reason) = 0 THEN RAISE EXCEPTION 'RETURN_REASON_REQUIRED: Explain why you are returning this item.'; END IF;
  IF jsonb_typeof(p_items) IS DISTINCT FROM 'array'
     OR jsonb_array_length(p_items) < 1 OR jsonb_array_length(p_items) > 50 THEN
    RAISE EXCEPTION 'INVALID_RETURN_ITEMS: Select one or more valid items.';
  END IF;

  SELECT f.*, o.user_id AS buyer_owner
  INTO v_f
  FROM public.order_fulfillments f
  JOIN public.orders o ON o.id = f.order_id
  WHERE f.id = p_fulfillment_id
  FOR UPDATE OF f;

  IF NOT FOUND OR v_f.buyer_owner <> v_caller THEN
    RAISE EXCEPTION 'FORBIDDEN: You can only return packages from your own orders.';
  END IF;
  IF v_f.status <> 'delivered' THEN
    RAISE EXCEPTION 'RETURN_NOT_ELIGIBLE: Returns can be requested only after delivery.';
  END IF;

  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(p_items) AS x(item)
    WHERE jsonb_typeof(x.item) IS DISTINCT FROM 'object'
       OR COALESCE(x.item->>'product_id','') !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
       OR COALESCE(x.item->>'quantity','') !~ '^[1-9][0-9]*$'
  ) THEN
    RAISE EXCEPTION 'INVALID_RETURN_ITEMS: Each item needs a product ID and positive quantity.';
  END IF;

  IF (SELECT COUNT(*) FROM jsonb_array_elements(p_items))
     <> (SELECT COUNT(DISTINCT x.item->>'product_id') FROM jsonb_array_elements(p_items) AS x(item)) THEN
    RAISE EXCEPTION 'INVALID_RETURN_ITEMS: Do not submit the same product more than once.';
  END IF;

  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := (v_item->>'product_id')::UUID;
    v_quantity := (v_item->>'quantity')::INTEGER;

    -- Legacy fulfillment snapshots may store the UUID in product rather than product_id/id.
    SELECT COALESCE(SUM(COALESCE(
      NULLIF(source.item->>'qty','')::INTEGER,
      NULLIF(source.item->>'quantity','')::INTEGER,
      0
    )),0)
    INTO v_sold_quantity
    FROM jsonb_array_elements(COALESCE(v_f.items,'[]'::JSONB)) AS source(item)
    WHERE COALESCE(source.item->>'product_id', source.item->>'id', source.item->>'product')
          = v_product_id::TEXT;

    IF v_sold_quantity <= 0 THEN
      RAISE EXCEPTION 'INVALID_RETURN_PRODUCT: Product % was not part of this package.', v_product_id;
    END IF;

    SELECT COALESCE(SUM((line.item->>'quantity')::INTEGER),0)
    INTO v_already_requested
    FROM public.order_returns r
    CROSS JOIN LATERAL jsonb_array_elements(r.items) AS line(item)
    WHERE r.fulfillment_id = p_fulfillment_id
      AND r.status <> 'rejected'
      AND line.item->>'product_id' = v_product_id::TEXT;

    IF v_already_requested + v_quantity > v_sold_quantity THEN
      RAISE EXCEPTION 'RETURN_QUANTITY_EXCEEDED: Return quantity exceeds the delivered quantity for product %.', v_product_id;
    END IF;
  END LOOP;

  INSERT INTO public.order_returns(fulfillment_id, order_id, buyer_id, seller_id, items, reason)
  VALUES (v_f.id, v_f.order_id, v_caller, v_f.seller_id, p_items, v_reason)
  RETURNING * INTO v_return;

  INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, metadata)
  VALUES (v_f.order_id, v_f.id, v_f.seller_id, v_caller, 'return_requested',
    jsonb_build_object('return_id', v_return.id, 'items', p_items, 'reason', v_reason));

  RETURN jsonb_build_object('success', true, 'return_id', v_return.id, 'status', v_return.status);
END;
$$;

CREATE OR REPLACE FUNCTION public.release_inventory_on_fulfillment_cancel()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_reservation RECORD;
  v_had_ledger BOOLEAN := FALSE;
  v_previous_setting TEXT;
  v_item JSONB;
  v_product_id UUID;
  v_product_identifier TEXT;
  v_quantity INTEGER;
BEGIN
  IF NEW.status = 'cancelled'
     AND OLD.status IN ('pending', 'processing')
     AND OLD.inventory_reserved IS TRUE THEN
    v_previous_setting := current_setting('app.inventory_maintenance', TRUE);
    PERFORM set_config('app.inventory_maintenance', 'true', TRUE);

    SELECT EXISTS (
      SELECT 1 FROM public.order_inventory_reservations
      WHERE fulfillment_id = OLD.id
    ) INTO v_had_ledger;

    IF v_had_ledger THEN
      FOR v_reservation IN
        SELECT id, product_id, quantity
        FROM public.order_inventory_reservations
        WHERE fulfillment_id = OLD.id AND status = 'reserved'
        FOR UPDATE
      LOOP
        UPDATE public.products
        SET count_in_stock = CASE WHEN count_in_stock IS NULL THEN NULL
                                  ELSE count_in_stock + v_reservation.quantity END
        WHERE id = v_reservation.product_id;

        UPDATE public.order_inventory_reservations
        SET status = 'released', released_at = NOW(), updated_at = NOW()
        WHERE id = v_reservation.id AND status = 'reserved';
      END LOOP;
    ELSE
      -- Legacy fallback recognizes all historical UUID snapshot fields.
      FOR v_item IN
        SELECT value FROM jsonb_array_elements(COALESCE(OLD.items, '[]'::JSONB)) AS line(value)
      LOOP
        v_product_identifier := COALESCE(
          NULLIF(v_item->>'product_id',''),
          NULLIF(v_item->>'id',''),
          NULLIF(v_item->>'product','')
        );
        IF COALESCE(v_product_identifier,'') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
          v_product_id := v_product_identifier::UUID;
          v_quantity := COALESCE(
            NULLIF(v_item->>'qty','')::INTEGER,
            NULLIF(v_item->>'quantity','')::INTEGER,
            0
          );
          IF v_quantity > 0 THEN
            UPDATE public.products
            SET count_in_stock = CASE WHEN count_in_stock IS NULL THEN NULL
                                      ELSE count_in_stock + v_quantity END
            WHERE id = v_product_id;
          END IF;
        END IF;
      END LOOP;
    END IF;

    UPDATE public.order_fulfillments
    SET inventory_reserved = FALSE
    WHERE id = OLD.id AND inventory_reserved IS TRUE;

    UPDATE public.orders o
    SET inventory_reserved = FALSE
    WHERE o.id = OLD.order_id
      AND NOT EXISTS (
        SELECT 1 FROM public.order_fulfillments f
        WHERE f.order_id = OLD.order_id AND f.inventory_reserved IS TRUE
      );

    PERFORM set_config('app.inventory_maintenance', COALESCE(v_previous_setting, ''), TRUE);
  END IF;
  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.request_order_return(UUID, JSONB, TEXT) IS
'Validates delivered-item return quantities against canonical product_id/id fields and legacy UUID product snapshots.';
COMMENT ON FUNCTION public.release_inventory_on_fulfillment_cancel() IS
'Releases finite inventory once, preserves NULL unlimited stock, and recognizes product_id/id/legacy UUID product identifiers in cancellation fallback.';
