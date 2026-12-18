-- ============================================================================
-- Migration: 20261115000006_phase1_finalize_payment_security.sql
-- Description: Finalizes Phase 1 payment security:
--   1. Adds check constraint enforcing revocation consistency on buyer_subscriptions.
--   2. Hardens sync_buyer_subscription to prevent stale events from restoring revoked subscriptions.
--   3. Restricts process_apple_subscription_notification to explicitly supported lifecycle statuses.
-- ============================================================================

-- 1. Revocation Consistency Check Constraint on buyer_subscriptions
DO $$
BEGIN
    -- Normalize existing rows if any inconsistency exists
    UPDATE public.buyer_subscriptions
    SET status = 'revoked'
    WHERE revoked_at IS NOT NULL AND status <> 'revoked';

    UPDATE public.buyer_subscriptions
    SET revoked_at = NOW()
    WHERE status = 'revoked' AND revoked_at IS NULL;

    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint WHERE conname = 'chk_sub_revocation_consistency'
    ) THEN
        ALTER TABLE public.buyer_subscriptions
            ADD CONSTRAINT chk_sub_revocation_consistency
            CHECK ((status = 'revoked' AND revoked_at IS NOT NULL) OR (status <> 'revoked' AND revoked_at IS NULL));
    END IF;
END $$;

-- 2. Enhanced sync_buyer_subscription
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
    SELECT * INTO v_existing
    FROM public.buyer_subscriptions
    WHERE provider = p_provider AND original_transaction_id = p_original_transaction_id
    FOR UPDATE;

    IF FOUND AND v_existing.user_id <> p_user_id THEN
        RAISE EXCEPTION 'Security violation: Subscription % from % is already bound to user %, cannot reassign to user %.',
            p_original_transaction_id, p_provider, v_existing.user_id, p_user_id;
    END IF;

    -- 3. Determine authoritative active entitlement:
    -- Priority A: Immediate Revocation
    IF p_revoked_at IS NOT NULL OR p_status = 'revoked' THEN
        v_is_active_entitled := FALSE;
        v_effective_status := 'revoked';
        p_revoked_at := COALESCE(p_revoked_at, NOW());

    -- Priority B: Stale events attempting to restore a revoked subscription
    ELSIF FOUND AND (v_existing.status = 'revoked' OR v_existing.revoked_at IS NOT NULL) THEN
        IF (p_latest_transaction_id IS NULL
            OR p_latest_transaction_id = v_existing.latest_transaction_id
            OR p_current_period_starts_at <= v_existing.revoked_at
            OR p_current_period_ends_at <= v_existing.current_period_ends_at) THEN

            -- Stale notification arrived out of order after revocation: Reject regression
            UPDATE public.buyer_subscriptions
            SET last_verified_at = NOW(),
                raw_payload = jsonb_build_object(
                    'stale_post_revocation_event_ignored', p_raw_payload,
                    'current_payload', raw_payload
                ),
                updated_at = NOW()
            WHERE id = v_existing.id;

            RETURN jsonb_build_object(
                'success', true,
                'stale_ignored', true,
                'subscription_id', v_existing.id,
                'status', 'revoked',
                'is_active', false,
                'message', 'Stale event ignored: Subscription was already revoked.'
            );
        ELSE
            -- Legitimate resubscription after revocation with strictly newer transaction and start date
            v_is_active_entitled := (p_current_period_ends_at > NOW());
            v_effective_status := CASE WHEN v_is_active_entitled THEN 'active' ELSE 'expired' END;
            p_revoked_at := NULL;
            p_revocation_reason := NULL;
        END IF;

    -- Priority C: Stale event protection on active subscriptions
    ELSIF FOUND AND v_existing.status IN ('active', 'cancelled', 'in_grace_period') AND v_existing.current_period_ends_at > NOW() AND p_revoked_at IS NULL THEN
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
        ELSE
            -- Legitimate renewal or status update
            IF p_status = 'in_grace_period' AND (p_grace_period_ends_at IS NULL OR p_grace_period_ends_at > NOW()) THEN
                v_is_active_entitled := TRUE;
                v_effective_status := 'in_grace_period';
            ELSIF p_current_period_ends_at > NOW() AND p_status IN ('active', 'cancelled', 'billing_retry') THEN
                v_is_active_entitled := TRUE;
                v_effective_status := p_status;
            ELSE
                v_is_active_entitled := FALSE;
                v_effective_status := 'expired';
            END IF;
        END IF;

    -- Priority D: Initial or normal non-stale subscription update
    ELSE
        IF p_status = 'in_grace_period' AND (p_grace_period_ends_at IS NULL OR p_grace_period_ends_at > NOW()) THEN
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
    END IF;

    -- 4. Upsert subscription record with strict revocation consistency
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
        CASE WHEN v_effective_status = 'revoked' THEN COALESCE(p_revoked_at, NOW()) ELSE NULL END,
        CASE WHEN v_effective_status = 'revoked' THEN p_revocation_reason ELSE NULL END,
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
        revoked_at = CASE
            WHEN EXCLUDED.status = 'revoked' THEN COALESCE(EXCLUDED.revoked_at, NOW())
            ELSE NULL
        END,
        revocation_reason = CASE
            WHEN EXCLUDED.status = 'revoked' THEN COALESCE(EXCLUDED.revocation_reason, buyer_subscriptions.revocation_reason)
            ELSE NULL
        END,
        last_verified_at = NOW(),
        raw_payload = EXCLUDED.raw_payload,
        updated_at = NOW()
    RETURNING id INTO v_sub_id;

    -- 5. Synchronize buyer_profiles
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

