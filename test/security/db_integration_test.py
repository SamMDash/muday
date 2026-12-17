#!/usr/bin/env python3
"""
PostgreSQL Integration Test Suite for Zemen E-Commerce Security Hardening.
Executes against local Postgres container 'pg-test' to verify RLS policies,
triggers, grants, views, and atomic RPC functions under real PostgreSQL roles.
"""

import subprocess
import sys
import uuid

def run_psql(sql: str, as_user: str = "postgres") -> subprocess.CompletedProcess:
    cmd = ["docker", "exec", "-i", "pg-test", "psql", "-U", as_user, "-v", "ON_ERROR_STOP=1"]
    return subprocess.run(cmd, input=sql, text=True, capture_output=True)

def run_psql_allow_error(sql: str, as_user: str = "postgres") -> subprocess.CompletedProcess:
    cmd = ["docker", "exec", "-i", "pg-test", "psql", "-U", as_user, "-v", "ON_ERROR_STOP=1"]
    return subprocess.run(cmd, input=sql, text=True, capture_output=True)

def apply_migrations():
    print("--- Applying all migrations in chronological order ---")
    
    # Reset public schema and ensure auth schema exists
    reset_sql = """
    DO $$
    BEGIN
        IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'anon') THEN
            CREATE ROLE anon NOLOGIN;
        END IF;
        IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'authenticated') THEN
            CREATE ROLE authenticated NOLOGIN;
        END IF;
        IF NOT EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'service_role') THEN
            CREATE ROLE service_role NOLOGIN BYPASSRLS;
        END IF;
    END $$;

    DROP SCHEMA IF EXISTS public CASCADE;
    CREATE SCHEMA public;
    GRANT ALL ON SCHEMA public TO postgres;
    GRANT ALL ON SCHEMA public TO public;
    ALTER ROLE service_role BYPASSRLS;

    CREATE SCHEMA IF NOT EXISTS auth;
    CREATE TABLE IF NOT EXISTS auth.users (
        id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
        email text,
        raw_user_meta_data jsonb DEFAULT '{}'::jsonb,
        created_at timestamptz DEFAULT now()
    );

    CREATE OR REPLACE FUNCTION auth.uid()
    RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
      SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid;
    $$;

    CREATE OR REPLACE FUNCTION auth.role()
    RETURNS text
    LANGUAGE sql STABLE
    AS $$
      SELECT COALESCE(
        NULLIF(current_setting('request.jwt.claim.role', true), ''),
        (CASE WHEN current_user = 'anon' THEN 'anon'
              WHEN current_user = 'authenticated' THEN 'authenticated'
              WHEN current_user = 'service_role' THEN 'service_role'
              ELSE current_user END)
      )::text;
    $$;
    """
    res = run_psql(reset_sql)
    assert res.returncode == 0, f"Failed to reset schema: {res.stderr}"

    migrations = [
        "20260510000000_initial_schema.sql",
        "20260511000000_add_registration_payment_details.sql",
        "20260525000000_add_buyer_profiles_insert_policy.sql",
        "20260526000000_grant_table_permissions.sql",
        "20260607000000_add_seller_website_social_media.sql",
        "20260607000001_add_phone_number_to_profiles.sql",
        "20260607000002_fix_seller_profiles_rls.sql",
        "20260607000003_update_handle_new_user.sql",
        "20260607000004_add_wishlists_table.sql",
        "20260608000000_update_profiles_rls.sql",
        "20260608000001_update_handle_new_user_phone.sql",
        "20260609000000_add_analytics_rpc.sql",
        "20260720000000_add_reviews_table.sql",
        "20260812000000_fix_products_rls.sql",
        "20260829000000_harden_reviews_and_add_stats.sql",
        "20260908000000_preserve_seller_verification_on_signup.sql",
        "20260908000001_verify_existing_sellers.sql",
        "20260914000000_add_app_crash_logs.sql",
        "20261001000000_update_product_taxonomy.sql",
        "20261115000000_phase1_security_hardening.sql",
        "20261115000001_phase1_final_security_corrections.sql",
        "20261115000002_phase1_payment_separation_and_identity_hardening.sql",
        "20261115000003_phase1_durable_stripe_reconciliation.sql",
        "20261115000004_phase1_annual_subscription_lifecycle.sql",
        "20261115000005_phase1_subscription_webhook_hardening.sql",
        "20261115000006_phase1_finalize_payment_security.sql",
        "20261117000000_phase2_p1_seller_fulfillment.sql",
        "20261217075811_stage10_order_identity_immutability.sql",
        "20261217130000_stage6_atomic_address_defaults.sql",
    ]

    for mig in migrations:
        path = f"supabase/migrations/{mig}"
        with open(path, "r", encoding="utf-8") as f:
            sql_content = f.read()
        res = run_psql(sql_content)
        if res.returncode != 0:
            print(f"FAILED on migration {mig}:")
            print(res.stderr)
            sys.exit(1)
        print(f"✓ Applied {mig}")

def set_auth_context(role: str, user_id: str = None) -> str:
    sub_val = f"'{user_id}'" if user_id else "''"
    return f"""
    SET ROLE {role};
    SET request.jwt.claim.role = '{role}';
    SET request.jwt.claim.sub = {sub_val};
    """

