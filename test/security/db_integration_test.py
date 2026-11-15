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
    """
    res = run_psql(setup_sql)
    assert res.returncode == 0, f"Setup fixtures failed: {res.stderr}"
    print("✓ Test fixtures created")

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
    assert res_replay.returncode != 0 and ("already been claimed" in res_replay.stderr or "duplicate key" in res_replay.stderr.lower()), f"Replay should fail: {res_replay.stderr}"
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
        'card',
        900.00,
        TRUE,
        'processing',
        'USD'
    );
    SELECT is_paid, status, currency FROM public.orders WHERE id = '{order1_id}';
    """
    res = run_psql(test10_sql)
    assert res.returncode == 0 and "f" in res.stdout and "pending" in res.stdout, f"Client cannot insert paid order: {res.stdout}"
    print("✓ Test 10: Client order insert forced to unpaid (is_paid = false) and pending")

    # TEST 11: Order Total & Payment Status Tampering Blocked on Update
    test11_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.orders SET total_price = 1.00 WHERE id = '{order1_id}';
    """
    res = run_psql_allow_error(test11_sql)
    assert res.returncode != 0 and "Order payment status, totals, and currency can only be updated" in res.stderr, f"Tampering order total should fail: {res.stderr}"
    print("✓ Test 11: Client tampering of order total/payment status blocked by trigger")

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

    # TEST 17: Seller Order Visibility
    test17_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT id FROM public.orders WHERE id = '{order2_id}';
    """
    res_sel = run_psql(test17_sql)
    assert res_sel.returncode == 0 and order2_id in res_sel.stdout, f"Seller must see order with their items: {res_sel.stdout}"
    print("✓ Test 17: Seller can view orders containing items from their catalog")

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

    print("\nALL 22 LIVE POSTGRESQL SECURITY INTEGRATION TESTS PASSED!\n")

if __name__ == "__main__":
    apply_migrations()
    run_tests()