-- 3. Hardened process_apple_subscription_notification
CREATE OR REPLACE FUNCTION public.process_apple_subscription_notification(
    p_notification_uuid TEXT,
    p_notification_type TEXT,
    p_subtype TEXT,
    p_original_transaction_id TEXT,
    p_transaction_id TEXT,
    p_user_id UUID,
    p_product_id TEXT,
    p_status TEXT,
    p_environment TEXT,
    p_auto_renew BOOLEAN,
    p_period_starts_at TIMESTAMPTZ,
    p_period_ends_at TIMESTAMPTZ,
    p_grace_period_ends_at TIMESTAMPTZ DEFAULT NULL,
    p_revocation_at TIMESTAMPTZ DEFAULT NULL,
    p_revocation_reason TEXT DEFAULT NULL,
    p_raw_payload JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB AS $$
DECLARE
    v_event_record RECORD;
    v_sync_result JSONB;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Webhook notification processing requires service_role or admin.';
    END IF;

    IF p_notification_uuid IS NULL OR TRIM(p_notification_uuid) = '' THEN
        RAISE EXCEPTION 'Notification UUID is required.';
    END IF;

    -- Check if notification was already processed (deduplication)
    SELECT * INTO v_event_record
    FROM public.apple_subscription_events
    WHERE notification_uuid = p_notification_uuid;

    IF FOUND AND v_event_record.processed THEN
        RETURN jsonb_build_object(
            'success', true,
            'duplicate', true,
            'notification_uuid', p_notification_uuid,
            'message', 'Apple notification was already processed.'
        );
    END IF;

    -- Record event in audit table
    INSERT INTO public.apple_subscription_events (
        notification_type,
        subtype,
        notification_uuid,
        original_transaction_id,
        transaction_id,
        user_id,
        payload,
        created_at
    ) VALUES (
        p_notification_type,
        p_subtype,
        p_notification_uuid,
        p_original_transaction_id,
        p_transaction_id,
        p_user_id,
        p_raw_payload,
        NOW()
    )
    ON CONFLICT (notification_uuid) DO NOTHING;

    -- If user_id is null, resolve from existing subscription by original_transaction_id
    IF p_user_id IS NULL AND p_original_transaction_id IS NOT NULL THEN
        SELECT user_id INTO p_user_id
        FROM public.buyer_subscriptions
        WHERE provider = 'apple' AND original_transaction_id = p_original_transaction_id;
    END IF;

    -- Only explicitly supported lifecycle statuses may update subscriptions
    IF p_status IN ('active', 'cancelled', 'in_grace_period', 'billing_retry', 'expired', 'revoked')
       AND p_user_id IS NOT NULL
       AND p_original_transaction_id IS NOT NULL
       AND p_period_ends_at IS NOT NULL THEN

        v_sync_result := public.sync_buyer_subscription(
            p_user_id := p_user_id,
            p_provider := 'apple',
            p_product_id := p_product_id,
            p_status := p_status,
            p_original_transaction_id := p_original_transaction_id,
            p_latest_transaction_id := p_transaction_id,
            p_purchase_token := NULL,
            p_environment := p_environment,
            p_auto_renew := p_auto_renew,
            p_current_period_starts_at := p_period_starts_at,
            p_current_period_ends_at := p_period_ends_at,
            p_grace_period_ends_at := p_grace_period_ends_at,
            p_revoked_at := p_revocation_at,
            p_revocation_reason := p_revocation_reason,
            p_raw_payload := p_raw_payload
        );
    END IF;

    -- Mark notification processed
    UPDATE public.apple_subscription_events
    SET processed = TRUE,
        processed_at = NOW(),
        user_id = COALESCE(user_id, p_user_id)
    WHERE notification_uuid = p_notification_uuid;

    RETURN jsonb_build_object(
        'success', true,
        'duplicate', false,
        'user_id', p_user_id,
        'notification_uuid', p_notification_uuid,
        'sync_result', v_sync_result
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.process_apple_subscription_notification(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_apple_subscription_notification(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, JSONB) TO service_role;