def run_tests():
    print("\n--- Executing Live Database Security & Integrity Tests ---")
    
    # 0. Create test fixtures (buyers, approved sellers, pending sellers, products)
    buyer1_id = str(uuid.uuid4())
    buyer2_id = str(uuid.uuid4())
    seller1_id = str(uuid.uuid4())
    pending_seller_id = str(uuid.uuid4())
    product1_id = str(uuid.uuid4())
    address1_id = str(uuid.uuid4())
    address2_id = str(uuid.uuid4())

    setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data)
    VALUES
        ('{buyer1_id}', 'buyer1@example.com', '{{"role": "buyer", "name": "Buyer One", "phone_number": "+251911000001"}}'::jsonb),
        ('{buyer2_id}', 'buyer2@example.com', '{{"role": "buyer", "name": "Buyer Two", "phone_number": "+251911000002"}}'::jsonb),
        ('{seller1_id}', 'seller1@example.com', '{{"role": "seller", "name": "Habesha Crafts", "phone_number": "+251911000003", "seller_profile": {{"shopName": "Habesha Store", "businessName": "Habesha Crafts LLC", "businessCategory": "HANDICRAFTS"}}}}'::jsonb),
        ('{pending_seller_id}', 'pending@example.com', '{{"role": "seller", "name": "Pending Seller", "phone_number": "+251911000004", "seller_profile": {{"shopName": "Pending Shop", "businessName": "Pending LLC", "businessCategory": "CLOTHING", "approvalStatus": "pending"}}}}'::jsonb);

    -- Ensure seller1 is approved and pending_seller is pending
    UPDATE public.seller_profiles SET approval_status = 'approved' WHERE id = '{seller1_id}';
    UPDATE public.seller_profiles SET approval_status = 'pending' WHERE id = '{pending_seller_id}';

    INSERT INTO public.products (id, name, price, count_in_stock, seller_id, category, status)
    VALUES ('{product1_id}', 'Handmade Scarf', 450.00, 10, '{seller1_id}', 'CLOTHING', 'approved');

    INSERT INTO public.addresses (
        id, user_id, full_name, phone_number, address_line1, city, state,
        postal_code, country, is_default
    ) VALUES
        ('{address1_id}', '{buyer1_id}', 'Buyer One', '+251911000001', 'Test Street 1', 'Addis Ababa',
         'Addis Ababa', '1000', 'Ethiopia', TRUE),
        ('{address2_id}', '{buyer1_id}', 'Buyer One', '+251911000001', 'Test Street 2', 'Addis Ababa',
         'Addis Ababa', '1000', 'Ethiopia', FALSE),
        (gen_random_uuid(), '{buyer2_id}', 'Buyer Two', '+251911000002', 'Test Street 3', 'Gondar',
         'Amhara', '6200', 'Ethiopia', TRUE);
    """
    res = run_psql(setup_sql)
    assert res.returncode == 0, f"Setup fixtures failed: {res.stderr}"
    print("✓ Test fixtures created")

    # TEST 0B: Address defaults are atomic and restricted to the owning user.
    test_address_default_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT (public.save_user_address(
        '{address2_id}',
        jsonb_build_object(
            'full_name', 'Buyer One Updated',
            'phone_number', '+251911000001',
            'address_line1', 'Updated Test Street 2',
            'address_line2', NULL,
            'city', 'Addis Ababa',
            'state', 'Addis Ababa',
            'postal_code', '1000',
            'country', 'Ethiopia',
            'is_default', TRUE
        )
    )).id;

    DO $address_test$
    DECLARE
        v_count INTEGER;
    BEGIN
        SELECT count(*) INTO v_count
        FROM public.addresses
        WHERE user_id = '{buyer1_id}' AND is_default IS TRUE;
        IF v_count <> 1 OR NOT EXISTS (
            SELECT 1 FROM public.addresses
            WHERE id = '{address2_id}' AND is_default IS TRUE
        ) THEN
            RAISE EXCEPTION 'save_user_address did not maintain exactly one default address';
        END IF;
    END;
    $address_test$;

    SELECT (public.set_user_default_address('{address1_id}')).id;

    DO $address_test$
    DECLARE
        v_count INTEGER;
    BEGIN
        SELECT count(*) INTO v_count
        FROM public.addresses
        WHERE user_id = '{buyer1_id}' AND is_default IS TRUE;
        IF v_count <> 1 OR NOT EXISTS (
            SELECT 1 FROM public.addresses
            WHERE id = '{address1_id}' AND is_default IS TRUE
        ) THEN
            RAISE EXCEPTION 'set_user_default_address did not switch the default';
        END IF;
    END;
    $address_test$;

    SELECT (public.save_user_address(
        NULL,
        jsonb_build_object(
            'full_name', 'Buyer One New',
            'phone_number', '+251911000001',
            'address_line1', 'New Test Street',
            'address_line2', NULL,
            'city', 'Addis Ababa',
            'state', 'Addis Ababa',
            'postal_code', '1000',
            'country', 'Ethiopia',
            'is_default', TRUE
        )
    )).id;
    """
    res_address = run_psql(test_address_default_sql)
    assert res_address.returncode == 0, f"Atomic address-default RPC test failed: {res_address.stderr}"
    print("✓ Test 0B: Address writes and default switching are atomic")

    test_address_wrong_owner_sql = f"""
    {set_auth_context('authenticated', buyer2_id)}
    SELECT public.set_user_default_address('{address1_id}');
    """
    res_address_owner = run_psql_allow_error(test_address_wrong_owner_sql)
    assert res_address_owner.returncode != 0 and "Address not found." in res_address_owner.stderr, f"Another user must not select this address: {res_address_owner.stderr}"
    print("✓ Test 0C: Address-default RPC rejects another user's address")

    test_address_duplicate_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    INSERT INTO public.addresses (
        user_id, full_name, phone_number, address_line1, city, state,
        postal_code, country, is_default
    ) VALUES (
        '{buyer1_id}', 'Buyer One Duplicate', '+251911000001',
        'Duplicate Default', 'Addis Ababa', 'Addis Ababa',
        '1000', 'Ethiopia', TRUE
    );
    """
    res_address_duplicate = run_psql_allow_error(test_address_duplicate_sql)
    assert res_address_duplicate.returncode != 0 and "addresses_one_default_per_user_uidx" in res_address_duplicate.stderr, f"Duplicate default address must be rejected: {res_address_duplicate.stderr}"
    print("✓ Test 0D: Database constraint prevents duplicate default addresses")

    # TEST 1: Anon cannot read profiles directly
    test1_sql = f"""
    {set_auth_context('anon')}
    SELECT count(*) FROM public.profiles;
    """
    res = run_psql_allow_error(test1_sql)
    assert res.returncode != 0 or "permission denied" in res.stderr or " 0" in res.stdout, f"Anon should be denied access to profiles: {res.stderr}"
    print("✓ Test 1: Anonymous user cannot read private profiles directly")

    # TEST 2: Public storefront available without exposing PII (email/phone excluded)
    test2_sql = f"""
    {set_auth_context('anon')}
    SELECT id, shop_name, business_name FROM public.public_profiles WHERE id = '{seller1_id}';
    """
    res = run_psql(test2_sql)
    assert res.returncode == 0 and "Habesha Store" in res.stdout, f"Storefront query failed: {res.stderr} {res.stdout}"

    # Verify PII columns do not exist in view
    test2_pii_sql = f"""
    {set_auth_context('anon')}
    SELECT email FROM public.public_profiles WHERE id = '{seller1_id}';
    """
    res_pii = run_psql_allow_error(test2_pii_sql)
    assert res_pii.returncode != 0 and "column \"email\" does not exist" in res_pii.stderr, "Email must not exist in public_profiles"
    print("✓ Test 2: Public storefront available without exposing PII (email/phone excluded)")

    # TEST 3: Buyer profile enumeration is completely blocked in public_profiles view
    test3_anon_buyer_sql = f"""
    {set_auth_context('anon')}
    SELECT count(*) FROM public.public_profiles WHERE id = '{buyer1_id}';
    """
    res_b1 = run_psql(test3_anon_buyer_sql)
    assert res_b1.returncode == 0 and " 0" in res_b1.stdout, f"Buyer 1 must not appear in public_profiles: {res_b1.stdout}"

    test3_auth_buyer_sql = f"""
    {set_auth_context('authenticated', buyer2_id)}
    SELECT count(*) FROM public.public_profiles WHERE role <> 'seller' OR id = '{buyer1_id}';
    """
    res_b2 = run_psql(test3_auth_buyer_sql)
    assert res_b2.returncode == 0 and " 0" in res_b2.stdout, f"Buyers must not be enumerable through public_profiles: {res_b2.stdout}"

    # Verify pending seller is not visible to anonymous users
    test3_pending_sql = f"""
    {set_auth_context('anon')}
    SELECT count(*) FROM public.public_profiles WHERE id = '{pending_seller_id}';
    """
    res_pending = run_psql(test3_pending_sql)
    assert res_pending.returncode == 0 and " 0" in res_pending.stdout, f"Pending seller must not appear in public_profiles: {res_pending.stdout}"
    print("✓ Test 3: Buyer profile enumeration blocked and unapproved sellers hidden")

    # TEST 4: Authenticated owner can read their own profile
    test4_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT id, email, phone_number FROM public.profiles WHERE id = '{buyer1_id}';
    """
    res = run_psql(test4_sql)
    assert res.returncode == 0 and "buyer1@example.com" in res.stdout, f"Owner should read own profile: {res.stdout}"
    print("✓ Test 4: Authenticated owner can read their own profile")

    # TEST 5: Authenticated user cannot read another buyer's private profile
    test5_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT count(*) FROM public.profiles WHERE id = '{buyer2_id}';
    """
    res = run_psql(test5_sql)
    assert res.returncode == 0 and " 0" in res.stdout, f"Buyer 1 should not read Buyer 2 profile: {res.stdout}"
    print("✓ Test 5: Authenticated user cannot read another buyer's private profile")

    # TEST 6: Role escalation blocked
    test6_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.profiles SET role = 'admin' WHERE id = '{buyer1_id}';
    """
    res = run_psql_allow_error(test6_sql)
    assert res.returncode != 0 and "Users cannot change their own role or administrative privileges" in res.stderr, f"Role escalation should fail: {res.stderr}"
    print("✓ Test 6: Role escalation blocked by protect_profile_fields trigger")

    # TEST 7: Buyer direct registration_fee_paid update blocked
    test7_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.buyer_profiles SET registration_fee_paid = TRUE WHERE id = '{buyer1_id}';
    """
    res = run_psql_allow_error(test7_sql)
    assert res.returncode != 0 and "Membership payment status can only be updated by verified server payment" in res.stderr, f"Direct membership update should fail: {res.stderr}"
    print("✓ Test 7: Buyer direct registration_fee_paid update blocked")

    # TEST 8: Seller self-verification blocked
    test8_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    UPDATE public.seller_profiles SET is_verified = TRUE, approval_status = 'approved' WHERE id = '{seller1_id}';
    """
    res = run_psql_allow_error(test8_sql)
    assert res.returncode != 0 and "Sellers cannot alter verification status" in res.stderr, f"Seller self-verification should fail: {res.stderr}"
    print("✓ Test 8: Seller self-verification blocked by protect_seller_profile_fields trigger")

    # TEST 9: activate_membership requires non-empty transaction ID and service_role
    test9_unauth_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT public.activate_membership('{buyer1_id}', 'apple_iap', 'apple-tx-001');
    """
    res = run_psql_allow_error(test9_unauth_sql)
    assert res.returncode != 0 and "permission denied" in res.stderr.lower(), f"Unauthorized membership activation should fail: {res.stderr}"

    test9_empty_tx_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.activate_membership('{buyer1_id}', 'apple_iap', '');
    """
    res_empty = run_psql_allow_error(test9_empty_tx_sql)
    assert res_empty.returncode != 0 and "non-empty transaction identifier is required" in res_empty.stderr, f"Empty transaction ID should fail: {res_empty.stderr}"

    test9_valid_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.activate_membership('{buyer1_id}', 'apple_iap', 'apple-tx-001');
    SELECT registration_fee_paid FROM public.buyer_profiles WHERE id = '{buyer1_id}';
    """
    res_valid = run_psql(test9_valid_sql)
    assert res_valid.returncode == 0 and "t" in res_valid.stdout, f"Valid activation failed: {res_valid.stderr}"

    # Cross-account transaction replay blocked
    test9_replay_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.activate_membership('{buyer2_id}', 'apple_iap', 'apple-tx-001');
    """
    res_replay = run_psql_allow_error(test9_replay_sql)
    assert res_replay.returncode != 0 and ("already been claimed" in res_replay.stderr or "already bound to user" in res_replay.stderr or "duplicate key" in res_replay.stderr.lower()), f"Replay should fail: {res_replay.stderr}"
    print("✓ Test 9: activate_membership enforces non-empty transaction ID and blocks replay attacks")

    # TEST 10: Order Insert Tampering Blocked (forced unpaid & pending)
    order1_id = str(uuid.uuid4())
    test10_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES (
        '{order1_id}',
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 2, \"price\": 450.00}}]'::jsonb,
        'direct',
        900.00,
        TRUE,
        'processing',
        'USD'
    );
    SELECT is_paid, status, currency FROM public.orders WHERE id = '{order1_id}';
    """
    res = run_psql(test10_sql)
    assert res.returncode == 0 and "f" in res.stdout and "pending" in res.stdout, f"Client cannot insert paid order: {res.stdout} STDERR: {res.stderr}"
    print("✓ Test 10: Client order insert forced to unpaid (is_paid = false) and pending")

    # TEST 11: Order Total & Payment Status Tampering Blocked on Update
    test11_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.orders SET total_price = 1.00 WHERE id = '{order1_id}';
    """
    res = run_psql_allow_error(test11_sql)
    assert res.returncode != 0 and "Unauthorized: Order payment status, totals, and currency can only be updated by the payment service or administrator." in res.stderr, f"Tampering order total should fail: {res.stderr}"
    print("✓ Test 11: Client tampering of order total/payment status blocked by trigger")

    # TEST 11B: Order ID and creation timestamp are immutable
    test11b_created_at_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.orders
    SET created_at = NOW() - INTERVAL '1 year'
    WHERE id = '{order1_id}';
    """
    res_created_at = run_psql_allow_error(test11b_created_at_sql)
    assert res_created_at.returncode != 0 and "Order identity and creation timestamp are immutable" in res_created_at.stderr, f"Creation timestamp tampering should fail: {res_created_at.stderr}"

    test11b_id_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.orders SET id = gen_random_uuid() WHERE id = '{order1_id}';
    """
    res_id = run_psql_allow_error(test11b_id_sql)
    assert res_id.returncode != 0 and "Order identity and creation timestamp are immutable" in res_id.stderr, f"Order ID tampering should fail: {res_id.stderr}"
    print("✓ Test 11B: Client cannot rewrite order identity or creation timestamp")

    # TEST 12: Buyer Cancellation Policy
    test12_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.orders SET status = 'cancelled' WHERE id = '{order1_id}';
    SELECT status FROM public.orders WHERE id = '{order1_id}';
    """
    res = run_psql(test12_sql)
    assert res.returncode == 0 and "cancelled" in res.stdout, f"Buyer should be able to cancel pending order: {res.stdout}"
    print("✓ Test 12: Buyer cancellation policy correctly restricts cancellation to own pending order")

    # TEST 13: fulfill_order rejects cancelled order
    test13_cancelled_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order1_id}', 'pi_test_cancelled', 'card', 900.00, 'usd', '{buyer1_id}');
    """
    res_canc = run_psql_allow_error(test13_cancelled_sql)
    assert res_canc.returncode != 0 and "Cannot fulfill cancelled order" in res_canc.stderr, f"Cancelled order fulfillment must fail: {res_canc.stderr}"
    print("✓ Test 13: fulfill_order rejects cancelled orders")

    # TEST 14: fulfill_order rejects wrong user, wrong amount, wrong currency, wrong PaymentIntent
    order2_id = str(uuid.uuid4())
    test14_setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order2_id}',
        '{buyer2_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 2, \"price\": 450.00}}]'::jsonb,
        'card',
        900.00,
        FALSE,
        'pending',
        'USD',
        '{{\"id\": \"pi_expected_222\"}}'::jsonb
    );
    """
    run_psql(test14_setup_sql)

    # 14a. Wrong PaymentIntent ID
    test14_wrong_pi_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_WRONG_999', 'card', 900.00, 'usd', '{buyer2_id}');
    """
    res_pi = run_psql_allow_error(test14_wrong_pi_sql)
    assert res_pi.returncode != 0 and "PaymentIntent mismatch" in res_pi.stderr, f"Wrong PI must fail: {res_pi.stderr}"

    # 14b. Wrong user ID
    test14_wrong_user_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_expected_222', 'card', 900.00, 'usd', '{buyer1_id}');
    """
    res_usr = run_psql_allow_error(test14_wrong_user_sql)
    assert res_usr.returncode != 0 and "Order" in res_usr.stderr and "belongs to user" in res_usr.stderr, f"Wrong user must fail: {res_usr.stderr}"

    # 14c. Wrong amount
    test14_wrong_amt_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_expected_222', 'card', 10.00, 'usd', '{buyer2_id}');
    """
    res_amt = run_psql_allow_error(test14_wrong_amt_sql)
    assert res_amt.returncode != 0 and "amount mismatch" in res_amt.stderr, f"Wrong amount must fail: {res_amt.stderr}"

    # 14d. Wrong currency
    test14_wrong_cur_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_expected_222', 'card', 900.00, 'eur', '{buyer2_id}');
    """
    res_cur = run_psql_allow_error(test14_wrong_cur_sql)
    assert res_cur.returncode != 0 and "currency mismatch" in res_cur.stderr, f"Wrong currency must fail: {res_cur.stderr}"
    print("✓ Test 14: fulfill_order rejects wrong PaymentIntent, user, amount, and currency")

    # TEST 15: Atomic webhook deduplication via record_and_fulfill_stripe_event
    test15_webhook_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_and_fulfill_stripe_event(
        'evt_stripe_111',
        'payment_intent.succeeded',
        '{order2_id}',
        'pi_expected_222',
        'card',
        900.00,
        'usd',
        '{buyer2_id}'
    );
    SELECT is_paid, status FROM public.orders WHERE id = '{order2_id}';
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res_wh = run_psql(test15_webhook_sql)
    assert res_wh.returncode == 0 and "processing" in res_wh.stdout, f"Webhook fulfillment failed: {res_wh.stderr} {res_wh.stdout}"
    assert "8" in res_wh.stdout, f"Stock should be decremented from 10 to 8: {res_wh.stdout}"

    # Duplicate webhook event MUST return duplicate: true and NOT double decrement stock
    test15_dup_webhook_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_and_fulfill_stripe_event(
        'evt_stripe_111',
        'payment_intent.succeeded',
        '{order2_id}',
        'pi_expected_222',
        'card',
        900.00,
        'usd',
        '{buyer2_id}'
    );
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res_dup = run_psql(test15_dup_webhook_sql)
    assert res_dup.returncode == 0 and "duplicate" in res_dup.stdout, f"Duplicate webhook must return duplicate: {res_dup.stdout}"
    assert "8" in res_dup.stdout, f"Stock must stay 8, never double decrement: {res_dup.stdout}"
    print("✓ Test 15: Webhook event deduplication is durable and prevents double-decrementing stock")

    # TEST 16: Overselling rollback prevents recording webhook event
    order3_id = str(uuid.uuid4())
    test16_setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order3_id}',
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 20, \"price\": 450.00}}]'::jsonb,
        'card',
        9000.00,
        FALSE,
        'pending',
        'USD',
        '{{\"id\": \"pi_oversell_999\"}}'::jsonb
    );
    """
    run_psql(test16_setup_sql)

    test16_oversell_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_and_fulfill_stripe_event(
        'evt_stripe_oversell_fail',
        'payment_intent.succeeded',
        '{order3_id}',
        'pi_oversell_999',
        'card',
        9000.00,
        'usd',
        '{buyer1_id}'
    );
    """
    res_over = run_psql_allow_error(test16_oversell_sql)
    assert res_over.returncode != 0 and "Insufficient stock" in res_over.stderr, f"Oversell must fail: {res_over.stderr}"

    # Verify event was NOT recorded in processed_stripe_events
    test16_event_check_sql = f"""
    SET ROLE postgres;
    SELECT count(*) FROM public.processed_stripe_events WHERE event_id = 'evt_stripe_oversell_fail';
    """
    res_chk = run_psql(test16_event_check_sql)
    assert res_chk.returncode == 0 and " 0" in res_chk.stdout, f"Failed fulfillment must NOT record event: {res_chk.stdout}"
    print("✓ Test 16: Overselling failure rolls back transaction; event is not marked processed")

    # TEST 17: Seller Order Visibility via order_fulfillments
    test17_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT id FROM public.order_fulfillments WHERE order_id = '{order2_id}' AND seller_id = '{seller1_id}';
    """
    res_sel = run_psql(test17_sql)
    assert res_sel.returncode == 0 and len(res_sel.stdout.strip().splitlines()) >= 3, f"Seller must see fulfillment with their items: {res_sel.stdout}"
    print("✓ Test 17: Seller can view orders containing items from their catalog via order_fulfillments")

    # TEST 18: Chat message sender spoofing blocked
    test18_spoof_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    INSERT INTO public.chat_messages (id, sender_id, receiver_id, message)
    VALUES (gen_random_uuid(), '{buyer2_id}', '{seller1_id}', 'Spoofed message');
    """
    res_spoof = run_psql_allow_error(test18_spoof_sql)
    assert res_spoof.returncode != 0 and "violates row-level security policy" in res_spoof.stderr.lower(), f"Chat spoofing should fail: {res_spoof.stderr}"
    print("✓ Test 18: Chat message sender spoofing blocked by RLS WITH CHECK policy")

    # TEST 19: Fail-closed purchaser identity enforcement in order fulfillment
    # 19a. fulfill_order fails when p_user_id is NULL
    order4_id = str(uuid.uuid4())
    test19_setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order4_id}',
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb,
        'card',
        450.00,
        FALSE,
        'pending',
        'USD',
        '{{\"id\": \"pi_identity_test\"}}'::jsonb
    );
    """
    run_psql(test19_setup_sql)

    test19a_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order4_id}', 'pi_identity_test', 'card', 450.00, 'usd', NULL);
    """
    res19a = run_psql_allow_error(test19a_sql)
    assert res19a.returncode != 0 and "Authenticated purchaser identity (p_user_id) is required" in res19a.stderr, f"Null p_user_id must fail: {res19a.stderr}"

    # 19b. record_and_fulfill_stripe_event fails when p_user_id is NULL
    test19b_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_and_fulfill_stripe_event(
        'evt_null_user_test',
        'payment_intent.succeeded',
        '{order4_id}',
        'pi_identity_test',
        'card',
        450.00,
        'usd',
        NULL
    );
    """
    res19b = run_psql_allow_error(test19b_sql)
    assert res19b.returncode != 0 and "Purchaser identity (p_user_id) is required" in res19b.stderr, f"Null webhook user must fail: {res19b.stderr}"

    # 19c. fulfill_order fails closed if order has no owner (user_id IS NULL)
    order_orphan_id = str(uuid.uuid4())
    test19c_setup_sql = f"""
    SET ROLE postgres;
    ALTER TABLE public.orders ALTER COLUMN user_id DROP NOT NULL;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order_orphan_id}',
        NULL,
        '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb,
        'card',
        450.00,
        FALSE,
        'pending',
        'USD',
        '{{\"id\": \"pi_orphan_test\"}}'::jsonb
    );
    """
    run_psql(test19c_setup_sql)

    test19c_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order_orphan_id}', 'pi_orphan_test', 'card', 450.00, 'usd', '{buyer1_id}');
    """
    res19c = run_psql_allow_error(test19c_sql)
    assert res19c.returncode != 0 and "purchasing account has been deleted or is unlinked" in res19c.stderr, f"Orphan order fulfillment must fail closed: {res19c.stderr}"

    # Clean up orphan order and restore NOT NULL constraint
    test19c_cleanup_sql = f"""
    SET ROLE postgres;
    DELETE FROM public.orders WHERE id = '{order_orphan_id}';
    ALTER TABLE public.orders ALTER COLUMN user_id SET NOT NULL;
    """
    run_psql(test19c_cleanup_sql)
    print("✓ Test 19: fulfill_order enforces fail-closed purchaser identity verification")

    # TEST 20: Payment Separation Database Constraints
    # 20a. buyer_profiles rejects non-IAP payment method ('card')
    test20a_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    UPDATE public.buyer_profiles
    SET registration_payment_method = 'card'
    WHERE id = '{buyer1_id}';
    """
    res20a = run_psql_allow_error(test20a_sql)
    assert res20a.returncode != 0 and "chk_buyer_profiles_payment_method" in res20a.stderr, f"Buyer profile must reject 'card': {res20a.stderr}"

    # 20b. buyer_profiles accepts 'apple_iap' and 'google_play'
    test20b_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    UPDATE public.buyer_profiles SET registration_payment_method = 'apple_iap' WHERE id = '{buyer1_id}';
    UPDATE public.buyer_profiles SET registration_payment_method = 'google_play' WHERE id = '{buyer1_id}';
    """
    res20b = run_psql(test20b_sql)
    assert res20b.returncode == 0, f"Buyer profile must accept IAP methods: {res20b.stderr}"

    # 20c. orders rejects 'apple_iap' and 'google_play'
    test20c_apple_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES (
        gen_random_uuid(),
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb,
        'apple_iap',
        450.00,
        FALSE,
        'pending',
        'USD'
    );
    """
    res20c_apple = run_psql_allow_error(test20c_apple_sql)
    assert res20c_apple.returncode != 0 and "chk_orders_payment_method" in res20c_apple.stderr, f"Orders must reject 'apple_iap': {res20c_apple.stderr}"

    test20c_google_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES (
        gen_random_uuid(),
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb,
        'google_play',
        450.00,
        FALSE,
        'pending',
        'USD'
    );
    """
    res20c_google = run_psql_allow_error(test20c_google_sql)
    assert res20c_google.returncode != 0 and "chk_orders_payment_method" in res20c_google.stderr, f"Orders must reject 'google_play': {res20c_google.stderr}"

    # 20d. orders accepts 'card', 'telebirr', and 'cbe'
    test20d_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES
        (gen_random_uuid(), '{buyer1_id}', '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb, 'card', 450.00, FALSE, 'pending', 'USD'),
        (gen_random_uuid(), '{buyer1_id}', '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb, 'telebirr', 450.00, FALSE, 'pending', 'ETB'),
        (gen_random_uuid(), '{buyer1_id}', '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb, 'cbe', 450.00, FALSE, 'pending', 'ETB');
    """
    res20d = run_psql(test20d_sql)
    assert res20d.returncode == 0, f"Orders must accept valid order payment methods: {res20d.stderr}"
    print("✓ Test 20: Database check constraints enforce payment separation between IAP and order checkout")

    # TEST 21: Durable Stripe Webhook Reconciliation Event Recording & Deduplication
    test21_rec_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_stripe_reconciliation_event(
        'evt_recon_001',
        'payment_intent.succeeded',
        'pi_recon_111',
        NULL,
        '{buyer2_id}',
        450.00,
        'USD',
        'Missing mandatory metadata.orderId for PaymentIntent pi_recon_111',
        '{{\"missingField\": \"orderId\"}}'::jsonb
    );
    SELECT count(*), status, stripe_object_id
    FROM public.stripe_reconciliation_records
    WHERE event_id = 'evt_recon_001'
    GROUP BY status, stripe_object_id;
    """
    res21 = run_psql(test21_rec_sql)
    assert res21.returncode == 0 and "pi_recon_111" in res21.stdout and "pending" in res21.stdout, f"Reconciliation recording failed: {res21.stderr} {res21.stdout}"

    # Repeated delivery updates failure_reason/diagnostics without duplicate records
    test21_dup_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.record_stripe_reconciliation_event(
        'evt_recon_001',
        'payment_intent.succeeded',
        'pi_recon_111',
        NULL,
        '{buyer2_id}',
        450.00,
        'USD',
        'Updated retry failure reason',
        '{{\"retry\": true}}'::jsonb
    );
    SELECT count(*) FROM public.stripe_reconciliation_records WHERE event_id = 'evt_recon_001';
    """
    res21_dup = run_psql(test21_dup_sql)
    assert res21_dup.returncode == 0 and " 1" in res21_dup.stdout, f"Reconciliation event must not duplicate: {res21_dup.stdout}"

    # Anonymous and non-admin cannot access or call reconciliation function
    test21_anon_sql = f"""
    {set_auth_context('anon')}
    SELECT public.record_stripe_reconciliation_event('evt_anon', 'type', 'pi_1', NULL, NULL, 10, 'usd', 'reason');
    """
    res21_anon = run_psql_allow_error(test21_anon_sql)
    assert res21_anon.returncode != 0 and ("permission denied" in res21_anon.stderr.lower() or "unauthorized" in res21_anon.stderr.lower()), f"Anon cannot record reconciliation: {res21_anon.stderr}"
    print("✓ Test 21: Durable Stripe reconciliation records unfulfilled events safely with idempotency")

    # TEST 22: Administrative Reconciliation and Order Fulfillment Workflow
    order5_id = str(uuid.uuid4())
    test22_setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order5_id}',
        '{buyer2_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 1, \"price\": 450.00}}]'::jsonb,
        'card',
        450.00,
        FALSE,
        'pending',
        'USD',
        '{{\"id\": \"pi_recon_111\"}}'::jsonb
    );
    SELECT id FROM public.stripe_reconciliation_records WHERE event_id = 'evt_recon_001';
    """
    res22_setup = run_psql(test22_setup_sql)
    assert res22_setup.returncode == 0, f"Order setup failed: {res22_setup.stderr}"
    
    # Extract reconciliation UUID from stdout
    rec_id_line = [l.strip() for l in res22_setup.stdout.splitlines() if "-" in l and len(l.strip()) == 36][0]

    # 22a. Reconciling with wrong user ID fails closed
    test22_wrong_user_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.reconcile_stripe_payment('{rec_id_line}', '{order5_id}', '{buyer1_id}', 'Invalid user reconciliation attempt');
    """
    res22_wrong = run_psql_allow_error(test22_wrong_user_sql)
    assert res22_wrong.returncode != 0 and "belongs to user" in res22_wrong.stderr, f"Reconciliation with wrong user must fail: {res22_wrong.stderr}"

    # 22b. Authorized administrative reconciliation succeeds and decrements stock
    test22_success_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.reconcile_stripe_payment('{rec_id_line}', '{order5_id}', '{buyer2_id}', 'Reconciled by admin after support verification');
    SELECT is_paid, status FROM public.orders WHERE id = '{order5_id}';
    SELECT status, order_id, user_id, reconciliation_notes FROM public.stripe_reconciliation_records WHERE id = '{rec_id_line}';
    SELECT count(*) FROM public.processed_stripe_events WHERE event_id = 'evt_recon_001';
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res22_succ = run_psql(test22_success_sql)
    assert res22_succ.returncode == 0 and "reconciled" in res22_succ.stdout, f"Administrative reconciliation failed: {res22_succ.stderr} {res22_succ.stdout}"
    assert "t" in res22_succ.stdout and "processing" in res22_succ.stdout, f"Order must be marked paid and processing: {res22_succ.stdout}"
    assert " 1" in res22_succ.stdout, f"Event must be marked processed: {res22_succ.stdout}"

    # 22c. Repeat reconciliation is idempotent and prevents double-decrementing stock
    test22_repeat_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.reconcile_stripe_payment('{rec_id_line}', '{order5_id}', '{buyer2_id}', 'Repeat try');
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res22_rep = run_psql(test22_repeat_sql)
    assert res22_rep.returncode == 0 and "already_reconciled" in res22_rep.stdout, f"Repeat reconciliation must return already_reconciled: {res22_rep.stdout}"
    print("✓ Test 22: Administrative reconciliation safely fulfills target order, updates status, and prevents replay")

    # TEST 23: Authoritative Annual Subscription Lifecycle & Account Synchronization
    sub_buyer_id = str(uuid.uuid4())
    test23_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES ('{sub_buyer_id}', 'subscriber@example.com', '{{\"role\": \"buyer\", \"name\": \"Sub Buyer\"}}'::jsonb);

    -- 23a. Initial annual subscription purchase
    SELECT public.sync_buyer_subscription(
        p_user_id := '{sub_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_latest_transaction_id := 'apple_tx_100'::text,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := (NOW() + INTERVAL '1 year')
    );

    SELECT status, original_transaction_id, auto_renew FROM public.buyer_subscriptions WHERE user_id = '{sub_buyer_id}';
    SELECT registration_fee_paid, membership_status, registration_payment_method FROM public.buyer_profiles WHERE id = '{sub_buyer_id}';
    SELECT public.has_active_membership('{sub_buyer_id}'::uuid);
    """
    res23 = run_psql(test23_sql)
    assert res23.returncode == 0 and "active" in res23.stdout and "apple_orig_100" in res23.stdout, f"Initial subscription failed: {res23.stderr} {res23.stdout}"
    assert "apple_iap" in res23.stdout, f"buyer_profiles must reflect apple_iap: {res23.stdout}"
    # Verify has_active_membership returns true
    assert " t" in res23.stdout, f"has_active_membership must return TRUE for active subscription: {res23.stdout}"

    # 23b. Annual renewal extending period end
    test23b_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    SELECT public.sync_buyer_subscription(
        p_user_id := '{sub_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_latest_transaction_id := 'apple_tx_200'::text,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := (NOW() + INTERVAL '2 years')
    );
    SELECT latest_transaction_id, current_period_ends_at > NOW() + INTERVAL '18 months' FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_100';
    SELECT public.has_active_membership('{sub_buyer_id}'::uuid);
    """
    res23b = run_psql(test23b_sql)
    assert res23b.returncode == 0 and "apple_tx_200" in res23b.stdout and " t" in res23b.stdout, f"Renewal failed: {res23b.stderr} {res23b.stdout}"
    print("✓ Test 23: Authoritative annual subscription purchase, renewal, and profile synchronization succeed")

    # TEST 24: Cancellation with Period Preservation vs Immediate Revocation
    test24_cancel_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    -- Buyer cancels auto-renew, but 2 years remain paid
    SELECT public.sync_buyer_subscription(
        p_user_id := '{sub_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'cancelled'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_current_period_ends_at := (NOW() + INTERVAL '2 years'),
        p_auto_renew := FALSE,
        p_cancelled_at := NOW(),
        p_cancellation_reason := 'User turned off auto-renew'::text
    );

    SELECT status, auto_renew FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_100';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{sub_buyer_id}';
    SELECT public.has_active_membership('{sub_buyer_id}'::uuid);
    """
    res24_cancel = run_psql(test24_cancel_sql)
    assert res24_cancel.returncode == 0 and "cancelled" in res24_cancel.stdout, f"Cancellation failed: {res24_cancel.stderr} {res24_cancel.stdout}"
    # Access must be PRESERVED until current period ends
    assert " t" in res24_cancel.stdout, f"Cancelled subscription must retain access while paid period is active: {res24_cancel.stdout}"

    # 24b. Revocation / Refund immediately revokes entitlement
    test24_revoke_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    SELECT public.sync_buyer_subscription(
        p_user_id := '{sub_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'revoked'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_current_period_ends_at := (NOW() + INTERVAL '2 years'),
        p_revoked_at := NOW(),
        p_revocation_reason := 'Chargeback or store refund'::text
    );

    SELECT status, revoked_at IS NOT NULL FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_100';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{sub_buyer_id}';
    SELECT public.has_active_membership('{sub_buyer_id}'::uuid);
    """
    res24_revoke = run_psql(test24_revoke_sql)
    assert res24_revoke.returncode == 0 and "revoked" in res24_revoke.stdout, f"Revocation failed: {res24_revoke.stderr} {res24_revoke.stdout}"
    # Access must be immediately revoked (FALSE)
    assert " f" in res24_revoke.stdout, f"Revoked subscription must immediately return FALSE for active membership: {res24_revoke.stdout}"
    print("✓ Test 24: Cancellation gracefully preserves access until expiration; revocation immediately terminates access")

    # TEST 25: Subscription Expiration & Grace Period Behavior
    exp_buyer_id = str(uuid.uuid4())
    test25_exp_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES ('{exp_buyer_id}', 'expired_buyer@example.com', '{{\"role\": \"buyer\", \"name\": \"Exp Buyer\"}}'::jsonb);

    -- Expired subscription (period end in the past)
    SELECT public.sync_buyer_subscription(
        p_user_id := '{exp_buyer_id}'::uuid,
        p_provider := 'google'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'goog_orig_exp'::text,
        p_current_period_starts_at := (NOW() - INTERVAL '13 months'),
        p_current_period_ends_at := (NOW() - INTERVAL '1 month')
    );

    SELECT status FROM public.buyer_subscriptions WHERE original_transaction_id = 'goog_orig_exp';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{exp_buyer_id}';
    SELECT public.has_active_membership('{exp_buyer_id}'::uuid);
    """
    res25_exp = run_psql(test25_exp_sql)
    assert res25_exp.returncode == 0 and "expired" in res25_exp.stdout, f"Expired sync failed: {res25_exp.stderr} {res25_exp.stdout}"
    assert " f" in res25_exp.stdout, f"Expired membership must return FALSE: {res25_exp.stdout}"

    # 25b. Billing retry in grace period maintains access
    test25_grace_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    SELECT public.sync_buyer_subscription(
        p_user_id := '{exp_buyer_id}'::uuid,
        p_provider := 'google'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'in_grace_period'::text,
        p_original_transaction_id := 'goog_orig_exp'::text,
        p_current_period_starts_at := (NOW() - INTERVAL '13 months'),
        p_current_period_ends_at := (NOW() - INTERVAL '1 month'),
        p_grace_period_ends_at := (NOW() + INTERVAL '16 days')
    );

    SELECT status FROM public.buyer_subscriptions WHERE original_transaction_id = 'goog_orig_exp';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{exp_buyer_id}';
    SELECT public.has_active_membership('{exp_buyer_id}'::uuid);
    """
    res25_grace = run_psql(test25_grace_sql)
    assert res25_grace.returncode == 0 and "in_grace_period" in res25_grace.stdout, f"Grace period sync failed: {res25_grace.stderr} {res25_grace.stdout}"
    assert " t" in res25_grace.stdout, f"Grace period must maintain active access: {res25_grace.stdout}"
    print("✓ Test 25: Subscription expiration terminates access; active grace period preserves temporary access")

    # TEST 26: Anti-Squatting / Account Hijacking Prevention
    hijacker_id = str(uuid.uuid4())
    test26_squat_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES ('{hijacker_id}', 'hijacker@example.com', '{{\"role\": \"buyer\", \"name\": \"Hijacker\"}}'::jsonb);

    -- Attempt to claim already bound 'apple_orig_100' under hijacker_id
    SELECT public.sync_buyer_subscription(
        p_user_id := '{hijacker_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := (NOW() + INTERVAL '1 year')
    );
    """
    res26 = run_psql_allow_error(test26_squat_sql)
    assert res26.returncode != 0 and "already bound to user" in res26.stderr, f"Anti-squatting check must fail: {res26.stderr}"
    print("✓ Test 26: Anti-squatting security check prevents reassigning existing store transaction to another account")

    # TEST 27: Webhook Notification Ingestion & Deduplication
    test27_notif_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';

    -- 27a. Apple App Store Server Notification V2
    SELECT public.process_apple_subscription_notification(
        p_notification_uuid := 'apple_notif_uuid_001'::text,
        p_notification_type := 'DID_RENEW'::text,
        p_subtype := 'BILLING_RECOVERY'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_transaction_id := 'apple_tx_renewed_300'::text,
        p_user_id := '{sub_buyer_id}'::uuid,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_environment := 'Production'::text,
        p_auto_renew := TRUE::boolean,
        p_period_starts_at := NOW(),
        p_period_ends_at := (NOW() + INTERVAL '3 years')
    );
    SELECT notification_uuid, processed FROM public.apple_subscription_events WHERE notification_uuid = 'apple_notif_uuid_001';

    -- Duplicate delivery is deduplicated
    SELECT public.process_apple_subscription_notification(
        p_notification_uuid := 'apple_notif_uuid_001'::text,
        p_notification_type := 'DID_RENEW'::text,
        p_subtype := 'BILLING_RECOVERY'::text,
        p_original_transaction_id := 'apple_orig_100'::text,
        p_transaction_id := 'apple_tx_renewed_300'::text,
        p_user_id := '{sub_buyer_id}'::uuid,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_environment := 'Production'::text,
        p_auto_renew := TRUE::boolean,
        p_period_starts_at := NOW(),
        p_period_ends_at := (NOW() + INTERVAL '3 years')
    );
    SELECT count(*) FROM public.apple_subscription_events WHERE notification_uuid = 'apple_notif_uuid_001';

    -- 27b. Google Play Real-Time Developer Notification (RTDN)
    SELECT public.process_google_subscription_notification(
        p_notification_type := 2::int,
        p_notification_type_name := 'SUBSCRIPTION_RENEWED'::text,
        p_event_time_millis := 1700000000000::bigint,
        p_purchase_token := 'goog_orig_exp'::text,
        p_subscription_id := 'com.hibir.zemen.membership_yearly'::text,
        p_user_id := '{exp_buyer_id}'::uuid,
        p_status := 'active'::text,
        p_auto_renew := TRUE::boolean,
        p_period_starts_at := NOW(),
        p_period_ends_at := (NOW() + INTERVAL '1 year')
    );
    SELECT purchase_token, processed FROM public.google_subscription_events WHERE purchase_token = 'goog_orig_exp';
    """
    res27 = run_psql(test27_notif_sql)
    assert res27.returncode == 0, f"Notification ingestion failed: {res27.stderr} {res27.stdout}"
    assert "apple_notif_uuid_001" in res27.stdout and "goog_orig_exp" in res27.stdout, f"Events must be recorded: {res27.stdout}"
    print("✓ Test 27: Webhook notifications for Apple and Google are ingested, deduplicated, and synchronized")

    # TEST 28: Stale Out-of-Order Webhook Event Protection
    # An active subscription with expiry in the future must NOT regress if an older expired event arrives delayed
    stale_buyer_id = str(uuid.uuid4())
    test28_stale_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES ('{stale_buyer_id}', 'stale_buyer@example.com', '{{\"role\": \"buyer\", \"name\": \"Stale Buyer\"}}'::jsonb);

    -- 1. Active annual subscription with expiration 2 years in the future
    SELECT public.sync_buyer_subscription(
        p_user_id := '{stale_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_stale_100'::text,
        p_latest_transaction_id := 'apple_tx_future_200'::text,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := (NOW() + INTERVAL '2 years')
    );

    SELECT status, current_period_ends_at > NOW() + INTERVAL '1 year' FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_stale_100';

    -- 2. Simulate delayed out-of-order event arriving with older expiry (e.g. 6 months ago)
    SELECT public.sync_buyer_subscription(
        p_user_id := '{stale_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'expired'::text,
        p_original_transaction_id := 'apple_orig_stale_100'::text,
        p_latest_transaction_id := 'apple_tx_old'::text,
        p_current_period_starts_at := (NOW() - INTERVAL '18 months'),
        p_current_period_ends_at := (NOW() - INTERVAL '6 months')
    );

    -- 3. Verify that status is still active and current_period_ends_at was NOT regressed
    SELECT status, current_period_ends_at > NOW() + INTERVAL '1 year' FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_stale_100';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{stale_buyer_id}';
    SELECT public.has_active_membership('{stale_buyer_id}'::uuid);
    """
    res28 = run_psql(test28_stale_sql)
    assert res28.returncode == 0, f"Stale event test failed: {res28.stderr} {res28.stdout}"
    assert "stale_ignored" in res28.stdout, f"RPC must return stale_ignored: {res28.stdout}"
    assert "active" in res28.stdout and " t" in res28.stdout, f"Active status and future expiry must be preserved: {res28.stdout}"
    print("✓ Test 28: Stale out-of-order webhook events are safely ignored and do not regress active subscriptions")

    # TEST 29: Google Pub/Sub Message ID Deduplication
    test29_pubsub_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';

    -- First delivery with unique message_id
    SELECT public.process_google_subscription_notification(
        p_notification_type := 2::int,
        p_notification_type_name := 'SUBSCRIPTION_RENEWED'::text,
        p_event_time_millis := 1700000001000::bigint,
        p_purchase_token := 'goog_orig_exp'::text,
        p_subscription_id := 'com.hibir.zemen.membership_yearly'::text,
        p_user_id := '{exp_buyer_id}'::uuid,
        p_status := 'active'::text,
        p_auto_renew := TRUE::boolean,
        p_period_starts_at := NOW(),
        p_period_ends_at := (NOW() + INTERVAL '1 year'),
        p_raw_payload := '{{"test": true}}'::jsonb,
        p_message_id := 'pubsub_msg_1001'::text
    );

    -- Duplicate redelivery with identical message_id
    SELECT public.process_google_subscription_notification(
        p_notification_type := 2::int,
        p_notification_type_name := 'SUBSCRIPTION_RENEWED'::text,
        p_event_time_millis := 1700000001000::bigint,
        p_purchase_token := 'goog_orig_exp'::text,
        p_subscription_id := 'com.hibir.zemen.membership_yearly'::text,
        p_user_id := '{exp_buyer_id}'::uuid,
        p_status := 'active'::text,
        p_auto_renew := TRUE::boolean,
        p_period_starts_at := NOW(),
        p_period_ends_at := (NOW() + INTERVAL '1 year'),
        p_raw_payload := '{{"test": true}}'::jsonb,
        p_message_id := 'pubsub_msg_1001'::text
    );

    -- Verify only 1 event recorded with that message_id
    SELECT count(*) FROM public.google_subscription_events WHERE message_id = 'pubsub_msg_1001';
    """
    res29 = run_psql(test29_pubsub_sql)
    assert res29.returncode == 0, f"Pub/sub deduplication failed: {res29.stderr} {res29.stdout}"
    assert "duplicate" in res29.stdout, f"Second call must detect duplicate: {res29.stdout}"
    assert " 1" in res29.stdout, f"Only 1 event record must exist: {res29.stdout}"
    print("✓ Test 29: Google Cloud Pub/Sub message_id idempotency prevents duplicate event processing")

    # TEST 30: Revocation Protection & Stale Event Rejection
    # Stale active events must NEVER restore a revoked subscription
    revoked_buyer_id = str(uuid.uuid4())
    test30_revocation_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';
    INSERT INTO auth.users (id, email, raw_user_meta_data) VALUES ('{revoked_buyer_id}', 'revoked_buyer@example.com', '{{\"role\": \"buyer\", \"name\": \"Revoked Buyer\"}}'::jsonb);

    -- 1. Initial active subscription
    SELECT public.sync_buyer_subscription(
        p_user_id := '{revoked_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_terminal_1'::text,
        p_latest_transaction_id := 'apple_tx_term_1'::text,
        p_current_period_starts_at := NOW(),
        p_current_period_ends_at := (NOW() + INTERVAL '1 year')
    );
    SELECT public.has_active_membership('{revoked_buyer_id}'::uuid);

    -- 2. Revoke subscription (store refund or fraud chargeback)
    SELECT public.sync_buyer_subscription(
        p_user_id := '{revoked_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'revoked'::text,
        p_original_transaction_id := 'apple_orig_terminal_1'::text,
        p_latest_transaction_id := 'apple_tx_term_1'::text,
        p_current_period_ends_at := (NOW() + INTERVAL '1 year'),
        p_revoked_at := NOW(),
        p_revocation_reason := 'App Store refund'::text
    );
    SELECT status, revoked_at IS NOT NULL FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_terminal_1';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{revoked_buyer_id}';
    SELECT public.has_active_membership('{revoked_buyer_id}'::uuid);

    -- 3. Stale out-of-order notification arrives (e.g. delayed 'active' event from before the refund)
    SELECT public.sync_buyer_subscription(
        p_user_id := '{revoked_buyer_id}'::uuid,
        p_provider := 'apple'::text,
        p_product_id := 'com.hibir.zemen.membership_yearly'::text,
        p_status := 'active'::text,
        p_original_transaction_id := 'apple_orig_terminal_1'::text,
        p_latest_transaction_id := 'apple_tx_term_1'::text,
        p_current_period_starts_at := (NOW() - INTERVAL '1 day'),
        p_current_period_ends_at := (NOW() + INTERVAL '364 days'),
        p_revoked_at := NULL
    );

    -- 4. Verify that stale event was IGNORED, status remains 'revoked', and access remains FALSE
    SELECT status, revoked_at IS NOT NULL FROM public.buyer_subscriptions WHERE original_transaction_id = 'apple_orig_terminal_1';
    SELECT membership_status, registration_fee_paid FROM public.buyer_profiles WHERE id = '{revoked_buyer_id}';
    SELECT public.has_active_membership('{revoked_buyer_id}'::uuid);
    """
    res30 = run_psql(test30_revocation_sql)
    assert res30.returncode == 0, f"Revocation protection test failed: {res30.stderr} {res30.stdout}"
    assert "stale_ignored" in res30.stdout, f"RPC must return stale_ignored for post-revocation stale event: {res30.stdout}"
    assert "revoked" in res30.stdout, f"Status must remain revoked: {res30.stdout}"
    # Verify has_active_membership is false
    assert " f" in res30.stdout, f"Revoked membership must remain FALSE: {res30.stdout}"
    print("✓ Test 30: Stale out-of-order events cannot restore revoked subscriptions; revocation remains terminal")

    # =========================================================================
    # PHASE 2 TESTS: SELLER ORDER FULFILLMENT WORKFLOW & MULTI-SELLER ISOLATION
    # =========================================================================
    seller2_id = str(uuid.uuid4())
    product2_id = str(uuid.uuid4())
    order_multi_id = str(uuid.uuid4())

    phase2_setup_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'service_role';

    -- Create Seller 2 profile
    INSERT INTO auth.users (id, email, raw_user_meta_data)
    VALUES ('{seller2_id}', 'seller2@example.com', '{{"role": "seller", "name": "Addis Weaving", "phone_number": "+251911000004", "seller_profile": {{"shopName": "Addis Textiles", "businessName": "Addis Weaving PLC", "businessCategory": "TEXTILES"}}}}'::jsonb);

    -- Ensure Seller 2 is approved
    UPDATE public.seller_profiles SET approval_status = 'approved', is_verified = TRUE WHERE id = '{seller2_id}';

    -- Create Product 2 owned by Seller 2
    INSERT INTO public.products (id, name, price, count_in_stock, seller_id, status)
    VALUES ('{product2_id}', 'Handwoven Tibeb Scarf', 250.00, 50, '{seller2_id}', 'approved');

    -- Create a Multi-Seller Order for Buyer 1 containing items from Seller 1 and Seller 2
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency, payment_result)
    VALUES (
        '{order_multi_id}',
        '{buyer1_id}',
        '[
            {{"product": "{product1_id}", "name": "Coffee Ceremony Set", "qty": 2, "price": 100.00}},
            {{"product": "{product2_id}", "name": "Handwoven Tibeb Scarf", "qty": 1, "price": 250.00}}
        ]'::jsonb,
        'card',
        450.00,
        TRUE,
        'processing',
        'USD',
        '{{"id": "pi_multi_seller_test", "status": "succeeded"}}'::jsonb
    );
    """
    res_p2_setup = run_psql(phase2_setup_sql)
    assert res_p2_setup.returncode == 0, f"Phase 2 setup failed: {res_p2_setup.stderr}"

    # TEST 31: Multi-seller order creates independent fulfillment records per seller
    test31_sql = f"""
    SET ROLE postgres;
    SELECT seller_id, status, subtotal, jsonb_array_length(items)
    FROM public.order_fulfillments
    WHERE order_id = '{order_multi_id}'
    ORDER BY subtotal ASC;
    """
    res31 = run_psql(test31_sql)
    assert res31.returncode == 0, f"Test 31 failed: {res31.stderr}"
    assert seller1_id in res31.stdout and "200.00" in res31.stdout, f"Seller 1 subtotal 200.00 expected: {res31.stdout}"
    assert seller2_id in res31.stdout and "250.00" in res31.stdout, f"Seller 2 subtotal 250.00 expected: {res31.stdout}"
    print("✓ Test 31: Multi-seller order creates independent fulfillment records per seller with isolated items and subtotals")

    # TEST 32: Seller A can view and update only their own fulfillment record; cannot access Seller B's fulfillment
    test32_sql = f"""
    -- Seller 1 queries order_fulfillments
    {set_auth_context('authenticated', seller1_id)}
    SELECT seller_id, subtotal FROM public.order_fulfillments WHERE order_id = '{order_multi_id}';
    """
    res32 = run_psql(test32_sql)
    assert res32.returncode == 0, f"Test 32 failed: {res32.stderr}"
    assert seller1_id in res32.stdout, f"Seller 1 must see own record: {res32.stdout}"
    assert seller2_id not in res32.stdout, f"Seller 1 MUST NOT see Seller 2 record: {res32.stdout}"

    # Seller 1 attempts to update Seller 2's fulfillment record
    test32_tamper_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller2_id}'),
        'shipped',
        'MALICIOUS_TRACKING'
    );
    """
    res32_tamper = run_psql_allow_error(test32_tamper_sql)
    assert res32_tamper.returncode != 0 or "Unauthorized" in res32_tamper.stderr or "null" in res32_tamper.stderr or "not found" in res32_tamper.stderr, f"Cross-seller update must fail: {res32_tamper.stderr}"
    print("✓ Test 32: Seller A can view and update only their own fulfillment record; Seller A cannot view or update Seller B's fulfillment")

    # TEST 33: Direct SELECT on public.orders blocked for sellers, preventing access to unrelated order items and payment details
    test33_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT count(*) FROM public.orders WHERE id = '{order_multi_id}';
    """
    res33 = run_psql(test33_sql)
    assert res33.returncode == 0 and " 0" in res33.stdout, f"Direct orders query must return 0 rows for seller to prevent data exposure: {res33.stdout}"

    # Seller accesses view instead
    test33_view_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT seller_id, buyer_name, subtotal FROM public.seller_order_fulfillments_view WHERE order_id = '{order_multi_id}';
    """
    res33_view = run_psql(test33_view_sql)
    assert res33_view.returncode == 0 and seller1_id in res33_view.stdout and "Buyer One" in res33_view.stdout, f"View must project safe seller metadata: {res33_view.stdout}"
    print("✓ Test 33: Direct SELECT on public.orders blocked for sellers; safe view projects only seller's own items")

    # TEST 34: Buyer can access their own complete order and fulfillment progress for all packages
    test34_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT count(*) FROM public.order_fulfillments WHERE order_id = '{order_multi_id}';
    """
    res34 = run_psql(test34_sql)
    assert res34.returncode == 0 and " 2" in res34.stdout, f"Buyer must see all 2 fulfillments for their multi-seller order: {res34.stdout}"
    print("✓ Test 34: Buyer can access their own complete order and fulfillment progress for all packages")

    # TEST 35: Valid seller status transitions (processing -> shipped -> delivered) succeed with timestamps and tracking
    test35_ship_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller1_id}'),
        'shipped',
        'ETH-TRK-98765',
        'Ethiopian Postal Service',
        'Shipped via express post'
    );
    """
    res35_ship = run_psql(test35_ship_sql)
    assert res35_ship.returncode == 0 and "shipped" in res35_ship.stdout, f"Shipping transition failed: {res35_ship.stderr} {res35_ship.stdout}"

    # Verify tracking number and shipped_at are persisted
    test35_verify_sql = f"""
    SET ROLE postgres;
    SELECT status, tracking_number, shipping_carrier, shipped_at IS NOT NULL
    FROM public.order_fulfillments
    WHERE order_id = '{order_multi_id}' AND seller_id = '{seller1_id}';
    """
    res35_ver = run_psql(test35_verify_sql)
    assert res35_ver.returncode == 0 and "ETH-TRK-98765" in res35_ver.stdout and " t" in res35_ver.stdout, f"Tracking data not saved: {res35_ver.stdout}"
    print("✓ Test 35: Valid seller status transitions (processing -> shipped) succeed and record timestamps and tracking details")

    # TEST 36: Invalid status transitions and field tampering are rejected at database boundary
    # 36a: Cannot transition terminal or invalid statuses (e.g. shipped -> processing)
    test36_invalid_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller1_id}'),
        'processing'
    );
    """
    res36_inv = run_psql_allow_error(test36_invalid_sql)
    assert res36_inv.returncode != 0 and "Invalid status transition" in res36_inv.stderr, f"Invalid transition must fail: {res36_inv.stderr}"

    # 36b: Tampering with core fields (items, subtotal) rejected by trigger
    test36_tamper_sql = f"""
    SET ROLE postgres;
    UPDATE public.order_fulfillments
    SET subtotal = 99999.00
    WHERE order_id = '{order_multi_id}' AND seller_id = '{seller1_id}';
    """
    res36_tamper = run_psql_allow_error(test36_tamper_sql)
    assert res36_tamper.returncode != 0 and "immutable" in res36_tamper.stderr, f"Subtotal tampering must fail: {res36_tamper.stderr}"
    print("✓ Test 36: Invalid status transitions and core field tampering rejected at database boundary")

    # TEST 37: Multi-seller parent order progress is correctly derived and independent
    # Seller 1 is 'shipped', Seller 2 is still 'processing' -> Parent order status must be 'shipped', but is_delivered FALSE
    test37_check1_sql = f"""
    SET ROLE postgres;
    SELECT status, is_delivered, delivered_at IS NOT NULL FROM public.orders WHERE id = '{order_multi_id}';
    """
    res37_chk1 = run_psql(test37_check1_sql)
    assert res37_chk1.returncode == 0 and "shipped" in res37_chk1.stdout and " f" in res37_chk1.stdout, f"Parent order must be shipped but NOT delivered: {res37_chk1.stdout}"

    # Seller 1 delivers package 1
    test37_deliver1_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller1_id}'),
        'delivered'
    );
    """
    res37_del1 = run_psql(test37_deliver1_sql)
    assert res37_del1.returncode == 0 and "delivered" in res37_del1.stdout, f"Seller 1 deliver failed: {res37_del1.stderr}"

    # Crucial assertion: Seller 1 is delivered, but Seller 2 is STILL processing.
    # Parent order MUST NOT claim whole order is delivered!
    test37_check2_sql = f"""
    SET ROLE postgres;
    SELECT status, is_delivered, delivered_at IS NOT NULL FROM public.orders WHERE id = '{order_multi_id}';
    """
    res37_chk2 = run_psql(test37_check2_sql)
    assert res37_chk2.returncode == 0 and " f" in res37_chk2.stdout, f"Parent order MUST NOT be delivered when only 1 of 2 packages delivered: {res37_chk2.stdout}"

    # Now Seller 2 ships and delivers package 2
    test37_deliver2_sql = f"""
    {set_auth_context('authenticated', seller2_id)}
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller2_id}'),
        'shipped',
        'ADDIS-TRK-555'
    );
    SELECT public.update_seller_fulfillment_status(
        (SELECT id FROM public.order_fulfillments WHERE order_id = '{order_multi_id}' AND seller_id = '{seller2_id}'),
        'delivered'
    );
    """
    res37_del2 = run_psql(test37_deliver2_sql)
    assert res37_del2.returncode == 0 and "delivered" in res37_del2.stdout, f"Seller 2 deliver failed: {res37_del2.stderr}"

    # NOW both packages are delivered: parent order must transition to delivered with delivered_at timestamp!
    test37_check3_sql = f"""
    SET ROLE postgres;
    SELECT status, is_delivered, delivered_at IS NOT NULL FROM public.orders WHERE id = '{order_multi_id}';
    """
    res37_chk3 = run_psql(test37_check3_sql)
    assert res37_chk3.returncode == 0 and "delivered" in res37_chk3.stdout and " t" in res37_chk3.stdout, f"Parent order must be delivered once all packages delivered: {res37_chk3.stdout}"
    print("✓ Test 37: Multi-seller parent order progress is correctly derived; parent not delivered until all packages complete")

    # TEST 38: Payment state cannot be altered through seller fulfillment actions; unauthorized users blocked
    test38_sql = f"""
    SET ROLE postgres;
    -- Financial state remains pristine
    SELECT is_paid, total_price, currency, payment_result->>'status'
    FROM public.orders WHERE id = '{order_multi_id}';

    -- Unauthorized user (Buyer 2) attempts to query Seller 1's fulfillment
    {set_auth_context('authenticated', buyer2_id)}
    SELECT count(*) FROM public.order_fulfillments WHERE order_id = '{order_multi_id}';
    """
    res38 = run_psql(test38_sql)
    assert res38.returncode == 0 and " 0" in res38.stdout and "450.00" in res38.stdout and "succeeded" in res38.stdout, f"Payment state must remain untouched and unauthorized user blocked: {res38.stdout}"
    print("✓ Test 38: Payment state cannot be altered through seller fulfillment actions; unauthorized users blocked")

    # TEST 39: Stage 10 order identity and creation timestamp immutability.
    # Run as the table owner to isolate trigger behavior from table grants/RLS,
    # while retaining a normal authenticated JWT claim so the trigger must
    # enforce the non-privileged caller path.
    test39_change_id_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'authenticated';
    SET request.jwt.claim.sub = '{buyer1_id}';
    UPDATE public.orders
    SET id = gen_random_uuid()
    WHERE id = '{order_multi_id}';
    """
    res39_id = run_psql_allow_error(test39_change_id_sql)
    assert (
        res39_id.returncode != 0
        and "Order identity and creation timestamp are immutable" in res39_id.stderr
    ), f"Authenticated buyer must not change an order ID: {res39_id.stderr}"

    test39_change_created_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'authenticated';
    SET request.jwt.claim.sub = '{buyer1_id}';
    UPDATE public.orders
    SET created_at = created_at - INTERVAL '1 day'
    WHERE id = '{order_multi_id}';
    """
    res39_created = run_psql_allow_error(test39_change_created_sql)
    assert (
        res39_created.returncode != 0
        and "Order identity and creation timestamp are immutable" in res39_created.stderr
    ), f"Authenticated buyer must not rewrite created_at: {res39_created.stderr}"

    # The trigger also owns the timestamp on INSERT. A non-privileged caller
    # cannot backdate a newly inserted order.
    order_timestamp_id = str(uuid.uuid4())
    test39_insert_sql = f"""
    SET ROLE postgres;
    SET request.jwt.claim.role = 'authenticated';
    SET request.jwt.claim.sub = '{buyer1_id}';
    INSERT INTO public.orders (
        id, user_id, order_items, payment_method, total_price,
        is_paid, status, currency, created_at
    ) VALUES (
        '{order_timestamp_id}', '{buyer1_id}',
        '[{{"product": "{product1_id}", "qty": 1, "price": 450.00}}]'::jsonb,
        'direct', 450.00, FALSE, 'pending', 'ETB',
        NOW() - INTERVAL '10 years'
    );
    SELECT created_at > NOW() - INTERVAL '1 minute'
    FROM public.orders WHERE id = '{order_timestamp_id}';
    """
    res39_insert = run_psql(test39_insert_sql)
    assert (
        res39_insert.returncode == 0 and " t" in res39_insert.stdout
    ), f"Non-privileged inserts must receive a database-owned creation timestamp: {res39_insert.stderr} {res39_insert.stdout}"

    print("✓ Test 39: Order IDs and creation timestamps are immutable; client-supplied insert timestamps are replaced")

    print("\nALL 39 LIVE POSTGRESQL SECURITY & FULFILLMENT INTEGRATION TESTS PASSED!\n")

if __name__ == "__main__":
    apply_migrations()
    run_tests()
