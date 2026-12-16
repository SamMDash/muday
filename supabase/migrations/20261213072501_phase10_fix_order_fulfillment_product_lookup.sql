-- Phase 10: support both Flutter and Next.js order-item reference formats.
-- Flutter stores the product UUID in item.product. The web checkout stores the
-- product UUID in item.id and uses item.product for the customer-facing URL.
-- The previous trigger cast item.product directly to UUID, which fails for web
-- orders and prevents their seller fulfillment rows from being created.

CREATE OR REPLACE FUNCTION public.sync_order_to_fulfillments()
RETURNS TRIGGER AS $$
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
        JOIN public.products p ON p.id = CASE
            WHEN COALESCE(item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'product_id')::uuid
            WHEN COALESCE(item->>'id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'id')::uuid
            WHEN COALESCE(item->>'product', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN (item->>'product')::uuid
            ELSE NULL::uuid
        END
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

-- This function is an internal trigger target, not a client-facing RPC.
REVOKE EXECUTE ON FUNCTION public.sync_order_to_fulfillments() FROM PUBLIC, anon, authenticated;

-- Repair orders created by the web checkout before this fix. The upsert is
-- intentionally non-destructive for existing seller fulfillment progress.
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
SELECT
    o.id,
    p.seller_id,
    CASE
        WHEN o.is_delivered THEN 'delivered'
        WHEN o.status = 'cancelled' THEN 'cancelled'
        WHEN o.is_paid THEN 'processing'
        ELSE 'pending'
    END,
    jsonb_agg(
        jsonb_build_object(
            'product', item->>'product',
            'name', COALESCE(item->>'name', p.name, 'Product'),
            'qty', COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1),
            'price', COALESCE((item->>'price')::numeric, p.price, 0.0),
            'image', COALESCE(item->>'image', p.thumbnail_url, '')
        )
    ),
    SUM(
        COALESCE((item->>'price')::numeric, p.price, 0.0) *
        COALESCE((item->>'qty')::int, (item->>'quantity')::int, 1)
    ),
    o.tracking_number,
    CASE WHEN o.tracking_number IS NOT NULL THEN o.updated_at ELSE NULL END,
    o.delivered_at
FROM public.orders o
CROSS JOIN LATERAL jsonb_array_elements(o.order_items) item
JOIN public.products p ON p.id = CASE
    WHEN COALESCE(item->>'product_id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        THEN (item->>'product_id')::uuid
    WHEN COALESCE(item->>'id', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        THEN (item->>'id')::uuid
    WHEN COALESCE(item->>'product', '') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
        THEN (item->>'product')::uuid
    ELSE NULL::uuid
END
WHERE p.seller_id IS NOT NULL
GROUP BY o.id, p.seller_id
ON CONFLICT (order_id, seller_id) DO NOTHING;
