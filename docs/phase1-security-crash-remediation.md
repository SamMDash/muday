# Phase 1 — Security and crash remediation

**Started:** 2026-12-23  
**Working branch:** `feat/ethiopian-luxe`  
**Supabase project:** existing project `rqyudnsguyrelbgznaot`

This is an incremental remediation record. It does not certify a full production release or claim that every finding is resolved.

## Live backend baseline

- Supabase project status: `ACTIVE_HEALTHY`; PostgreSQL 17.
- Health checks returned no findings.
- Security checks identified one anonymously executable `SECURITY DEFINER` trigger function, 18 authenticated-callable `SECURITY DEFINER` RPCs, and leaked-password protection disabled.
- Six tables have RLS enabled with no direct policies. These are treated as deny-by-default/server-managed until each table's access model is reviewed; do not add broad policies to silence the advisor.
- One performance warning remains for the chat message read-receipt policy's auth-function evaluation.

## Completed in this increment

### 1. Remove public RPC execution from order identity trigger

The live database exposed `public.enforce_order_identity_immutability()` as an RPC to `anon` and `authenticated`, although it is a trigger function. PostgreSQL triggers do not need API-role EXECUTE grants.

Applied migration `20261222211037_revoke_api_execution_from_order_identity_trigger` and committed the matching migration file:
`supabase/migrations/20261222211037_revoke_api_execution_from_order_identity_trigger.sql`.

**Live verification:** `has_function_privilege` returned false for `anon`, `authenticated`, and `service_role`. This function remains callable by its attached database trigger; direct RPC access is removed.

### 2. Fix offline settings map deserialization crash

Crash telemetry identified a `Map<dynamic, dynamic>` to `Map<String, dynamic>` cast failure in the Settings offline-cache section. The settings screen now normalizes nested maps by stringifying keys and safely falls back to an empty map rather than throwing.

File: `lib/features/profile/presentation/screens/settings_screen.dart`.

### 3. Fix Riverpod ref access during chat widget disposal

Current crash telemetry identified `ref.read(chatServiceProvider)` being called from a computed getter during `dispose()` in both chat inbox and product chat screens. Riverpod invalidates the widget ref during teardown.

Both screens now resolve and cache `ChatService` in `initState`, then use that cached service for subscription cleanup and async work. No provider read is performed by the service getter during disposal.

Files:
- `lib/features/chat/presentation/screens/chat_inbox_screen.dart`
- `lib/features/chat/presentation/screens/product_chat_screen.dart`

## Security-definer function audit

All 18 authenticated-callable `SECURITY DEFINER` functions were reviewed individually. They are intentional user-facing RPCs and enforce caller identity/ownership, seller scope or administrator checks in their function bodies. Examples include: `is_admin` only evaluates the caller's own ID for authenticated roles; admin analytics and role mutation call `is_admin`; seller summaries scope to `auth.uid()` and require a seller profile; order return, fulfillment and settlement functions check buyer/seller/admin ownership; address functions constrain rows to `auth.uid()`; review reporting/replies/helpful toggles require an authenticated caller; and push-token registration/removal scope to the current user. Do not bulk-revoke these grants: it would break intended application workflows. The generic Supabase linter warning remains because it flags all exposed `SECURITY DEFINER` RPCs irrespective of their internal authorization checks.

The six RLS-enabled/no-policy tables include store-subscription event records, push-delivery records, inventory reservations, processed Stripe events and review reports. Their lack of client policies may be intentional. Verify service-role/trigger workflows before changing access.

## Additional fixes applied in this increment

### 4. Public schema object-creation hardening

Live inspection showed both `anon` and `authenticated` could create objects in schema `public`, while several `SECURITY DEFINER` functions use `public` in their search path. Migration `20261222212227_harden_public_schema_and_accept_muday_push_ids` revoked `CREATE` from `PUBLIC`, `anon` and `authenticated`. Verification confirmed `anon=false` and `authenticated=false`; trusted `service_role` retains its existing create capability. This closes an object-shadowing risk without changing table data or application RPC grants.

### 5. Align push-token registration with Muday identifiers

