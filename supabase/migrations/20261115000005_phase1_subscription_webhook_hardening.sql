-- ============================================================================
-- Migration: 20261115000005_phase1_subscription_webhook_hardening.sql
-- Description: Hardens subscription webhook processing against out-of-order/stale
--              events, adds Pub/Sub message deduplication, and secures sync_buyer_subscription.
-- ============================================================================

-- 1. Add message_id column to google_subscription_events for Pub/Sub deduplication
ALTER TABLE public.google_subscription_events
ADD COLUMN IF NOT EXISTS message_id TEXT;

CREATE UNIQUE INDEX IF NOT EXISTS idx_google_sub_events_message_id
    ON public.google_subscription_events (message_id)
    WHERE message_id IS NOT NULL;

-- 2. Enhanced sync_buyer_subscription: Protects against out-of-order / stale event regression
CREATE OR REPLACE FUNCTION public.sync_buyer_subscription(
    p_user_id UUID,
    p_provider TEXT,
    p_product_id TEXT,
    p_status TEXT,
    p_original_transaction_id TEXT,
    p_latest_transaction_id TEXT DEFAULT NULL,
    p_purchase_token TEXT DEFAULT NULL,
    p_environment TEXT DEFAULT 'production',
    p_auto_renew BOOLEAN DEFAULT TRUE,
    p_current_period_starts_at TIMESTAMPTZ DEFAULT NOW(),
    p_current_period_ends_at TIMESTAMPTZ DEFAULT NULL,
    p_grace_period_ends_at TIMESTAMPTZ DEFAULT NULL,
    p_cancelled_at TIMESTAMPTZ DEFAULT NULL,
    p_cancellation_reason TEXT DEFAULT NULL,
    p_revoked_at TIMESTAMPTZ DEFAULT NULL,
    p_revocation_reason TEXT DEFAULT NULL,
    p_raw_payload JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB AS $$
DECLARE
    v_existing RECORD;
    v_sub_id UUID;
    v_is_active_entitled BOOLEAN;
    v_effective_status TEXT;
    v_profile_payment_method TEXT;
BEGIN
    -- 1. Privileged caller check
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Subscription synchronization requires service_role or admin.';
    END IF;

    IF p_user_id IS NULL THEN
        RAISE EXCEPTION 'Target user ID cannot be null.';
    END IF;

    IF p_provider IS NULL OR p_provider NOT IN ('apple', 'google') THEN
        RAISE EXCEPTION 'Invalid subscription provider: %. Must be apple or google.', p_provider;
    END IF;

    IF p_original_transaction_id IS NULL OR TRIM(p_original_transaction_id) = '' THEN
        RAISE EXCEPTION 'Original transaction ID is required.';
    END IF;

    IF p_current_period_ends_at IS NULL THEN
        RAISE EXCEPTION 'Current period expiration timestamp is required.';
    END IF;

    -- 2. Anti-squatting / Account reassignment check:
    -- Verify whether this provider original transaction ID is already bound to a DIFFERENT user
    SELECT * INTO v_existing
    FROM public.buyer_subscriptions
    WHERE provider = p_provider AND original_transaction_id = p_original_transaction_id
    FOR UPDATE;

    IF FOUND AND v_existing.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Security violation: Subscription % from % is already bound to user %, cannot reassign to user %.',
            p_original_transaction_id, p_provider, v_existing.user_id, p_user_id;
    END IF;

    -- 3. Determine authoritative active entitlement:
    -- Priority: Revocation takes immediate precedence
    IF p_revoked_at IS NOT NULL THEN
        v_is_active_entitled := FALSE;
        v_effective_status := 'revoked';
    ELSIF p_status = 'in_grace_period' AND (p_grace_period_ends_at IS NULL OR p_grace_period_ends_at > NOW()) THEN
        v_is_active_entitled := TRUE;
        v_effective_status := 'in_grace_period';
    ELSIF p_current_period_ends_at > NOW() AND p_status IN ('active', 'cancelled', 'billing_retry') THEN
        v_is_active_entitled := TRUE;
        v_effective_status := p_status;
    ELSE
        v_is_active_entitled := FALSE;
        v_effective_status := CASE
            WHEN p_status IN ('active', 'billing_retry') THEN 'expired'
            ELSE p_status
        END;
    END IF;

    -- 4. Out-of-order / Stale event protection:
    -- If existing subscription is active with a further expiration,
    -- and incoming event is NOT a revocation, ignore stale status regression.
    IF FOUND AND p_revoked_at IS NULL THEN
        IF (v_existing.status IN ('active', 'cancelled', 'in_grace_period') AND v_existing.current_period_ends_at > NOW()) THEN
            IF p_current_period_ends_at < v_existing.current_period_ends_at THEN
                -- Stale notification arrived out of order (e.g. old expiry arriving after renewal)
                UPDATE public.buyer_subscriptions
                SET last_verified_at = NOW(),
                    raw_payload = jsonb_build_object(
                        'last_stale_event_ignored', p_raw_payload,
                        'current_payload', raw_payload
                    ),
                    updated_at = NOW()
                WHERE id = v_existing.id;

                RETURN jsonb_build_object(
                    'success', true,
                    'stale_ignored', true,
                    'subscription_id', v_existing.id,
                    'status', v_existing.status,
                    'is_active', true,
                    'expires_at', v_existing.current_period_ends_at
                );
            END IF;
        END IF;
    END IF;

    -- 5. Upsert subscription record
    INSERT INTO public.buyer_subscriptions (
        user_id,
        provider,
        product_id,
        status,
        original_transaction_id,
        latest_transaction_id,
        purchase_token,
        environment,
        auto_renew,
        current_period_starts_at,
        current_period_ends_at,
        grace_period_ends_at,
        cancelled_at,
        cancellation_reason,
        revoked_at,
        revocation_reason,
        last_verified_at,
        raw_payload,
        created_at,
        updated_at
    ) VALUES (
        p_user_id,
        p_provider,
        p_product_id,
        v_effective_status,
        p_original_transaction_id,
        COALESCE(p_latest_transaction_id, p_original_transaction_id),
        p_purchase_token,
        LOWER(COALESCE(p_environment, 'production')),
        COALESCE(p_auto_renew, TRUE),
        p_current_period_starts_at,
        p_current_period_ends_at,
        p_grace_period_ends_at,
        p_cancelled_at,
        p_cancellation_reason,
        p_revoked_at,
        p_revocation_reason,
        NOW(),
        COALESCE(p_raw_payload, '{}'::jsonb),
        NOW(),
        NOW()
    )
    ON CONFLICT (provider, original_transaction_id) DO UPDATE
    SET status = EXCLUDED.status,
        latest_transaction_id = EXCLUDED.latest_transaction_id,
        purchase_token = COALESCE(EXCLUDED.purchase_token, buyer_subscriptions.purchase_token),
        auto_renew = EXCLUDED.auto_renew,
        current_period_starts_at = EXCLUDED.current_period_starts_at,
        current_period_ends_at = EXCLUDED.current_period_ends_at,
        grace_period_ends_at = EXCLUDED.grace_period_ends_at,
        cancelled_at = COALESCE(EXCLUDED.cancelled_at, buyer_subscriptions.cancelled_at),
        cancellation_reason = COALESCE(EXCLUDED.cancellation_reason, buyer_subscriptions.cancellation_reason),
        revoked_at = COALESCE(EXCLUDED.revoked_at, buyer_subscriptions.revoked_at),
        revocation_reason = COALESCE(EXCLUDED.revocation_reason, buyer_subscriptions.revocation_reason),
        last_verified_at = NOW(),
        raw_payload = EXCLUDED.raw_payload,
        updated_at = NOW()
    RETURNING id INTO v_sub_id;

    -- 6. Synchronize buyer_profiles
    v_profile_payment_method := CASE WHEN p_provider = 'apple' THEN 'apple_iap' ELSE 'google_play' END;

    INSERT INTO public.buyer_profiles (id, registration_fee_paid, registration_paid_at, registration_payment_method)
    VALUES (p_user_id, v_is_active_entitled, p_current_period_starts_at, v_profile_payment_method)
    ON CONFLICT (id) DO NOTHING;

    UPDATE public.buyer_profiles
    SET membership_status = v_effective_status,
        membership_expires_at = p_current_period_ends_at,
        active_subscription_id = v_sub_id,
        registration_fee_paid = v_is_active_entitled,
        registration_paid_at = COALESCE(registration_paid_at, p_current_period_starts_at),
        registration_transaction_id = COALESCE(p_latest_transaction_id, p_original_transaction_id),
        registration_payment_method = v_profile_payment_method
    WHERE id = p_user_id;

    RETURN jsonb_build_object(
        'success', true,
        'subscription_id', v_sub_id,
        'status', v_effective_status,
        'is_active', v_is_active_entitled,
        'expires_at', p_current_period_ends_at
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.sync_buyer_subscription(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TIMESTAMPTZ, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.sync_buyer_subscription(UUID, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, TIMESTAMPTZ, TEXT, JSONB) TO service_role;

-- 3. Enhanced process_google_subscription_notification with message_id deduplication
DROP FUNCTION IF EXISTS public.process_google_subscription_notification(INT, TEXT, BIGINT, TEXT, TEXT, UUID, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, JSONB);

CREATE OR REPLACE FUNCTION public.process_google_subscription_notification(
    p_notification_type INT,
    p_notification_type_name TEXT,
    p_event_time_millis BIGINT,
    p_purchase_token TEXT,
    p_subscription_id TEXT,
    p_user_id UUID,
    p_status TEXT,
    p_auto_renew BOOLEAN,
    p_period_starts_at TIMESTAMPTZ,
    p_period_ends_at TIMESTAMPTZ,
    p_raw_payload JSONB DEFAULT '{}'::jsonb,
    p_message_id TEXT DEFAULT NULL
)
RETURNS JSONB AS $$
DECLARE
    v_sync_result JSONB;
    v_existing_event RECORD;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Google notification processing requires service_role or admin.';
    END IF;

    IF p_purchase_token IS NULL OR TRIM(p_purchase_token) = '' THEN
        RAISE EXCEPTION 'Purchase token is required.';
    END IF;

    -- Pub/Sub Deduplication check
    IF p_message_id IS NOT NULL THEN
        SELECT * INTO v_existing_event
        FROM public.google_subscription_events
        WHERE message_id = p_message_id;

        IF FOUND AND v_existing_event.processed THEN
            RETURN jsonb_build_object(
                'success', true,
                'duplicate', true,
                'message_id', p_message_id,
                'purchase_token', p_purchase_token
            );
        END IF;
    END IF;

    -- Record event in audit table
    INSERT INTO public.google_subscription_events (
        notification_type,
        notification_type_name,
        event_time_millis,
        purchase_token,
        subscription_id,
        user_id,
        message_id,
        payload,
        processed,
        processed_at,
        created_at
    ) VALUES (
        p_notification_type,
        p_notification_type_name,
        p_event_time_millis,
        p_purchase_token,
        p_subscription_id,
        p_user_id,
        p_message_id,
        p_raw_payload,
        TRUE,
        NOW(),
        NOW()
    )
    ON CONFLICT (message_id) WHERE message_id IS NOT NULL DO NOTHING;

    -- If user_id is null, resolve from existing subscription by purchase_token or original_transaction_id
    IF p_user_id IS NULL THEN
        SELECT user_id INTO p_user_id
        FROM public.buyer_subscriptions
        WHERE provider = 'google' AND (purchase_token = p_purchase_token OR original_transaction_id = p_purchase_token);
    END IF;

    IF p_user_id IS NOT NULL AND p_period_ends_at IS NOT NULL THEN
        v_sync_result := public.sync_buyer_subscription(
            p_user_id := p_user_id,
            p_provider := 'google',
            p_product_id := p_subscription_id,
            p_status := p_status,
            p_original_transaction_id := p_purchase_token,
            p_latest_transaction_id := p_purchase_token,
            p_purchase_token := p_purchase_token,
            p_environment := 'production',
            p_auto_renew := p_auto_renew,
            p_current_period_starts_at := p_period_starts_at,
            p_current_period_ends_at := p_period_ends_at,
            p_raw_payload := p_raw_payload
        );
    END IF;

    RETURN jsonb_build_object(
        'success', true,
        'user_id', p_user_id,
        'purchase_token', p_purchase_token,
        'sync_result', v_sync_result
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.process_google_subscription_notification(INT, TEXT, BIGINT, TEXT, TEXT, UUID, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, JSONB, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_google_subscription_notification(INT, TEXT, BIGINT, TEXT, TEXT, UUID, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, JSONB, TEXT) TO service_role;
