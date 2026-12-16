
-- Stage 3: inventory reservation ledger, fulfillment audit trail,
-- direct-settlement confirmations, and a controlled return/restock lifecycle.

CREATE TABLE IF NOT EXISTS public.order_inventory_reservations (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
    fulfillment_id UUID NOT NULL REFERENCES public.order_fulfillments(id) ON DELETE CASCADE,
    product_id UUID NOT NULL,
    seller_id UUID NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    status TEXT NOT NULL DEFAULT 'reserved'
      CHECK (status IN ('reserved', 'released', 'consumed', 'restocked')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    released_at TIMESTAMPTZ,
    consumed_at TIMESTAMPTZ,
    UNIQUE (fulfillment_id, product_id)
);
CREATE INDEX IF NOT EXISTS idx_inventory_reservations_order_status
  ON public.order_inventory_reservations(order_id, status);
CREATE INDEX IF NOT EXISTS idx_inventory_reservations_product_status
  ON public.order_inventory_reservations(product_id, status);

ALTER TABLE public.order_inventory_reservations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.order_inventory_reservations FROM PUBLIC, anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.order_inventory_reservations TO service_role;

-- Backfill the reservation ledger without changing stock: stock was already
-- decremented by the original order-insert transaction.
INSERT INTO public.order_inventory_reservations
  (order_id, fulfillment_id, product_id, seller_id, quantity, status, created_at)
SELECT
  f.order_id,
  f.id,
  (item->>'product_id')::UUID,
  f.seller_id,
  SUM(COALESCE(NULLIF(item->>'qty','')::INTEGER, NULLIF(item->>'quantity','')::INTEGER, 0))::INTEGER,
  'reserved',
  COALESCE(f.created_at, now())
FROM public.order_fulfillments f
JOIN public.orders o ON o.id = f.order_id
CROSS JOIN LATERAL jsonb_array_elements(COALESCE(f.items, '[]'::JSONB)) AS line(item)
WHERE f.inventory_reserved IS TRUE
  AND o.inventory_reserved IS TRUE
  AND COALESCE(item->>'product_id','') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
GROUP BY f.order_id, f.id, (item->>'product_id')::UUID, f.seller_id
HAVING SUM(COALESCE(NULLIF(item->>'qty','')::INTEGER, NULLIF(item->>'quantity','')::INTEGER, 0)) > 0
ON CONFLICT (fulfillment_id, product_id) DO NOTHING;

CREATE OR REPLACE FUNCTION public.record_order_inventory_reservations()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  INSERT INTO public.order_inventory_reservations
    (order_id, fulfillment_id, product_id, seller_id, quantity, status)
  SELECT
    NEW.id,
    f.id,
    (item->>'product_id')::UUID,
    f.seller_id,
    SUM(COALESCE(NULLIF(item->>'qty','')::INTEGER, NULLIF(item->>'quantity','')::INTEGER, 0))::INTEGER,
    'reserved'
  FROM public.order_fulfillments f
  CROSS JOIN LATERAL jsonb_array_elements(COALESCE(f.items, '[]'::JSONB)) AS line(item)
  WHERE f.order_id = NEW.id
    AND f.inventory_reserved IS TRUE
    AND COALESCE(item->>'product_id','') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
  GROUP BY f.id, (item->>'product_id')::UUID, f.seller_id
  HAVING SUM(COALESCE(NULLIF(item->>'qty','')::INTEGER, NULLIF(item->>'quantity','')::INTEGER, 0)) > 0
  ON CONFLICT (fulfillment_id, product_id) DO NOTHING;
  RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS zz_record_order_inventory_reservations ON public.orders;
CREATE TRIGGER zz_record_order_inventory_reservations
AFTER INSERT ON public.orders
FOR EACH ROW EXECUTE FUNCTION public.record_order_inventory_reservations();

-- Release only reservations that are still active. This makes cancellation
-- idempotent and prevents double-restocking when multiple triggers fire.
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
        SET count_in_stock = COALESCE(count_in_stock, 0) + v_reservation.quantity
        WHERE id = v_reservation.product_id;

        UPDATE public.order_inventory_reservations
        SET status = 'released', released_at = now(), updated_at = now()
        WHERE id = v_reservation.id AND status = 'reserved';
      END LOOP;
    ELSE
      -- Compatibility fallback for legacy fulfillment rows not represented
      -- in the reservation ledger.
      FOR v_item IN
        SELECT value FROM jsonb_array_elements(COALESCE(OLD.items, '[]'::JSONB)) AS line(value)
      LOOP
        IF COALESCE(v_item->>'product_id','') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
          v_product_id := (v_item->>'product_id')::UUID;
          v_quantity := COALESCE(NULLIF(v_item->>'qty','')::INTEGER, NULLIF(v_item->>'quantity','')::INTEGER, 0);
          IF v_quantity > 0 THEN
            UPDATE public.products
            SET count_in_stock = COALESCE(count_in_stock, 0) + v_quantity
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
REVOKE ALL ON FUNCTION public.release_inventory_on_fulfillment_cancel() FROM PUBLIC, anon, authenticated, service_role;

-- Delivered packages consume their reservation; they are no longer "held".
CREATE OR REPLACE FUNCTION public.consume_inventory_on_fulfillment_delivery()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_previous_setting TEXT;
BEGIN
  IF NEW.status = 'delivered' AND OLD.status = 'shipped'
     AND OLD.inventory_reserved IS TRUE THEN
    v_previous_setting := current_setting('app.inventory_maintenance', TRUE);
    PERFORM set_config('app.inventory_maintenance', 'true', TRUE);

    UPDATE public.order_inventory_reservations
    SET status = 'consumed', consumed_at = now(), updated_at = now()
    WHERE fulfillment_id = NEW.id AND status = 'reserved';

    UPDATE public.order_fulfillments
    SET inventory_reserved = FALSE
    WHERE id = NEW.id AND inventory_reserved IS TRUE;

    UPDATE public.orders o
    SET inventory_reserved = FALSE
    WHERE o.id = NEW.order_id
      AND NOT EXISTS (
        SELECT 1 FROM public.order_fulfillments f
        WHERE f.order_id = NEW.order_id AND f.inventory_reserved IS TRUE
      );

    PERFORM set_config('app.inventory_maintenance', COALESCE(v_previous_setting, ''), TRUE);
  END IF;
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.consume_inventory_on_fulfillment_delivery() FROM PUBLIC, anon, authenticated, service_role;
DROP TRIGGER IF EXISTS zz_consume_inventory_on_fulfillment_delivery ON public.order_fulfillments;
CREATE TRIGGER zz_consume_inventory_on_fulfillment_delivery
AFTER UPDATE OF status ON public.order_fulfillments
FOR EACH ROW EXECUTE FUNCTION public.consume_inventory_on_fulfillment_delivery();

-- Immutable audit history for fulfillment transitions and shipping changes.
CREATE TABLE IF NOT EXISTS public.order_fulfillment_events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  fulfillment_id UUID NOT NULL REFERENCES public.order_fulfillments(id) ON DELETE CASCADE,
  seller_id UUID,
  actor_id UUID,
  event_type TEXT NOT NULL,
  from_status TEXT,
  to_status TEXT,
  metadata JSONB NOT NULL DEFAULT '{}'::JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_fulfillment_events_order_created
  ON public.order_fulfillment_events(order_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_fulfillment_events_fulfillment_created
  ON public.order_fulfillment_events(fulfillment_id, created_at DESC);
ALTER TABLE public.order_fulfillment_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.order_fulfillment_events FROM PUBLIC, anon;
GRANT SELECT ON TABLE public.order_fulfillment_events TO authenticated;
DROP POLICY IF EXISTS "Order participants can view fulfillment events" ON public.order_fulfillment_events;
CREATE POLICY "Order participants can view fulfillment events"
ON public.order_fulfillment_events FOR SELECT TO authenticated
USING (
  public.is_admin((SELECT auth.uid()))
  OR seller_id = (SELECT auth.uid())
  OR EXISTS (
    SELECT 1 FROM public.orders o
    WHERE o.id = order_fulfillment_events.order_id
      AND o.user_id = (SELECT auth.uid())
  )
);

CREATE OR REPLACE FUNCTION public.record_order_fulfillment_event()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event_type TEXT;
  v_metadata JSONB := '{}'::JSONB;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_event_type := 'fulfillment_created';
    v_metadata := jsonb_build_object('item_count', jsonb_array_length(COALESCE(NEW.items, '[]'::JSONB)));
    INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, to_status, metadata)
    VALUES (NEW.order_id, NEW.id, NEW.seller_id, auth.uid(), v_event_type, NEW.status, v_metadata);
    RETURN NEW;
  END IF;

  IF NEW.status IS DISTINCT FROM OLD.status THEN
    v_event_type := 'status_changed';
    v_metadata := jsonb_build_object(
      'tracking_number', CASE WHEN NEW.tracking_number IS DISTINCT FROM OLD.tracking_number THEN NEW.tracking_number ELSE NULL END,
      'shipping_carrier', CASE WHEN NEW.shipping_carrier IS DISTINCT FROM OLD.shipping_carrier THEN NEW.shipping_carrier ELSE NULL END,
      'notes', CASE WHEN NEW.fulfillment_notes IS DISTINCT FROM OLD.fulfillment_notes THEN NEW.fulfillment_notes ELSE NULL END
    );
  ELSIF NEW.tracking_number IS DISTINCT FROM OLD.tracking_number
     OR NEW.shipping_carrier IS DISTINCT FROM OLD.shipping_carrier
     OR NEW.fulfillment_notes IS DISTINCT FROM OLD.fulfillment_notes THEN
    v_event_type := 'fulfillment_details_updated';
    v_metadata := jsonb_build_object(
      'tracking_number', NEW.tracking_number,
      'shipping_carrier', NEW.shipping_carrier,
      'notes', NEW.fulfillment_notes
    );
  ELSE
    RETURN NEW;
  END IF;

  INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, from_status, to_status, metadata)
  VALUES (NEW.order_id, NEW.id, NEW.seller_id, auth.uid(), v_event_type, OLD.status, NEW.status, v_metadata);
  RETURN NEW;
