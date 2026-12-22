# Muday project architecture and environment baseline

**Audit date:** 2026-12-23  
**Scope:** repository and configuration review for Phase 0. This document does not certify live provider dashboards or production deployments.

## Canonical repositories and architecture

| Responsibility | Repository | Branch / canonical host |
|---|---|---|
| Flutter native application and shared backend assets | `SamMDash/muday` | `feat/ethiopian-luxe`; Android and iOS only |
| Next.js browser commerce storefront | `SamMDash/muday`, `apps/web` | `https://app.mudayshop.com` |
| Astro marketing website | `SamMDash/muday-website` | `main`; `https://mudayshop.com` |
| Backend platform | Existing Supabase project `rqyudnsguyrelbgznaot` | Preserve project, users, data, policies and deployed functions |

**Architecture decision confirmed:** Next.js owns the entire browser storefront. Flutter is reserved for Android and iOS; Flutter Web must not receive duplicate storefront feature work. Astro remains the public marketing site. The app repository is changed directly on `feat/ethiopian-luxe`; no PR is part of this workflow.

No changes in this phase should be made to the `main` branch, the marketing website repository, production Supabase settings, or Vercel domain assignments unless separately approved.

## Source-verified application identities

The root `.env.example` declares:
- Android release: `com.mudayshop.app`
- Android debug: `com.mudayshop.app.debug`
- iOS: `com.mudayshop.app`

The Android main manifest and Gradle configuration and the iOS Runner configuration were inspected. The native identifiers match those values in source. iOS registers the `muday://` URL scheme; Android registers `muday://auth` and `muday://product`.

The Android manifest also contains HTTPS product-link handlers for `muday.com`. This is not the confirmed canonical Muday domain. Do not silently change this association until the intended share-link host and its Android App Links verification file are confirmed. The repository tree currently has no `assetlinks.json` or Apple association file, so verified HTTPS app-link association is not established by source inspection.

The root `pubspec.yaml` still declares `name: zemen`. This is a Dart package name, not the Android application ID or iOS bundle ID. Do not rename it without checking imports, generated files, CI scripts and tooling.

## Application responsibilities

### Flutter native app
The root repository contains the Flutter application, Android and iOS projects, Dart code, tests and integration tests. Dependencies include Supabase, Riverpod, GoRouter, Cloudinary, Firebase Messaging, Sentry and in-app purchases.

### Next.js commerce storefront
`apps/web` is a Next.js 15 application with buyer, seller and admin routes, Supabase SSR/client helpers and checkout validation. Supabase publishable credentials are public; service-role and Stripe secrets are server-only. Physical-product card payments must remain disabled until seller settlement, refunds, disputes, reconciliation and webhook idempotency are proven end-to-end.

The app's metadata, sitemap and robots defaults now use `https://app.mudayshop.com`. `NEXT_PUBLIC_SITE_URL` must still be set per Vercel environment:
- Production: `https://app.mudayshop.com`
- Preview: the exact preview deployment URL if canonical metadata should point to that preview
- Local: `http://localhost:3000`

### Astro marketing website
The separate website repository is an Astro 7 static site configured with canonical site URL `https://mudayshop.com`. Keep its deployment and release lifecycle separate from the commerce application.

## Supabase and provider configuration

The existing Supabase project is intentionally retained. Source documentation specifies the project callback:
`https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`

The source repository does not expose provider dashboard state. The new Google OAuth client IDs, authorized origins, Supabase redirect allow-list, Apple Sign-In configuration, Firebase app registrations/APNs and store product identities must be checked in their respective provider consoles before production release. Do not paste secrets into Git or this document.

## Payment boundaries

- Membership subscription billing uses Apple StoreKit / Google Play Billing and server-side verification.
- Physical-goods checkout is a separate payment capability.
- The Telebirr webhook is intentionally disabled pending signature verification, amount/currency binding, idempotency and reconciliation.
- Do not enable card or Telebirr product payments during architecture cleanup.

## Phase 0 checklist

- [x] Confirm app repository, working branch and branch head.
- [x] Confirm Astro marketing repository and canonical site.
- [x] Confirm Next.js is the only browser storefront; Flutter is native Android/iOS.
- [x] Inspect native Android/iOS package identifiers and URL schemes in source.
- [x] Align Next.js metadata, sitemap and robots fallback origins with `app.mudayshop.com`.
- [x] Reconcile legacy OAuth/package references in the setup and release documentation.
- [ ] Confirm provider dashboard values (Google OAuth, Supabase redirect allow-list, Firebase/APNs, Apple/Google store identities).
- [ ] Confirm Vercel Production and Preview environment variables and domain assignment.
- [ ] Confirm product-share HTTPS domain and publish Android/iOS association files if HTTPS app links are required.
- [ ] Run local Next.js typecheck, lint/build and Flutter static analysis/tests in a local environment.

## Manual verification still required

The following checks cannot be truthfully certified from repository files alone:
1. In Vercel, open the Muday Next.js project and confirm Production domain `app.mudayshop.com`, then set `NEXT_PUBLIC_SITE_URL=https://app.mudayshop.com` in Production. Keep Preview values separate. Do not change the Astro site's `mudayshop.com` assignment.
2. In Supabase Auth settings, confirm the existing project callback and the allowed redirect `https://app.mudayshop.com/auth/callback`; retain the native `muday://auth` redirect if native OAuth is enabled.
3. In Google Cloud, confirm the new Web OAuth client and native Android/iOS client registrations match the package/bundle IDs and actual signing fingerprints.
4. Confirm Firebase Android/iOS app registrations and APNs credentials match the same native IDs.
5. Confirm App Store Connect and Play Console app records/product IDs before any store release or billing changes.

No manual changes are needed to proceed with code-level auditing; provider-console checks can be done before a production release.

## Safety rules for subsequent phases

- Keep all app-repository work directly on `feat/ethiopian-luxe`.
- Never force-push, rewrite branch history, or merge the heavily diverged branch into `main` as a shortcut.
- Never commit real `.env` files, service-role keys, signing material, OAuth client secrets or payment secrets.
- Keep membership billing separate from physical-goods checkout.
- Review database migrations and RLS changes before applying them to the existing Supabase project.
- A passing static build is not a substitute for real-device, browser, provider sandbox and production-readiness testing.
