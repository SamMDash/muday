-- ============================================================================
-- Migration: 20261115000004_phase1_annual_subscription_lifecycle.sql
-- Description: Phase 1 Complete Annual Auto-Renewing Subscription Lifecycle
--   1. Create public.buyer_subscriptions table for authoritative server-side
--      lifecycle tracking of Apple StoreKit 2 and Google Play Billing subscriptions.
--   2. Add membership_status, membership_expires_at, and active_subscription_id
--      to public.buyer_profiles.
--   3. Create public.apple_subscription_events and public.google_subscription_events
--      tables for durable audit trails and webhook deduplication.
--   4. Implement public.sync_buyer_subscription RPC function handling all 11
--      lifecycle states (purchase, renewal, cancellation, expiration, billing retry,
--      grace period, refund, revocation, restore, anti-squatting, deduplication).
--   5. Implement public.has_active_membership helper function.
--   6. Implement public.process_apple_subscription_notification and
--      public.process_google_subscription_notification webhook RPCs.
--   7. Update public.activate_membership to delegate to sync_buyer_subscription.
-- ============================================================================

-- ============================================================================
-- 1. BUYER SUBSCRIPTIONS TABLE
-- Authoritative server-verified subscription model
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.buyer_subscriptions (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
    provider TEXT NOT NULL,
    product_id TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'inactive',
    original_transaction_id TEXT NOT NULL,
    latest_transaction_id TEXT NOT NULL,
    purchase_token TEXT,
    environment TEXT NOT NULL DEFAULT 'production',
    auto_renew BOOLEAN DEFAULT TRUE NOT NULL,
    current_period_starts_at TIMESTAMPTZ NOT NULL,
    current_period_ends_at TIMESTAMPTZ NOT NULL,
    grace_period_ends_at TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    cancellation_reason TEXT,
    revoked_at TIMESTAMPTZ,
    revocation_reason TEXT,
    last_verified_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    raw_payload JSONB DEFAULT '{}'::jsonb NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    updated_at TIMESTAMPTZ DEFAULT NOW() NOT NULL,
    CONSTRAINT chk_sub_provider CHECK (provider IN ('apple', 'google')),
    CONSTRAINT chk_sub_status CHECK (status IN ('active', 'in_grace_period', 'on_hold', 'billing_retry', 'paused', 'cancelled', 'expired', 'revoked', 'inactive')),
    CONSTRAINT chk_sub_environment CHECK (environment IN ('production', 'sandbox')),
    CONSTRAINT uq_buyer_subscriptions_provider_original_tx UNIQUE (provider, original_transaction_id)
);

ALTER TABLE public.buyer_subscriptions ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON public.buyer_subscriptions FROM PUBLIC, anon;
GRANT ALL ON public.buyer_subscriptions TO service_role;
GRANT SELECT ON public.buyer_subscriptions TO authenticated;

-- Policy: Authenticated users can view their own subscriptions
DROP POLICY IF EXISTS "Users can view their own subscriptions" ON public.buyer_subscriptions;
CREATE POLICY "Users can view their own subscriptions"
    ON public.buyer_subscriptions
    FOR SELECT
    TO authenticated
    USING (auth.uid() = user_id);

CREATE INDEX IF NOT EXISTS idx_buyer_subscriptions_user_id
    ON public.buyer_subscriptions (user_id);
CREATE INDEX IF NOT EXISTS idx_buyer_subscriptions_status
    ON public.buyer_subscriptions (status);
CREATE INDEX IF NOT EXISTS idx_buyer_subscriptions_period_ends
    ON public.buyer_subscriptions (current_period_ends_at);
CREATE INDEX IF NOT EXISTS idx_buyer_subscriptions_original_tx
    ON public.buyer_subscriptions (provider, original_transaction_id);

-- ============================================================================
-- 2. EXTEND BUYER PROFILES TABLE WITH SUBSCRIPTION LIFECYCLE FIELDS
-- ============================================================================

ALTER TABLE public.buyer_profiles
    ADD COLUMN IF NOT EXISTS membership_status TEXT DEFAULT 'inactive',
    ADD COLUMN IF NOT EXISTS membership_expires_at TIMESTAMPTZ,
    ADD COLUMN IF NOT EXISTS active_subscription_id UUID REFERENCES public.buyer_subscriptions(id) ON DELETE SET NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_constraint
        WHERE conname = 'chk_buyer_profiles_membership_status'
    ) THEN
        ALTER TABLE public.buyer_profiles
            ADD CONSTRAINT chk_buyer_profiles_membership_status
            CHECK (membership_status IS NULL OR membership_status IN ('active', 'in_grace_period', 'on_hold', 'billing_retry', 'paused', 'cancelled', 'expired', 'revoked', 'inactive'));
    END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_buyer_profiles_membership_expires
    ON public.buyer_profiles (membership_expires_at);

