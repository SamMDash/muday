
ALTER TABLE public.order_inventory_reservations
  ADD COLUMN IF NOT EXISTS restocked_quantity INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.order_inventory_reservations
  ADD CONSTRAINT order_inventory_reservations_restocked_quantity_check
  CHECK (restocked_quantity >= 0 AND restocked_quantity <= quantity);

CREATE OR REPLACE FUNCTION public.restock_received_order_return(p_return_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_return RECORD;
  v_item JSONB;
  v_product_id UUID;
  v_quantity INTEGER;
  v_updated INTEGER;
  v_ledger_updated INTEGER;
  v_ledger_exists BOOLEAN;
BEGIN
  IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to process a return.'; END IF;
  SELECT * INTO v_return FROM public.order_returns WHERE id = p_return_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'RETURN_NOT_FOUND: Return request not found.'; END IF;
  IF v_return.seller_id <> v_caller AND NOT public.is_admin(v_caller) THEN
    RAISE EXCEPTION 'FORBIDDEN: Only the seller or an administrator can receive returned goods.';
  END IF;
  IF v_return.status <> 'approved' THEN
    RAISE EXCEPTION 'RETURN_NOT_APPROVED: Approve the return before restocking.';
  END IF;

  FOR v_item IN SELECT value FROM jsonb_array_elements(v_return.items)
  LOOP
    v_product_id := (v_item->>'product_id')::UUID;
    v_quantity := (v_item->>'quantity')::INTEGER;

    UPDATE public.products
    SET count_in_stock = COALESCE(count_in_stock,0) + v_quantity
    WHERE id = v_product_id AND seller_id = v_return.seller_id;
    GET DIAGNOSTICS v_updated = ROW_COUNT;
    IF v_updated <> 1 THEN
      RAISE EXCEPTION 'RETURN_PRODUCT_UNAVAILABLE: Product % is missing or no longer belongs to this seller.', v_product_id;
    END IF;

    SELECT EXISTS (
      SELECT 1 FROM public.order_inventory_reservations
      WHERE fulfillment_id = v_return.fulfillment_id AND product_id = v_product_id
    ) INTO v_ledger_exists;

    IF v_ledger_exists THEN
      UPDATE public.order_inventory_reservations
      SET restocked_quantity = restocked_quantity + v_quantity,
          status = CASE WHEN restocked_quantity + v_quantity = quantity THEN 'restocked' ELSE 'consumed' END,
          updated_at = now()
      WHERE fulfillment_id = v_return.fulfillment_id
        AND product_id = v_product_id
        AND status IN ('consumed','restocked')
        AND restocked_quantity + v_quantity <= quantity;
      GET DIAGNOSTICS v_ledger_updated = ROW_COUNT;
      IF v_ledger_updated <> 1 THEN
        RAISE EXCEPTION 'RETURN_INVENTORY_LEDGER_MISMATCH: Returned quantity exceeds the delivered inventory ledger.';
      END IF;
    END IF;
  END LOOP;

  UPDATE public.order_returns
  SET status = 'restocked', restocked_at = now(), updated_at = now()
  WHERE id = p_return_id;

  INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, metadata)
  VALUES (v_return.order_id, v_return.fulfillment_id, v_return.seller_id, v_caller, 'return_restocked',
    jsonb_build_object('return_id', p_return_id, 'items', v_return.items));

  RETURN jsonb_build_object('success', true, 'return_id', p_return_id, 'status', 'restocked');
END;
$$;
REVOKE ALL ON FUNCTION public.restock_received_order_return(UUID) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.restock_received_order_return(UUID) TO authenticated;
