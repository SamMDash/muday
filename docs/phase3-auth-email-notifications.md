# Phase 3 — Authentication, Email and Notifications

Status: implementation complete; production release validation remains gated on hosted provider configuration and end-to-end testing. Work is on `feat/ethiopian-luxe`; `main` remains untouched.

## Scope

- Harden email/password, Google and Apple authentication across Flutter Android/iOS and the browser app.
- Complete signup confirmation, password recovery, verified email changes and reauthentication.
- Make native and web callback URLs consistent with `app.mudayshop.com`.
- Harden FCM token lifecycle, notification preferences, account isolation, and server-side push delivery.
- Verify notification delivery and auth flows in CI and provider sandboxes before release.

## Implemented in this phase

### Authentication

- Added an explicit `isPasswordRecovery` auth-state flag so recovery sessions are distinguishable from ordinary sign-ins.
- Handle Supabase's `passwordRecovery` auth event and route the user to the password-reset screen before normal protected-route redirects.
- The reset screen now waits for the recovery session/profile to hydrate instead of incorrectly telling the user to sign in.
- Added AuthService APIs for verified email-change requests and Supabase reauthentication nonces; the native profile editor now requests a six-digit code before changing the address. Email confirmation redirects to the canonical web origin or the native `muday://auth` callback.
- Auth state now refreshes on Supabase `userUpdated` events and cancels its stream subscription/initial-session timer when disposed. Local-only logout also attempts to detach the current push token before clearing the session.
- Profile email edits now go through `auth.updateUser`, not a direct `profiles.email` write. The live database already has an `auth.users` update trigger that synchronizes the confirmed email into `profiles`.
- Replaced manually generated OAuth URLs opened in a second browser tab with Supabase-managed OAuth flows. Android Apple OAuth now returns to `muday://auth`.
- Signup confirmation and resend redirects now select the web origin for browser builds and `muday://auth` for native builds. Removed the redundant second confirmation-email send immediately after signup.
- Added canonical production web callback URLs and the scoped `https://muday-*-muday.vercel.app/**` preview pattern to the repository's local Supabase Auth redirect allowlist. The same entries still need to be checked/updated in the hosted Supabase Auth URL Configuration.
- Added `apps/web/lib/site-origin.ts`: Production uses `https://app.mudayshop.com`; preview deployments use Vercel's deployment-specific `VERCEL_URL`; local development defaults to `http://localhost:3000`.

### Next.js storefront authentication

- The Next.js storefront uses server-side Supabase clients and a PKCE `/auth/callback` route; return destinations are restricted to same-site paths.
- OAuth, signup, recovery and email-change callbacks now use the trusted `getSiteOrigin()` resolver instead of request `Origin`/Host values. It uses `NEXT_PUBLIC_SITE_URL` when configured, the custom app domain in Production, and Vercel's deployment URL in Preview. The PKCE callback pins success and error redirects to that resolved origin, preventing Host-header-controlled redirects.
- Password-reset responses are intentionally generic to prevent account enumeration.
- Added a two-step email-change flow in both the Next.js account settings and Flutter profile editor: send a reauthentication code to the current email, then submit the code with the new address; Supabase sends the confirmation links and the callback returns to account settings.
- Signup confirmation can be resent from the Next.js registration screen without putting the email address in the URL. Web and native signup, resend, password-reset and login responses are now generic to avoid account enumeration; native auth logs no longer print email addresses, full Supabase user/session responses or raw signup errors.
- Added a Node security test suite for the web authentication paths, including callback-origin and nested-form regression checks, plus Flutter regression coverage for native account-enumeration protections and executable unit tests for notification category preferences.
- Verified the actual Vercel project serving `app.mudayshop.com` and configured `NEXT_PUBLIC_SUPABASE_URL` plus `NEXT_PUBLIC_SUPABASE_ANON_KEY` for Production and Preview, and `NEXT_PUBLIC_SITE_URL=https://app.mudayshop.com` for Production. The publishable key is public by design; no service-role key was exposed.

### Notifications and app links