The Flutter FCM client passes the actual platform package identifier. The live registration RPC accepted only legacy `com.hibir.zemen` IDs, despite the Android/iOS app now using `com.mudayshop.app` and debug `.debug`. The same function now accepts both Muday identifiers and retains both legacy identifiers for older installations. Authenticated-only execution remains in place; anonymous execution is false. Migration: `20261222212227_harden_public_schema_and_accept_muday_push_ids`.

### 6. Make review helpful toggles atomic

The previous function read the marker array and then updated the count in a separate statement, allowing concurrent requests to desynchronize the count and marker list. Migration `20261222212339_make_review_helpful_toggle_atomic` now performs the toggle in one row-locked `UPDATE` and reports a missing review cleanly.

### 7. Optimize chat read-receipt RLS

Migration `20261222212407_optimize_chat_message_read_receipt_rls` changed the recipient read-receipt policy to use `(SELECT auth.uid())` in both `USING` and `WITH CHECK`, preserving the recipient-only and read timestamp constraints. Supabase performance advisor no longer reports the auth-initplan warning for this policy.

## Crash telemetry follow-up

- Settings offline-cache map normalization is committed; the unsafe `Map<String, dynamic>` cast is gone.
- Both chat screens cache `ChatService` before disposal. The inbox also caches `AuthService` and no longer calls `ref.read(authServiceProvider)` after asynchronous waits.
- Product detail now caches the recently-viewed notifier before the product fetch completes and checks `mounted` before updating it.
- Notification notifier async entry points now guard provider disposal and verify the active user before using its `Ref` or updating state after awaits.
- The historical hero/seasonal banner fatal clusters are present in older Android build telemetry; the current source already checks `mounted` before post-fetch `setState`. Do not treat old-version event counts as proof of recurrence after a new build.
- Flutter Web telemetry is from the legacy Flutter browser build. Next.js is now the sole planned browser storefront, so do not expand Flutter Web feature work; investigate only if those errors continue after the Next.js cutover.

## Updated remaining items

- Leaked-password protection is plan-limited on the current Supabase tier and is explicitly deferred; no upgrade or plan change is requested.
- The 18 intended authenticated `SECURITY DEFINER` RPCs remain flagged by the generic linter; their authorization checks were reviewed, and the grants are retained intentionally.
- Verify app-level behavior and Flutter analyzer/tests locally; no local Flutter SDK/runtime was available through this remote repository workflow.


## Manual action required

In Supabase Dashboard for the existing project:

1. Open **Authentication → Settings** (password/security section).
2. Enable **Leaked password protection**.
3. Save the setting.

This checks new/changed passwords against known compromised-password data. Do not change password requirements or redirect URLs as part of this step.

## Verification limitations

- Live database privilege revocation was applied and verified.
- GitHub branch files were fetched again after commits to confirm the code changes are present.
- Flutter analyzer/tests and Next.js typecheck/build have not been run in this remote-only workflow. They must be run in a local checkout or CI environment before release.
- Crash telemetry counts are event counts, not unique affected users. Confirm post-release recurrence using new versioned telemetry rather than assuming these fixes eliminate all historical events.

## Phase 1 completion gates

- [x] Review all 18 authenticated-callable `SECURITY DEFINER` functions and retain only the intended authenticated RPC grants.
- [x] Revoke `CREATE` on `public` from API roles and verify the effective privileges.
- [x] Align live push-token registration with the new Muday package identifiers while preserving legacy IDs.
- [x] Make helpful-vote toggling atomic.
- [x] Optimize the chat read-receipt RLS policy and verify the advisor warning is cleared.
- [x] Patch the inspected Flutter async-disposal crash paths in chat, product detail and notifications.
- [ ] Run Flutter analyzer, targeted tests and full test suite in a local environment; verify Next.js build/typecheck as part of the browser storefront release track.
- [ ] After a new native build is installed by testers, inspect fresh crash telemetry to confirm whether the historical banner and notification clusters recur.

Phase 1 remains in progress until the local test gate and post-build verification can be completed. Do not start a new feature phase before those checks.
