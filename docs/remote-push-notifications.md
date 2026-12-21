# Remote push notifications (Muday Firebase reset)

The Flutter client reads Firebase public app configuration from `.env` or Dart defines. Native FCM remains disabled until valid values for the new Firebase project are supplied. Supabase in-app notifications continue to work independently.

## New Firebase project

Register these native apps in a new Firebase project:

- Android release: `com.mudayshop.app`
- Android debug: `com.mudayshop.app.debug`
- iOS: `com.mudayshop.app`

Enable Firebase Cloud Messaging (HTTP v1). For iOS, upload an APNs authentication key to the new Firebase project's iOS app configuration and enable Push Notifications plus Background Modes → Remote notifications in the Apple provisioning profile.

Set these public client values as GitLab CI/CD variables and local `.env` values: `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_ANDROID_API_KEY`, `FIREBASE_ANDROID_RELEASE_APP_ID`, `FIREBASE_ANDROID_DEBUG_APP_ID`, `FIREBASE_IOS_API_KEY`, and `FIREBASE_IOS_APP_ID`.

Create a Firebase service account with Firebase Cloud Messaging send permission. Store its full JSON only as the existing Supabase Edge Function secret `FCM_SERVICE_ACCOUNT_JSON`. Set the Edge Function secret `FCM_PROJECT_ID` to the new Firebase project ID. Do not put service-account JSON or private keys in the Flutter app or Git repository.

## Supabase delivery

The existing Supabase project is retained. Device tokens continue to be stored in `public.device_push_tokens`; the new migration `20261219000000_allow_muday_app_identifiers.sql` adds the new package identifiers without removing legacy identifiers. Deploy that migration before distributing the new app.

Keep the existing Database Webhook on INSERT to `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification`, POSTing to `public.notifications` with the `x-push-dispatch-secret` header. Keep the existing `PUSH_DISPATCH_SECRET`, `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` secrets. Deploy the updated `send-push-notification` Edge Function after configuring the new Firebase service account and project ID.

## Validation

Test FCM token registration, token refresh, foreground/background delivery, notification taps, sign-out token removal and expired-token cleanup on physical Android and iOS devices. Do not treat FCM as live until both platforms are tested against the new Firebase project.