- Removed invalid `mounted` references from `NotificationService`; lifecycle checks remain in the StateNotifier.
- Android custom callback uses `muday://auth`; Android HTTPS app-link hosts now use `app.mudayshop.com` rather than the legacy `muday.com`.
- iOS Associated Domains already targets `applinks:app.mudayshop.com`.
- FCM dispatcher now accepts the Muday release/debug application identifiers while retaining legacy identifiers during transition.
- Local realtime notification banners now respect the same per-category settings as remote push (orders, promotions, restock, security and messages).
- FCM token refresh registration is best-effort and checks the signed-in user again after asynchronous package lookup; token cleanup similarly verifies the account has not changed.
- Push delivery failure writes are checked rather than silently ignored. The live `claim_push_delivery` RPC now permits bounded retries for failed deliveries with exponential backoff, and reclaims stale `sending` claims after ten minutes (maximum five attempts). A Supabase Cron worker runs every minute, selects only eligible failed/stale deliveries from the last seven days, uses a five-minute dispatch lease to prevent repeated queueing, and dispatches at most 100 notifications per run. A daily maintenance job prunes only these two jobs' cron run history older than seven days. A separate `last_attempt_at` timestamp tracks retry timing without rewriting the original delivery `created_at`. Expired-token cleanup preserves its failed-delivery audit row by setting the device-token foreign key to NULL instead of cascading the record away.
- Deployed `send-push-notification` Edge Function version 20. It keeps JWT verification disabled only because the database webhook authenticates with the dedicated dispatch secret; request validation and constant-time secret comparison remain in place. The FCM project defaults to the project ID inside the service-account credential unless an explicit matching `FCM_PROJECT_ID` is configured.
- Live Supabase already contains the device-token registry, delivery ledger, atomic claim RPC, and an INSERT trigger that dispatches notifications to the Edge Function. The retry policy is deployed in migration `20261223044926_retry_stale_push_delivery_claims`; audit retention is deployed in `20261223045213_preserve_push_delivery_audit_on_token_removal`, and retry timing in `20261223050050_track_push_delivery_attempt_time`, the scheduled worker in `20261223050758_schedule_push_delivery_retries`, and seven-day cron history retention in `20261223051139_prune_push_retry_cron_history`. `claim_push_delivery` remains executable only by `service_role`. The trigger uses the Vault secret `muday_push_dispatch_secret`; secret values were not read or exposed. RLS isolates notifications/tokens by `auth.uid()`, the delivery ledger is inaccessible to anon/authenticated roles, and push claim is service-role-only.
- Current live registry has three legacy `com.hibir.zemen` Android tokens and no Muday release/debug tokens. Two push deliveries were recorded as sent in the last 30 days. A manual invocation of the retry worker returned zero dispatches because there are currently no failed or stale delivery rows. New-device delivery still needs real Muday Firebase configuration and test devices.

## Release and configuration gates still open

1. **Hosted Supabase Auth and email delivery:** add/confirm `https://app.mudayshop.com`, `https://app.mudayshop.com/reset-password`, `https://app.mudayshop.com/auth/callback`, and `muday://auth` in the hosted project's Auth URL Configuration. Updating `supabase/config.toml` alone does not change hosted Dashboard settings. Configure production SMTP (Resend or equivalent), verify the confirmation/recovery/reauthentication templates and test delivery/rate limits; local templates do not automatically update hosted Auth templates.
2. **OAuth provider configuration:** verify the hosted Supabase Google and Apple providers, their exact client IDs/Services ID, authorized callback URLs, and Apple signing credentials. Vercel Production now has the canonical site origin; Preview uses `VERCEL_URL`, so the hosted Supabase Auth redirect allowlist must permit the scoped `https://muday-*-muday.vercel.app/**` pattern.
3. **Android App Links:** publish `/.well-known/assetlinks.json` on `app.mudayshop.com` with the correct package name and release signing-certificate SHA-256 fingerprint. The manifest's `autoVerify` entry is not proof of domain verification.
4. **Firebase/APNs:** Firebase configuration files are intentionally not committed. Confirm the CI secrets/build variables for `FIREBASE_PROJECT_ID`, Android app IDs/API keys, iOS app ID/API key, and the APNs configuration. Confirm the server's `FCM_SERVICE_ACCOUNT_JSON` project matches the client Firebase project. Do not infer this from the old Zemen project identifier.
5. **FCM end-to-end:** Android FCM delivery was previously verified on a physical Android device (see Stage 8), but repeat the test with the current Muday release/debug package identifiers and current Firebase project. iOS still requires APNs setup and physical-device testing. Verify foreground, background, terminated-state, opt-out, pause-all, expired-token cleanup, duplicate webhook delivery and cross-account isolation.
6. **Auth end-to-end:** verify email signup, resend, recovery on web and native app, email-change reauthentication and confirmation on both inboxes, reauthentication-required password updates, Google sign-in, Apple sign-in, account switching and logout.
7. **Vercel deployment:** the latest confirmed `READY` Preview for `feat/ethiopian-luxe` is commit `cbbb7aa81eef600ec7e99ccb187f7be8270b9825`, URL `https://muday-9w4dz1bgd-muday.vercel.app`, with branch alias `https://muday-git-feat-ethiopian-luxe-muday.vercel.app`. The normal Git-triggered deployment path remains blocked by Vercel team/commit-author permission configuration. The production custom domain remains on the last known `READY` Production deployment from commit `68cbd3b0`; this preview has not been promoted.
8. **Automated verification:** the manual `Verify MUDAY` workflow now runs the Flutter test suite, the Next.js `test:security` suite (checkout plus auth), typecheck and production build, and backend security/integration checks. Trigger it when the Actions quota is available. These tests have not been run as part of this change.

## Security notes

- Device push tokens are scoped to `auth.uid()`; clients cannot access the delivery ledger.
- Push dispatch remains server-to-server, and the dispatch secret is not stored in source control.
- The push Edge Function must retain `verify_jwt=false` only while the database webhook's separate high-entropy secret check is enforced.
- Stripe and Telebirr product-payment restrictions from Phase 2 remain unchanged.