END;
$$;
REVOKE ALL ON FUNCTION public.record_order_fulfillment_event() FROM PUBLIC, anon, authenticated, service_role;
DROP TRIGGER IF EXISTS zz_record_order_fulfillment_event ON public.order_fulfillments;
CREATE TRIGGER zz_record_order_fulfillment_event
AFTER INSERT OR UPDATE OF status, tracking_number, shipping_carrier, fulfillment_notes
ON public.order_fulfillments
FOR EACH ROW EXECUTE FUNCTION public.record_order_fulfillment_event();

-- Seller-confirmed direct settlement is a separate record; it never sets
-- orders.is_paid, which remains reserved for verified platform payment rails.
CREATE TABLE IF NOT EXISTS public.direct_settlement_confirmations (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  fulfillment_id UUID NOT NULL UNIQUE REFERENCES public.order_fulfillments(id) ON DELETE CASCADE,
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  buyer_id UUID,
  seller_id UUID,
  amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
  currency TEXT NOT NULL,
  method TEXT NOT NULL CHECK (method IN ('cash', 'bank_transfer', 'telebirr', 'mobile_money', 'other')),
  reference TEXT,
  notes TEXT,
  confirmed_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_direct_settlements_order
  ON public.direct_settlement_confirmations(order_id);
ALTER TABLE public.direct_settlement_confirmations ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.direct_settlement_confirmations FROM PUBLIC, anon;
GRANT SELECT ON TABLE public.direct_settlement_confirmations TO authenticated;
DROP POLICY IF EXISTS "Order participants can view direct settlements" ON public.direct_settlement_confirmations;
CREATE POLICY "Order participants can view direct settlements"
ON public.direct_settlement_confirmations FOR SELECT TO authenticated
USING (
  public.is_admin((SELECT auth.uid()))
  OR seller_id = (SELECT auth.uid())
  OR buyer_id = (SELECT auth.uid())
);

CREATE OR REPLACE FUNCTION public.confirm_direct_settlement(
  p_fulfillment_id UUID,
  p_method TEXT,
  p_reference TEXT DEFAULT NULL,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_f RECORD;
  v_order RECORD;
  v_existing RECORD;
  v_method TEXT := lower(trim(COALESCE(p_method,'')));
  v_reference TEXT := NULLIF(left(trim(COALESCE(p_reference,'')), 200), '');
  v_notes TEXT := NULLIF(left(trim(COALESCE(p_notes,'')), 1000), '');
  v_is_admin BOOLEAN;
BEGIN
  IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to confirm settlement.'; END IF;
  IF v_method NOT IN ('cash','bank_transfer','telebirr','mobile_money','other') THEN
    RAISE EXCEPTION 'INVALID_SETTLEMENT_METHOD: Choose a supported direct payment method.';
  END IF;

  SELECT * INTO v_f FROM public.order_fulfillments WHERE id = p_fulfillment_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'FULFILLMENT_NOT_FOUND: Package not found.'; END IF;

  v_is_admin := public.is_admin(v_caller);
  IF NOT v_is_admin AND v_f.seller_id <> v_caller THEN
    RAISE EXCEPTION 'FORBIDDEN: Only the package seller can confirm receipt of direct payment.';
  END IF;

  SELECT id, user_id, payment_method, currency
  INTO v_order
  FROM public.orders WHERE id = v_f.order_id FOR UPDATE;
  IF NOT FOUND OR v_order.payment_method <> 'direct' THEN
    RAISE EXCEPTION 'NOT_DIRECT_SETTLEMENT: This package does not use direct seller settlement.';
  END IF;
  IF v_f.status = 'cancelled' THEN
    RAISE EXCEPTION 'CANCELLED_FULFILLMENT: A cancelled package cannot be settled.';
  END IF;

  SELECT * INTO v_existing FROM public.direct_settlement_confirmations
  WHERE fulfillment_id = p_fulfillment_id;
  IF FOUND THEN
    RETURN jsonb_build_object('success', true, 'already_confirmed', true, 'settlement_id', v_existing.id,
      'amount', v_existing.amount, 'currency', v_existing.currency, 'method', v_existing.method,
      'confirmed_at', v_existing.confirmed_at);
  END IF;

  INSERT INTO public.direct_settlement_confirmations
    (fulfillment_id, order_id, buyer_id, seller_id, amount, currency, method, reference, notes)
  VALUES
    (v_f.id, v_f.order_id, v_order.user_id, v_f.seller_id, v_f.subtotal, upper(COALESCE(v_order.currency,'ETB')),
     v_method, v_reference, v_notes)
  RETURNING * INTO v_existing;

  INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, metadata)
  VALUES (v_f.order_id, v_f.id, v_f.seller_id, v_caller, 'direct_settlement_confirmed',
    jsonb_build_object('amount', v_existing.amount, 'currency', v_existing.currency, 'method', v_existing.method,
      'reference', v_existing.reference));

  RETURN jsonb_build_object('success', true, 'already_confirmed', false, 'settlement_id', v_existing.id,
    'amount', v_existing.amount, 'currency', v_existing.currency, 'method', v_existing.method,
    'confirmed_at', v_existing.confirmed_at);
END;
$$;
REVOKE ALL ON FUNCTION public.confirm_direct_settlement(UUID, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.confirm_direct_settlement(UUID, TEXT, TEXT, TEXT) TO authenticated;

-- Buyers can request a return only for delivered packages and only for
-- quantities that have not already been requested/approved in another case.
CREATE TABLE IF NOT EXISTS public.order_returns (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  fulfillment_id UUID NOT NULL REFERENCES public.order_fulfillments(id) ON DELETE CASCADE,
  order_id UUID NOT NULL REFERENCES public.orders(id) ON DELETE CASCADE,
  buyer_id UUID,
  seller_id UUID,
  items JSONB NOT NULL CHECK (jsonb_typeof(items) = 'array'),
  reason TEXT NOT NULL CHECK (char_length(reason) BETWEEN 1 AND 2000),
  status TEXT NOT NULL DEFAULT 'requested'
    CHECK (status IN ('requested', 'approved', 'rejected', 'restocked')),
  seller_response TEXT,
  requested_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  restocked_at TIMESTAMPTZ
);
CREATE INDEX IF NOT EXISTS idx_order_returns_seller_status
  ON public.order_returns(seller_id, status, requested_at DESC);
CREATE INDEX IF NOT EXISTS idx_order_returns_buyer
  ON public.order_returns(buyer_id, requested_at DESC);
ALTER TABLE public.order_returns ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON TABLE public.order_returns FROM PUBLIC, anon;
GRANT SELECT ON TABLE public.order_returns TO authenticated;
DROP POLICY IF EXISTS "Order participants can view returns" ON public.order_returns;
CREATE POLICY "Order participants can view returns"
ON public.order_returns FOR SELECT TO authenticated
USING (
  public.is_admin((SELECT auth.uid()))
  OR seller_id = (SELECT auth.uid())
  OR buyer_id = (SELECT auth.uid())
);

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
  v_reason TEXT := left(trim(COALESCE(p_reason,'')), 2000);
BEGIN
  IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to request a return.'; END IF;
  IF char_length(v_reason) = 0 THEN RAISE EXCEPTION 'RETURN_REASON_REQUIRED: Explain why you are returning this item.'; END IF;
  IF jsonb_typeof(p_items) IS DISTINCT FROM 'array' OR jsonb_array_length(p_items) < 1 OR jsonb_array_length(p_items) > 50 THEN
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

  IF (SELECT COUNT(*) FROM jsonb_array_elements(p_items)) <>
     (SELECT COUNT(DISTINCT x.item->>'product_id') FROM jsonb_array_elements(p_items) AS x(item)) THEN
    RAISE EXCEPTION 'INVALID_RETURN_ITEMS: Do not submit the same product more than once.';
  END IF;

  FOR v_item IN SELECT value FROM jsonb_array_elements(p_items)
  LOOP
    v_product_id := (v_item->>'product_id')::UUID;
    v_quantity := (v_item->>'quantity')::INTEGER;

    SELECT COALESCE(SUM(COALESCE(NULLIF(source.item->>'qty','')::INTEGER, NULLIF(source.item->>'quantity','')::INTEGER, 0)),0)
    INTO v_sold_quantity
    FROM jsonb_array_elements(COALESCE(v_f.items,'[]'::JSONB)) AS source(item)
    WHERE COALESCE(source.item->>'product_id', source.item->>'id') = v_product_id::TEXT;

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
REVOKE ALL ON FUNCTION public.request_order_return(UUID, JSONB, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_order_return(UUID, JSONB, TEXT) TO authenticated;

CREATE OR REPLACE FUNCTION public.review_order_return(
  p_return_id UUID,
  p_decision TEXT,
  p_response TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_caller UUID := auth.uid();
  v_return RECORD;
  v_decision TEXT := lower(trim(COALESCE(p_decision,'')));
  v_response TEXT := NULLIF(left(trim(COALESCE(p_response,'')), 1000), '');
BEGIN
  IF v_caller IS NULL THEN RAISE EXCEPTION 'AUTH_REQUIRED: Sign in to review a return.'; END IF;
  IF v_decision NOT IN ('approved','rejected') THEN RAISE EXCEPTION 'INVALID_RETURN_DECISION: Choose approve or reject.'; END IF;

  SELECT * INTO v_return FROM public.order_returns WHERE id = p_return_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'RETURN_NOT_FOUND: Return request not found.'; END IF;
  IF v_return.seller_id <> v_caller AND NOT public.is_admin(v_caller) THEN
    RAISE EXCEPTION 'FORBIDDEN: Only the seller or an administrator can review this return.';
  END IF;
  IF v_return.status <> 'requested' THEN
    RAISE EXCEPTION 'RETURN_ALREADY_REVIEWED: This return request has already been reviewed.';
  END IF;

  UPDATE public.order_returns
  SET status = v_decision, seller_response = v_response, updated_at = now()
  WHERE id = p_return_id;

  INSERT INTO public.order_fulfillment_events(order_id, fulfillment_id, seller_id, actor_id, event_type, metadata)
  VALUES (v_return.order_id, v_return.fulfillment_id, v_return.seller_id, v_caller, 'return_' || v_decision,
    jsonb_build_object('return_id', p_return_id, 'response', v_response));

  RETURN jsonb_build_object('success', true, 'return_id', p_return_id, 'status', v_decision);
END;
$$;
REVOKE ALL ON FUNCTION public.review_order_return(UUID, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_order_return(UUID, TEXT, TEXT) TO authenticated;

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

-- Database-level shipping validation applies to every client (web and mobile).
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
  v_caller_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_new_status TEXT := lower(trim(COALESCE(p_status,'')));
  v_payment_method TEXT;
  v_order_is_paid BOOLEAN;
  v_tracking TEXT := NULLIF(left(trim(COALESCE(p_tracking_number,'')), 200), '');
  v_carrier TEXT := NULLIF(left(trim(COALESCE(p_shipping_carrier,'')), 100), '');
  v_notes TEXT := NULLIF(left(trim(COALESCE(p_notes,'')), 1000), '');
BEGIN
  IF v_caller_id IS NULL AND auth.role() <> 'service_role' THEN RAISE EXCEPTION 'Not authenticated.'; END IF;
  IF v_new_status NOT IN ('processing','shipped','delivered','cancelled') THEN
    RAISE EXCEPTION 'Invalid fulfillment status.';
  END IF;

  SELECT * INTO v_fulfillment FROM public.order_fulfillments WHERE id = p_fulfillment_id FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'Fulfillment record not found.'; END IF;

  v_is_admin := public.is_admin(v_caller_id);
  IF auth.role() <> 'service_role' AND NOT v_is_admin AND v_fulfillment.seller_id <> v_caller_id THEN
    RAISE EXCEPTION 'Unauthorized: You can only update your own fulfillment records.';
  END IF;

  IF v_new_status = 'shipped' AND (v_tracking IS NULL OR v_carrier IS NULL) THEN
    RAISE EXCEPTION 'SHIPPING_DETAILS_REQUIRED: Enter the carrier and tracking number before dispatch.';
  END IF;

  IF v_fulfillment.status = v_new_status THEN
    UPDATE public.order_fulfillments
    SET tracking_number = COALESCE(v_tracking, tracking_number),
        shipping_carrier = COALESCE(v_carrier, shipping_carrier),
        fulfillment_notes = COALESCE(v_notes, fulfillment_notes),
        updated_at = now()
    WHERE id = p_fulfillment_id;
    RETURN jsonb_build_object('success', true, 'fulfillment_id', p_fulfillment_id, 'status', v_new_status, 'message', 'Fulfillment details updated.');
  END IF;

  IF v_fulfillment.status = 'pending' THEN
    IF v_new_status <> 'processing' THEN RAISE EXCEPTION 'Pending fulfillment may only move to processing.'; END IF;
    SELECT payment_method, is_paid INTO v_payment_method, v_order_is_paid
    FROM public.orders WHERE id = v_fulfillment.order_id;
    IF NOT v_is_admin AND auth.role() <> 'service_role'
       AND NOT COALESCE(v_order_is_paid,FALSE) AND COALESCE(v_payment_method,'') <> 'direct' THEN
      RAISE EXCEPTION 'Card orders require verified payment before fulfillment.';
    END IF;
  ELSIF v_fulfillment.status = 'processing' THEN
    IF v_new_status NOT IN ('shipped','cancelled') THEN
      RAISE EXCEPTION 'Invalid status transition from processing to % (allowed: shipped, cancelled).', v_new_status;
    END IF;
  ELSIF v_fulfillment.status = 'shipped' THEN
    IF v_new_status <> 'delivered' THEN RAISE EXCEPTION 'Shipped fulfillment may only move to delivered.'; END IF;
  ELSIF v_fulfillment.status IN ('delivered','cancelled') THEN
    RAISE EXCEPTION 'Cannot transition terminal fulfillment status % to %.', v_fulfillment.status, v_new_status;
  ELSE
    RAISE EXCEPTION 'Unknown fulfillment status.';
  END IF;

  UPDATE public.order_fulfillments
  SET status = v_new_status,
      tracking_number = COALESCE(v_tracking, tracking_number),
      shipping_carrier = COALESCE(v_carrier, shipping_carrier),
      fulfillment_notes = COALESCE(v_notes, fulfillment_notes),
      shipped_at = CASE WHEN v_new_status = 'shipped' AND shipped_at IS NULL THEN now() ELSE shipped_at END,
      delivered_at = CASE WHEN v_new_status = 'delivered' AND delivered_at IS NULL THEN now() ELSE delivered_at END,
      cancelled_at = CASE WHEN v_new_status = 'cancelled' AND cancelled_at IS NULL THEN now() ELSE cancelled_at END,
      updated_at = now()
  WHERE id = p_fulfillment_id;

  RETURN jsonb_build_object('success', true, 'fulfillment_id', p_fulfillment_id, 'status', v_new_status,
    'message', format('Fulfillment status updated to %s.', v_new_status));
END;
$$;
REVOKE ALL ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.update_seller_fulfillment_status(UUID, TEXT, TEXT, TEXT, TEXT) TO authenticated;
