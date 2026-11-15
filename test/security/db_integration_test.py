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
    
    # 0. Create test fixtures (buyers, sellers, products)
    buyer1_id = str(uuid.uuid4())
    buyer2_id = str(uuid.uuid4())
    seller1_id = str(uuid.uuid4())
    product1_id = str(uuid.uuid4())

    setup_sql = f"""
    SET ROLE postgres;
    INSERT INTO auth.users (id, email, raw_user_meta_data)
    VALUES
        ('{buyer1_id}', 'buyer1@example.com', '{{"role": "buyer", "name": "Buyer One", "phone_number": "+251911000001"}}'::jsonb),
        ('{buyer2_id}', 'buyer2@example.com', '{{"role": "buyer", "name": "Buyer Two", "phone_number": "+251911000002"}}'::jsonb),
        ('{seller1_id}', 'seller1@example.com', '{{"role": "seller", "name": "Habesha Crafts", "phone_number": "+251911000003", "seller_profile": {{"shopName": "Habesha Store", "businessName": "Habesha Crafts LLC", "businessCategory": "HANDICRAFTS"}}}}'::jsonb);

    INSERT INTO public.products (id, name, seller_id, category, price, count_in_stock, status)
    VALUES
        ('{product1_id}', 'Tibeb Scarf', '{seller1_id}', 'HANDICRAFTS', 450.00, 10, 'approved');
    """
    res = run_psql(setup_sql)
    assert res.returncode == 0, f"Setup fixtures failed: {res.stderr}"
    print("✓ Test fixtures created")

    # TEST 1: Anonymous User Cannot Read Private Profiles directly
    test1_sql = f"""
    {set_auth_context('anon')}
    SELECT count(*) FROM public.profiles;
    """
    res = run_psql_allow_error(test1_sql)
    # anon has permission denied or 0 rows returned
    assert "permission denied" in res.stderr.lower() or " 0" in res.stdout, f"Anon should not read profiles: {res.stdout} {res.stderr}"
    print("✓ Test 1: Anonymous user cannot read private profiles directly")

    # TEST 2: Public Storefront Discovery Allowed Without Exposing PII
    test2_sql = f"""
    {set_auth_context('anon')}
    SELECT id, shop_name, rating, is_verified FROM public.public_profiles WHERE id = '{seller1_id}';
    """
    res = run_psql(test2_sql)
    assert res.returncode == 0 and "Habesha Store" in res.stdout, f"Storefront should be public: {res.stdout}"
    
    # Verify that public_profiles does NOT have email or phone_number column
    test2_pii_sql = f"""
    {set_auth_context('anon')}
    SELECT email FROM public.public_profiles;
    """
    res_pii = run_psql_allow_error(test2_pii_sql)
    assert "column \"email\" does not exist" in res_pii.stderr.lower(), "public_profiles must NOT contain email column"
    print("✓ Test 2: Public storefront available without exposing PII (email/phone excluded)")

    # TEST 3: Authenticated User Can Read Their Own Profile
    test3_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT email, phone_number FROM public.profiles WHERE id = '{buyer1_id}';
    """
    res = run_psql(test3_sql)
    assert res.returncode == 0 and "buyer1@example.com" in res.stdout, f"Owner should read own profile: {res.stdout}"
    print("✓ Test 3: Authenticated owner can read their own profile")

    # TEST 4: Authenticated User Cannot Read Another Buyer's Profile
    test4_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT count(*) FROM public.profiles WHERE id = '{buyer2_id}';
    """
    res = run_psql(test4_sql)
    assert res.returncode == 0 and "0" in res.stdout, f"Buyer 1 should not see Buyer 2 profile: {res.stdout}"
    print("✓ Test 4: Authenticated user cannot read another buyer's private profile")

    # TEST 5: Role Escalation Blocked by Trigger
    test5_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.profiles SET role = 'admin' WHERE id = '{buyer1_id}';
    """
    res = run_psql_allow_error(test5_sql)
    assert res.returncode != 0 and "Users cannot change their own role" in res.stderr, f"Role escalation was not blocked: {res.stderr}"
    print("✓ Test 5: Role escalation blocked by protect_profile_fields trigger")

    # TEST 6: Buyer Membership Payment Status Manipulation Blocked
    test6_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    UPDATE public.buyer_profiles SET registration_fee_paid = TRUE WHERE id = '{buyer1_id}';
    """
    res = run_psql_allow_error(test6_sql)
    assert res.returncode != 0 and "Membership payment status can only be updated" in res.stderr, f"Buyer update fee was not blocked: {res.stderr}"
    print("✓ Test 6: Buyer direct registration_fee_paid update blocked")

    # TEST 7: Seller Self-Verification Blocked
    test7_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    UPDATE public.seller_profiles SET is_verified = TRUE, approval_status = 'approved' WHERE id = '{seller1_id}';
    """
    res = run_psql_allow_error(test7_sql)
    assert res.returncode != 0 and "Sellers cannot alter verification status" in res.stderr, f"Seller verification was not blocked: {res.stderr}"
    print("✓ Test 7: Seller self-verification blocked by protect_seller_profile_fields trigger")

    # TEST 8: Membership Activation RPC Authorization
    test8_unauth_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    SELECT public.activate_membership('{buyer1_id}', 'in_app_purchase', 'tx-test-1');
    """
    res = run_psql_allow_error(test8_unauth_sql)
    assert res.returncode != 0 and ("permission denied" in res.stderr.lower() or "requires service_role" in res.stderr.lower()), f"Unprivileged activation should fail: {res.stderr}"

    test8_service_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.activate_membership('{buyer1_id}', 'apple_iap', 'apple-tx-999');
    """
    res = run_psql(test8_service_sql)
    assert res.returncode == 0 and "t" in res.stdout, f"Service role activation should succeed: {res.stdout}"
    print("✓ Test 8: activate_membership RPC rejects unauthorized callers and succeeds for service_role")

    # TEST 9: Duplicate Transaction ID Replay Protection
    test9_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.activate_membership('{buyer2_id}', 'apple_iap', 'apple-tx-999');
    """
    res = run_psql_allow_error(test9_sql)
    assert res.returncode != 0 and ("already been redeemed" in res.stderr or "duplicate key" in res.stderr.lower()), f"Duplicate transaction replay should fail: {res.stderr}"
    print("✓ Test 9: Duplicate transaction ID replay attack blocked across accounts")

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

    # Buyer 2 cannot cancel Buyer 1's order
    test12_b2_sql = f"""
    {set_auth_context('authenticated', buyer2_id)}
    UPDATE public.orders SET status = 'cancelled' WHERE id = '{order1_id}';
    """
    res = run_psql_allow_error(test12_b2_sql)
    assert res.returncode != 0 or " 0" in res.stdout, f"Buyer 2 should not touch Buyer 1 order: {res.stdout} {res.stderr}"
    print("✓ Test 12: Buyer cancellation policy correctly restricts cancellation to own pending order")

    # TEST 13: Seller Order Visibility
    order2_id = str(uuid.uuid4())
    test13_setup_sql = f"""
    SET ROLE postgres;
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES (
        '{order2_id}',
        '{buyer2_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 2, \"price\": 450.00}}]'::jsonb,
        'card',
        900.00,
        FALSE,
        'pending',
        'USD'
    );
    """
    run_psql(test13_setup_sql)

    test13_sql = f"""
    {set_auth_context('authenticated', seller1_id)}
    SELECT id FROM public.orders WHERE id = '{order2_id}';
    """
    res = run_psql(test13_sql)
    assert res.returncode == 0 and order2_id in res.stdout, f"Seller 1 should see order containing their product: {res.stdout}"
    print("✓ Test 13: Seller can view orders containing items from their catalog")

    # TEST 14: Atomic Order Fulfillment RPC (Stock Decrement & Payment Recording)
    test14_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_test_123', 'card', 900.00, 'usd');
    SELECT is_paid, status, payment_result->>'id' FROM public.orders WHERE id = '{order2_id}';
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res = run_psql(test14_sql)
    assert res.returncode == 0 and "processing" in res.stdout and "pi_test_123" in res.stdout, f"Fulfillment failed: {res.stdout}"
    assert "8" in res.stdout, f"Stock should be decremented from 10 to 8: {res.stdout}"
    
    # Idempotent re-run should NOT double-decrement stock
    test14_idempotent_sql = f"""
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order2_id}', 'pi_test_123', 'card', 900.00, 'usd');
    SELECT count_in_stock FROM public.products WHERE id = '{product1_id}';
    """
    res_idempotent = run_psql(test14_idempotent_sql)
    assert res_idempotent.returncode == 0 and "8" in res_idempotent.stdout, f"Idempotent fulfillment must not decrement stock twice: {res_idempotent.stdout}"
    print("✓ Test 14: Atomic order fulfillment decrements stock and is idempotent")

    # TEST 15: Overselling Prevention
    order3_id = str(uuid.uuid4())
    test15_sql = f"""
    SET ROLE postgres;
    INSERT INTO public.orders (id, user_id, order_items, payment_method, total_price, is_paid, status, currency)
    VALUES (
        '{order3_id}',
        '{buyer1_id}',
        '[{{\"product\": \"{product1_id}\", \"qty\": 20, \"price\": 450.00}}]'::jsonb,
        'card',
        9000.00,
        FALSE,
        'pending',
        'USD'
    );
    {set_auth_context('service_role')}
    SELECT public.fulfill_order('{order3_id}', 'pi_test_oversell', 'card', 9000.00, 'usd');
    """
    res = run_psql_allow_error(test15_sql)
    assert res.returncode != 0 and "Insufficient stock" in res.stderr, f"Overselling should fail: {res.stderr}"
    print("✓ Test 15: Overselling prevented: fulfill_order raises exception when quantity exceeds available stock")

    # TEST 16: Chat Participant Authorization
    test16_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    INSERT INTO public.chat_messages (id, sender_id, receiver_id, message)
    VALUES (gen_random_uuid(), '{buyer1_id}', '{seller1_id}', 'Hello seller');
    """
    res = run_psql(test16_sql)
    assert res.returncode == 0, f"Valid chat insert failed: {res.stderr}"

    # Impersonation test: buyer 1 tries to send as buyer 2
    test16_spoof_sql = f"""
    {set_auth_context('authenticated', buyer1_id)}
    INSERT INTO public.chat_messages (id, sender_id, receiver_id, message)
    VALUES (gen_random_uuid(), '{buyer2_id}', '{seller1_id}', 'Spoofed message');
    """
    res = run_psql_allow_error(test16_spoof_sql)
    assert res.returncode != 0 and "violates row-level security policy" in res.stderr.lower(), f"Chat spoofing should fail: {res.stderr}"
    print("✓ Test 16: Chat message sender spoofing blocked by RLS WITH CHECK policy")

    print("\nALL 16 LIVE POSTGRESQL SECURITY INTEGRATION TESTS PASSED!\n")

if __name__ == "__main__":
    apply_migrations()
    run_tests()
