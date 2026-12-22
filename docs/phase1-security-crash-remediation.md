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

## Remaining findings — do not bulk-revoke

The 18 authenticated-callable `SECURITY DEFINER` functions must be reviewed individually. Some are intended user-facing RPCs with explicit `auth.uid()`, ownership, seller-role or administrator checks; revoking them wholesale could break checkout, returns, messaging, reviews, seller workflows or admin operations. Review each function body and its actual callers before changing grants or security mode.

The six RLS-enabled/no-policy tables include store-subscription event records, push-delivery records, inventory reservations, processed Stripe events and review reports. Their lack of client policies may be intentional. Verify service-role/trigger workflows before changing access.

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

## Next work in Phase 1

Continue the per-function audit of authenticated-callable `SECURITY DEFINER` RPCs, then address the remaining auth setting and relevant crash clusters. Do not start a new feature phase until the security and crash-remediation scope is verified.