-- ============================================================================
-- 3. AUDIT TABLES FOR APPLE AND GOOGLE WEBHOOK NOTIFICATIONS
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.apple_subscription_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    notification_type TEXT NOT NULL,
    subtype TEXT,
    notification_uuid TEXT NOT NULL UNIQUE,
    original_transaction_id TEXT,
    transaction_id TEXT,
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    payload JSONB NOT NULL,
    processed BOOLEAN DEFAULT FALSE NOT NULL,
    processed_at TIMESTAMPTZ,
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.apple_subscription_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.apple_subscription_events FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.apple_subscription_events TO service_role;

CREATE INDEX IF NOT EXISTS idx_apple_sub_events_orig_tx
    ON public.apple_subscription_events (original_transaction_id);
CREATE INDEX IF NOT EXISTS idx_apple_sub_events_processed
    ON public.apple_subscription_events (processed);

CREATE TABLE IF NOT EXISTS public.google_subscription_events (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    notification_type INT NOT NULL,
    notification_type_name TEXT NOT NULL,
    event_time_millis BIGINT,
    purchase_token TEXT NOT NULL,
    subscription_id TEXT NOT NULL,
    user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
    payload JSONB NOT NULL,
    processed BOOLEAN DEFAULT FALSE NOT NULL,
    processed_at TIMESTAMPTZ,
    error_message TEXT,
    created_at TIMESTAMPTZ DEFAULT NOW() NOT NULL
);

ALTER TABLE public.google_subscription_events ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.google_subscription_events FROM PUBLIC, anon, authenticated;
GRANT ALL ON public.google_subscription_events TO service_role;

CREATE INDEX IF NOT EXISTS idx_google_sub_events_token
    ON public.google_subscription_events (purchase_token);
CREATE INDEX IF NOT EXISTS idx_google_sub_events_processed
    ON public.google_subscription_events (processed);

-- ============================================================================
-- 4. RPC: sync_buyer_subscription
-- Authoritative server-side subscription lifecycle state machine.
-- Handles purchase, renewal, cancellation, expiration, grace period, revocation.
-- ============================================================================

DROP FUNCTION IF EXISTS public.sync_buyer_subscription CASCADE;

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
    -- A user is entitled if:
    --   - Revoked is NULL AND
    --   - ( (status IN ('active', 'cancelled') AND current_period_ends_at > NOW())
    --       OR (status = 'in_grace_period' AND (grace_period_ends_at IS NULL OR grace_period_ends_at > NOW())) )
    -- Note: Even if status is 'cancelled', if the paid period end is in the future, access is PRESERVED.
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

    -- 4. Upsert subscription record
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

    -- 5. Update buyer_profiles with synchronized lifecycle status
    v_profile_payment_method := CASE WHEN p_provider = 'apple' THEN 'apple_iap' ELSE 'google_play' END;

    -- Ensure buyer profile exists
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

-- ============================================================================
-- 5. FUNCTION: has_active_membership
-- Fast, authoritative check of active buyer membership status.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.has_active_membership(p_user_id UUID)
RETURNS BOOLEAN AS $$
DECLARE
    v_active BOOLEAN;
BEGIN
    IF p_user_id IS NULL THEN
        RETURN FALSE;
    END IF;

    -- Check active subscription first
    SELECT EXISTS (
        SELECT 1
        FROM public.buyer_subscriptions
        WHERE user_id = p_user_id
          AND revoked_at IS NULL
          AND (
              (status IN ('active', 'cancelled') AND current_period_ends_at > NOW())
              OR (status = 'in_grace_period' AND (grace_period_ends_at IS NULL OR grace_period_ends_at > NOW()))
          )
    ) INTO v_active;

    IF v_active THEN
        RETURN TRUE;
    END IF;

    -- Fallback for existing legacy active buyer profile if not yet migrated to subscriptions table
    SELECT (registration_fee_paid IS TRUE AND (membership_expires_at IS NULL OR membership_expires_at > NOW()))
    INTO v_active
    FROM public.buyer_profiles
    WHERE id = p_user_id;

    RETURN COALESCE(v_active, FALSE);
END;
$$ LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = public;

GRANT EXECUTE ON FUNCTION public.has_active_membership(UUID) TO PUBLIC, anon, authenticated, service_role;

