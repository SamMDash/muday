# MUDAY

Muday is a cross-platform marketplace focused on Ethiopian fashion, lifestyle and local commerce.

The product is maintained as three coordinated applications backed by the existing Supabase project:

- **Flutter native app** — Android and iOS, with shared Dart features and platform integrations.
- **Next.js commerce web app** — located in `apps/web`; intended for `https://app.mudayshop.com`.
- **Astro marketing website** — maintained separately in [SamMDash/muday-website](https://github.com/SamMDash/muday-website); intended for `https://mudayshop.com`.

## Technology

- Flutter / Dart, Riverpod and GoRouter for native application experiences.
- Next.js, React and TypeScript for browser commerce.
- Astro for the public marketing website.
- Supabase Auth, PostgreSQL, Row-Level Security, Storage and Edge Functions.
- Cloudinary for product and avatar media delivery.
- Firebase Cloud Messaging for push notifications where platform credentials are configured.
- Apple StoreKit and Google Play Billing for buyer membership purchases.

Physical-product card payments remain disabled until merchant eligibility, seller settlement, refund/dispute handling and reconciliation are verified. Do not enable product payments by changing a client-side flag.

## Flutter development

Prerequisites: Flutter SDK compatible with the repository's Dart constraint, Android Studio for Android builds, and macOS with Xcode for iOS builds.

```sh
flutter pub get
flutter analyze
flutter test
```

Run on a connected device:

```sh
flutter run -d <device_id>
```

Build verification artifacts (production signing and provider configuration are separate prerequisites):

```sh
flutter build apk --debug
flutter build web --release
```

## Next.js commerce app

```sh
cd apps/web
npm ci
npm run typecheck
npm run test:checkout
npm run build
```

Copy `apps/web/.env.example` to `.env.local` and configure only required values. Never expose a Supabase service-role key or payment secret through a `NEXT_PUBLIC_` variable.

## Backend and environment setup

The existing Supabase project is intentionally retained. Read these documents before changing provider configuration or applying migrations:

- [Architecture and environment baseline](docs/architecture-environment-baseline.md)
- [Muday identity reset](docs/muday-identity-reset.md)
- [Supabase setup guide](docs/SUPABASE_SETUP_GUIDE.md)
- [Payment architecture and setup](docs/payments/payment-architecture-and-setup.md)
- [Phase 7 platform quality and release readiness](docs/phase7-platform-quality-release.md)
- [Detailed release readiness](docs/stage10-release-readiness.md)

Use `.env.example` and `apps/web/.env.example` as variable-name templates. Real environment files, service-role keys, signing keys, OAuth secrets and payment secrets must never be committed.

## Brand and design

Preserve the Muday gold-and-black identity and Ethiopian Tibeb/pattern assets. Do not remove Ethiopian pattern backgrounds as part of general UI modernization.

## Quality and release safety

- Run Flutter analysis and tests plus the Next.js typecheck, checkout tests and production build for relevant changes.
- Use real-device testing for Android/iOS and real-browser testing for web workflows.
- Verify authentication, membership purchase/restore and webhook behavior in provider sandbox environments.
- Keep production payment activation, Supabase migrations and store releases behind explicit readiness checks.
- The repository verification workflow is manual-dispatch; do not assume a push triggers CI.

The root Flutter package currently retains the Dart package identifier `zemen`. Do not rename it without a dedicated migration of package imports, generated code and tooling.