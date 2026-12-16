# MUDAY Firebase Cloud Messaging setup

Firebase is used only for native remote-push transport. Supabase remains the backend for authentication, profiles, notification history, notification preferences, device-token ownership and delivery tracking. No Firebase Auth, Firestore, Analytics or Storage is used.

## Firebase project

- Project name: `muday`
- Project ID: `muday-shop`
- Project number / Messaging Sender ID: `288189673228`
- Environment: Production

## Register the native apps

In Firebase Console → Project settings → General → Your apps, add these three apps to the existing `muday-shop` project:

| Platform | Application ID / Bundle ID |
|---|---|
| Android release | `com.hibir.zemen` |
| Android debug | `com.hibir.zemen.debug` |
| iOS | `com.hibir.zemen` |

Copy each generated Firebase App ID. Also copy the Web API Key shown in Project settings → General. These values are client configuration identifiers, not service-account credentials.

## Flutter compile-time configuration

Pass the following Dart defines to native Flutter builds. Do not add the service-account JSON to the app.

- `MUDAY_FIREBASE_API_KEY`: Project Web API Key.
- `MUDAY_FIREBASE_ANDROID_APP_ID`: Android release app's Firebase App ID.
- `MUDAY_FIREBASE_ANDROID_DEBUG_APP_ID`: Android debug app's Firebase App ID.
- `MUDAY_FIREBASE_IOS_APP_ID`: iOS app's Firebase App ID.

The project ID and sender ID are already configured in the FCM service. The iOS bundle ID is `com.hibir.zemen`. Build release and debug with the matching app registrations; FCM is intentionally skipped when configuration is absent, so the app still starts and Supabase Realtime notifications continue working.

## Firebase Cloud Messaging and iOS

1. In Firebase Console → Messaging, ensure Firebase Cloud Messaging API (HTTP v1) is enabled for `muday-shop`.
2. For iOS, create an APNs authentication key in the Apple Developer account and upload the `.p8` key, Key ID and Team ID under Firebase Project settings → Cloud Messaging → Apple app configuration.
3. In the iOS Runner target, enable the Push Notifications capability and Background Modes → Remote notifications. The app's Info.plist already declares the remote-notification background mode.

## Server-side FCM credentials

Create a dedicated service account in Google Cloud IAM for this Firebase project and grant the least-privilege role that permits Firebase Cloud Messaging sends (Firebase Cloud Messaging API Admin). Generate a JSON key.

Store the complete JSON only as a Supabase Edge Function secret named:

- `FCM_SERVICE_ACCOUNT_JSON`

Its `project_id` must be exactly `muday-shop`. Never commit this JSON, place it in Vercel client variables, or paste it into chat.

Also set a long random secret as the Supabase Edge Function secret:

- `PUSH_DISPATCH_SECRET`

The database webhook must send the same value in the `x-push-dispatch-secret` header. Keep this value private.

## Supabase notification webhook

After setting the two Edge Function secrets, create a Database Webhook in the Supabase project `rqyudnsguyrelbgznaot`:

- Table: `public.notifications`
- Events: INSERT only
- Type: HTTP request
- Method: POST
- Function URL: `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification`
- Header: `x-push-dispatch-secret: <the same PUSH_DISPATCH_SECRET>`
- Payload: the default database webhook row payload (the inserted row must be under `record`).

The Edge Function rejects requests without the secret, validates the project ID, honors per-user notification preferences, uses the atomic delivery-claim RPC, records delivery outcomes, and removes invalid FCM tokens.

## Token lifecycle

Flutter requests notification permission only when the user has enabled push notifications. Device tokens are registered through authenticated Supabase RPCs, not direct table writes. Tokens are refreshed automatically, and the current device token is removed before normal or global sign-out while the user's session is still valid.