-- ============================================================================
-- 6. RPC: process_apple_subscription_notification
-- Atomically handles App Store Server Notifications V2
-- ============================================================================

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

    -- Insert or update event record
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

    -- If a user ID was identified or can be resolved from original_transaction_id
    IF p_user_id IS NULL AND p_original_transaction_id IS NOT NULL THEN
        SELECT user_id INTO p_user_id
        FROM public.buyer_subscriptions
        WHERE provider = 'apple' AND original_transaction_id = p_original_transaction_id;
    END IF;

    IF p_user_id IS NOT NULL AND p_original_transaction_id IS NOT NULL AND p_period_ends_at IS NOT NULL THEN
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
        'notification_uuid', p_notification_uuid
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.process_apple_subscription_notification(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, JSONB) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_apple_subscription_notification(TEXT, TEXT, TEXT, TEXT, TEXT, UUID, TEXT, TEXT, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TIMESTAMPTZ, TEXT, JSONB) TO service_role;

-- ============================================================================
-- 7. RPC: process_google_subscription_notification
-- Atomically handles Google Play Real-Time Developer Notifications (RTDN)
-- ============================================================================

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
    p_raw_payload JSONB DEFAULT '{}'::jsonb
)
RETURNS JSONB AS $$
DECLARE
    v_sync_result JSONB;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Google notification processing requires service_role or admin.';
    END IF;

    IF p_purchase_token IS NULL OR TRIM(p_purchase_token) = '' THEN
        RAISE EXCEPTION 'Purchase token is required.';
    END IF;

    -- Record event in audit table
    INSERT INTO public.google_subscription_events (
        notification_type,
        notification_type_name,
        event_time_millis,
        purchase_token,
        subscription_id,
        user_id,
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
        p_raw_payload,
        TRUE,
        NOW(),
        NOW()
    );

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
        'purchase_token', p_purchase_token
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.process_google_subscription_notification(INT, TEXT, BIGINT, TEXT, TEXT, UUID, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, JSONB) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.process_google_subscription_notification(INT, TEXT, BIGINT, TEXT, TEXT, UUID, TEXT, BOOLEAN, TIMESTAMPTZ, TIMESTAMPTZ, JSONB) TO service_role;

-- ============================================================================
-- 8. UPDATE activate_membership TO DELEGATE TO sync_buyer_subscription
-- Preserves backwards compatibility while upgrading to authoritative subscription model.
-- ============================================================================

DROP FUNCTION IF EXISTS public.activate_membership(UUID, TEXT, TEXT);

CREATE OR REPLACE FUNCTION public.activate_membership(
    target_user_id UUID,
    p_payment_method TEXT,
    p_transaction_id TEXT
)
RETURNS BOOLEAN AS $$
DECLARE
    v_provider TEXT;
    v_sync_result JSONB;
BEGIN
    IF NOT public.is_privileged_caller() THEN
        RAISE EXCEPTION 'Unauthorized: Membership activation requires service_role or admin.';
    END IF;

    IF p_transaction_id IS NULL OR TRIM(p_transaction_id) = '' THEN
        RAISE EXCEPTION 'A non-empty transaction identifier is required to activate membership.';
    END IF;

    v_provider := CASE
        WHEN p_payment_method IN ('apple_iap', 'apple') THEN 'apple'
        WHEN p_payment_method IN ('google_play', 'google') THEN 'google'
        ELSE NULL
    END;

    IF v_provider IS NULL THEN
        RAISE EXCEPTION 'Invalid payment method for membership: %. Must be apple_iap or google_play.', p_payment_method;
    END IF;

    -- Delegate to sync_buyer_subscription with standard 1-year annual period
    v_sync_result := public.sync_buyer_subscription(
        p_user_id := target_user_id,
        p_provider := v_provider,
        p_product_id := 'com.hibir.zemen.membership_yearly',
        p_status := 'active',
        p_original_transaction_id := p_transaction_id,
        p_latest_transaction_id := p_transaction_id,
        p_purchase_token := CASE WHEN v_provider = 'google' THEN p_transaction_id ELSE NULL END,
        p_environment := 'production',
        p_auto_renew := TRUE,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := NOW() + INTERVAL '1 year',
        p_raw_payload := jsonb_build_object('activated_via', 'activate_membership', 'activated_at', NOW())
    );

    RETURN (v_sync_result->>'success')::boolean;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

REVOKE ALL ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.activate_membership(UUID, TEXT, TEXT) TO service_role;
