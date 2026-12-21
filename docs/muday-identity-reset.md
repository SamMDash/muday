# Muday app identity and authentication reset

## New native identities

- Android release: `com.mudayshop.app`
- Android debug: `com.mudayshop.app.debug`
- iOS bundle ID: `com.mudayshop.app`
- Native OAuth callback: `muday://auth`
- Web origin: `https://app.mudayshop.com`

The old Supabase project is intentionally retained. This change does not recreate the database, delete users, alter existing records, or rotate existing Supabase credentials. Legacy package IDs remain accepted by server-side purchase and push-token validation during transition.

## Google Cloud OAuth setup (required before Google Sign-In can work)

Create new OAuth clients in the Google Cloud project intended for Muday. Do not reuse or guess the previous five client IDs.

1. Configure the OAuth consent screen and publish/test-user access as appropriate.
2. Create a **Web application** OAuth client. Add the Supabase callback URI shown below as an authorized redirect URI. Use this client ID as `GOOGLE_WEB_CLIENT_ID` and configure the matching client ID/secret in the existing Supabase project's Google provider settings.
3. Create an **Android** OAuth client for package `com.mudayshop.app` using the SHA-1 fingerprint of the actual release signing keystore. Create another Android client for `com.mudayshop.app.debug` using the debug keystore SHA-1. Android OAuth client IDs are registered by package + signing certificate; the Flutter SDK uses the Web client ID as `serverClientId`.
4. Create an **iOS** OAuth client for bundle ID `com.mudayshop.app`. Set its client ID as `GOOGLE_IOS_CLIENT_ID` and add the matching reversed client ID URL scheme to the iOS app if Google Sign-In's iOS configuration requires it.
5. Use the new Web client ID as `GOOGLE_WEB_CLIENT_ID`. Store the new platform IDs in GitLab CI/CD variables; do not commit client secrets.

Existing Supabase project callback URI:

`https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`

Add `muday://auth` to the Supabase Auth URL Configuration redirect allow list. Keep the existing `zemen://auth` entry temporarily for older installed builds. Set the Site URL to the production web origin and retain any existing valid website callback URLs.

## New Firebase project setup

Create a new Firebase project (do not delete the old project). Register:

- Android release app: `com.mudayshop.app`
- Android debug app: `com.mudayshop.app.debug`
- iOS app: `com.mudayshop.app`

Enable Firebase Cloud Messaging, configure APNs for the iOS app, and create a service account with Firebase Cloud Messaging send permission. Supply its JSON only as the Supabase Edge Function secret `FCM_SERVICE_ACCOUNT_JSON`; set `FCM_PROJECT_ID` to the new Firebase project ID. Configure these public client build variables in GitLab CI/CD and local builds: `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_RELEASE_APP_ID`, `FIREBASE_ANDROID_DEBUG_APP_ID`, `FIREBASE_IOS_API_KEY`, and `FIREBASE_IOS_APP_ID`.

Native FCM stays safely disabled until the new Firebase app values are provided. Supabase in-app notifications continue working. No Firebase service-account JSON or private key belongs in the Flutter app or Git repository.

## GitLab build variables

Keep the existing Supabase URL and publishable key because the existing Supabase project is retained. Update the Google OAuth variables to new values. Add the seven Firebase client configuration variables above to the pipeline and pass them as Dart defines to native builds. Keep release signing variables unchanged unless a new signing key is intentionally being introduced.

## Store and subscription identity

A new Android package ID is a distinct Play Store application identity. It cannot replace the package ID of an already-published Play app. Register the new app in Play Console and configure its subscription products and service-account access. Existing product IDs are deliberately not renamed in this reset; product IDs are store-managed identifiers and changing them would risk breaking existing subscriptions. The backend accepts both old and new package IDs during migration.

For iOS, register the new bundle ID in Apple Developer and App Store Connect, then configure Sign in with Apple, APNs, push capability and provisioning profiles for that ID.

## Validation checklist

- Confirm the release APK reports package `com.mudayshop.app` and debug reports `com.mudayshop.app.debug`.
- Confirm the iOS Runner target bundle ID is `com.mudayshop.app`.
- Confirm each Android OAuth client has the exact matching package and SHA-1.
- Confirm Supabase Google provider uses the new Web client ID and secret.
- Confirm `muday://auth` is allowed by Supabase and returned to the installed app.
- Confirm native FCM initializes only after the new Firebase client IDs and service account are configured.
- Test existing email/password accounts and data against the retained Supabase project before rollout.
