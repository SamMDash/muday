# MUDAY Firebase Cloud Messaging setup

Firebase is used only for native remote-push transport. Supabase remains authoritative for authentication, profiles, notification history, notification preferences, device-token ownership and delivery tracking. Firebase Authentication, Firestore, Analytics and Storage are not used by this push integration.

## Firebase project

- Project name: `Muday`
- Project ID: `muday-shop`
- Project number / Messaging Sender ID: `288189673228`
- Environment: Production
- Storage bucket: `muday-shop.firebasestorage.app`

## Registered Firebase apps

All three native apps and the Web app are registered in the `muday-shop` project.

| Platform | Application ID / Bundle ID | Firebase App ID |
|---|---|---|
| Android release | `com.mudayshop.app` | `1:288189673228:android:4a03edbb24b7b06b5ae329` |
| Android debug | `com.mudayshop.app.debug` | `1:288189673228:android:8ff83b7fc44c8d255ae329` |
| iOS | `com.mudayshop.app` | `1:288189673228:ios:27debad40d55eac45ae329` |
| Web | `Muday Web` | `1:288189673228:web:12dba6d153a458485ae329` |

The Android release and debug registrations share the Android Firebase API key. The iOS app has its own iOS API key. The Web app has a separate Web API key. These are public client configuration values, not private credentials.

## Flutter client configuration

Set these values as GitLab CI/CD variables and in the local `.env` file for native Flutter builds:

| Variable | Value |
|---|---|
| `FIREBASE_PROJECT_ID` | `muday-shop` |
| `FIREBASE_MESSAGING_SENDER_ID` | `288189673228` |
| `FIREBASE_ANDROID_API_KEY` | Android API key from the Android Firebase app configuration |
| `FIREBASE_ANDROID_RELEASE_APP_ID` | `1:288189673228:android:4a03edbb24b7b06b5ae329` |
| `FIREBASE_ANDROID_DEBUG_APP_ID` | `1:288189673228:android:8ff83b7fc44c8d255ae329` |
| `FIREBASE_IOS_API_KEY` | iOS API key from `GoogleService-Info.plist` |
| `FIREBASE_IOS_APP_ID` | `1:288189673228:ios:27debad40d55eac45ae329` |

The Android and iOS API key values are maintained in the project's protected configuration store; do not copy service-account credentials into client configuration. Android debug and release select their matching Firebase app IDs automatically. The native FCM service reads these values from `.env` or compile-time Dart defines. If the required values are absent, native FCM remains disabled while Supabase in-app notifications continue working.

The Web Firebase app is registered, but the current Flutter FCM service explicitly skips Web (`kIsWeb`). Web push is not enabled by this setup and no VAPID key is currently required.

## Firebase Cloud Messaging and iOS

Firebase Cloud Messaging API (HTTP v1) is enabled for `muday-shop`. The legacy Cloud Messaging API remains disabled; do not enable it.

For iOS remote push, an Apple Developer account and APNs authentication key are still required:
1. Create an APNs authentication key in the Apple Developer account.
2. Upload the `.p8` key, Key ID and Team ID under Firebase Project settings → Cloud Messaging → Apple app configuration.
3. In the iOS Runner target, enable Push Notifications and Background Modes → Remote notifications.
4. Test on a real iOS device after signing and provisioning are configured.

## Server-side FCM credentials

A Firebase service-account JSON key has been generated for the `muday-shop` project. Store the complete JSON only as this Supabase Edge Function secret:

- `FCM_SERVICE_ACCOUNT_JSON`

Also configure these Supabase Edge Function secrets:

- `FCM_PROJECT_ID` = `muday-shop`
- `PUSH_DISPATCH_SECRET` = a long random secret

The service account's `project_id` must be exactly `muday-shop`. Grant the service account only the permissions required to send Firebase Cloud Messaging messages. Never commit the JSON, put it in Vercel client variables, or paste it into chat.

## Supabase notification webhook

After setting the three Edge Function secrets, configure a Database Webhook in Supabase project `rqyudnsguyrelbgznaot`:

- Table: `public.notifications`
- Events: INSERT only
- Type: HTTP request
- Method: POST
- Function URL: `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification`
- Header: `x-push-dispatch-secret: <the same PUSH_DISPATCH_SECRET>`
- Payload: the default database webhook row payload (the inserted row must be under `record`).

The Edge Function rejects requests without the dispatch secret, validates the Firebase project ID against the service account, honors per-user notification preferences, uses the atomic delivery-claim RPC, records delivery outcomes and removes invalid FCM tokens. The webhook itself must still be created and tested; adding the Edge Function secrets alone does not create it.

## Token lifecycle

Flutter requests notification permission when device push registration is initiated. Device tokens are registered through authenticated Supabase RPCs, not direct table writes. Tokens are refreshed automatically, and the current device token is removed before normal or global sign-out while the user's session is still valid.
