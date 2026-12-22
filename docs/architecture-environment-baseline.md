# Muday project architecture and environment baseline

**Audit date:** 2026-12-22  
**Scope:** repository and configuration documentation review for Phase 0. This document does not certify live deployments or runtime behavior.

## Canonical repositories and working branch

| Responsibility | Repository | Branch / intended host |
|---|---|---|
| Flutter application and shared backend assets | `SamMDash/muday` | Work directly on `feat/ethiopian-luxe` |
| Next.js commerce web application | `SamMDash/muday`, `apps/web` | Intended app origin: `https://app.mudayshop.com` |
| Astro marketing website | `SamMDash/muday-website` | `main`; intended origin: `https://mudayshop.com` |
| Backend platform | Existing Supabase project `rqyudnsguyrelbgznaot` | Preserve existing project, users, data, policies and deployed functions |

No changes in this phase should be made to the `main` branch, the marketing website repository, production Supabase settings, or Vercel domain assignments unless separately approved.

## Current architecture observed in source

### Flutter application
The root repository contains the Flutter application, Android and iOS native projects, shared Dart code, tests, integration tests, and platform configuration. The app uses Supabase, Riverpod, GoRouter, Cloudinary, Firebase Messaging, and in-app purchase dependencies. The root `.env.example` declares the new Muday identifiers:

- Android release: `com.mudayshop.app`
- Android debug: `com.mudayshop.app.debug`
- iOS: `com.mudayshop.app`

The root `pubspec.yaml` still declares the package name `zemen`. This is a Dart package name, not the Android application ID or iOS bundle ID; it should be changed only after checking all imports, generated files, CI scripts and tooling that may rely on it.

### Next.js commerce application
`apps/web` is a Next.js 15 application with buyer, seller and admin route groups, Supabase SSR/client helpers, checkout validation, and its own environment example. Its environment template distinguishes public Supabase configuration from server-only service-role and Stripe secrets. Product-payment flags and actual settlement readiness must remain independently verified; do not enable product card payments as part of architecture cleanup.

### Astro marketing website
The separate website repository is an Astro 7 static site configured with canonical site URL `https://mudayshop.com`. It contains marketing, seller, trust, legal, Ethiopian clothing and jewelry content. Keep its deployment and release lifecycle separate from the commerce application.

## Architecture decision required before web implementation

The repository currently contains both a Flutter Web target and a Next.js commerce website. The available source confirms both exist, but does not establish whether Flutter Web is actively deployed, is a legacy storefront, or is intended as a separate experience.

**Proposed default:** Flutter is the native iOS/Android application; Next.js is the browser commerce storefront at `app.mudayshop.com`; Astro is the public marketing website at `mudayshop.com`. Flutter Web should not receive duplicate storefront feature work until its intended production role is confirmed.

## Configuration and documentation inconsistencies found

1. `docs/muday-identity-reset.md` describes the new Muday native identifiers and the retained Supabase project.
2. `docs/SUPABASE_SETUP_GUIDE.md` still contains legacy `com.hibir.zemen` identifiers and old Google OAuth client IDs in its examples. Its platform setup and build commands therefore conflict with the identity-reset document and root `.env.example`.
3. `docs/stage10-release-readiness.md` also contains an older iOS bundle identifier reference. Release documentation must be reconciled with the actual Xcode project, Android Gradle configuration, signing setup and store records before any release.
4. Root `README.md` still uses the old Zemen logo reference and describes Stripe as the general payment integration without explaining that product card payments are intentionally disabled pending settlement readiness.
5. Root `pubspec.yaml` still uses `name: zemen`, while other root configuration is branded Muday.
6. `apps/web/package.json` defines `lint: next lint`; this command must be checked against the installed Next.js version before treating it as a valid quality gate.
7. The verification workflow is manual-only by design. GitHub Actions execution is not assumed available; manual local verification remains necessary if Actions quota is exhausted.

These are documentation/configuration drift indicators, not proof that the live app is using the old credentials. Do not copy legacy IDs into live provider settings or delete/rotate OAuth clients based on documentation alone.

## Phase 0 completion checklist

- [x] Confirm the app repository, default branch, working branch and current working commit.
- [x] Confirm the separate Astro marketing repository and its canonical site URL.
- [x] Inventory Flutter, Next.js, Astro and Supabase responsibilities from repository structure and configuration.
- [x] Identify conflicting identity, payment and deployment documentation.
- [ ] Confirm the production role of Flutter Web.
- [ ] Verify native application identifiers against Android Gradle, iOS Xcode project, OAuth provider configuration and store product records.
- [ ] Reconcile stale setup/release documentation without exposing or changing secrets.
- [ ] Record a verified environment matrix for local, preview, staging and production deployments.

## Safety rules for subsequent phases

- Keep work directly on `feat/ethiopian-luxe` as requested.
- Never force-push, rewrite branch history, or merge the heavily diverged branch into `main` as a shortcut.
- Never commit real `.env` files, service-role keys, signing material, OAuth client secrets, or payment secrets.
- Keep membership billing (Apple/Google store billing) separate from physical-goods checkout.
- Keep product card payments disabled until merchant eligibility, seller settlement, refunds, disputes, reconciliation and webhook idempotency are verified end-to-end.
- Review database migrations and RLS changes before applying them to the existing production Supabase project.
- A passing static build is not a substitute for real-device, browser, provider sandbox and production-readiness testing.
