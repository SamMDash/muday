-- Preserve unlimited-stock semantics when legacy cancellations release inventory.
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
      -- Legacy compatibility fallback: restore only finite stock. NULL means unlimited.
      FOR v_item IN
        SELECT value FROM jsonb_array_elements(COALESCE(OLD.items, '[]'::JSONB)) AS line(value)
      LOOP
        IF COALESCE(v_item->>'product_id','') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
          v_product_id := (v_item->>'product_id')::UUID;
          v_quantity := COALESCE(NULLIF(v_item->>'qty','')::INTEGER,
                                 NULLIF(v_item->>'quantity','')::INTEGER, 0);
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

COMMENT ON FUNCTION public.release_inventory_on_fulfillment_cancel() IS
'Releases finite stock reservations exactly once on fulfillment cancellation while preserving NULL as unlimited stock, including the legacy no-ledger fallback.';
