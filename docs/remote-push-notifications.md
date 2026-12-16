# Remote push notifications (Stage 8)

## Current implementation
- Device tokens are stored in `public.device_push_tokens`, scoped by authenticated Supabase user ID with row-level security.
- `public.device_push_deliveries` and `claim_push_delivery` provide per-notification/per-device idempotency and safe retry after failed sends.
- `send-push-notification` receives a Supabase Database Webhook for INSERT events on `public.notifications`, checks a shared dispatch secret, reads the recipient's notification preferences, and sends through Firebase Cloud Messaging HTTP v1.
- Expired FCM tokens are removed automatically. Push payloads contain only the notification ID and type, not arbitrary notification data.

## Required Firebase setup
1. Create/select the MUDAY Firebase project.
2. Register Android application ID `com.hibir.zemen` and iOS bundle ID (read from Xcode project settings; do not guess).
3. Download the Android `google-services.json` and iOS `GoogleService-Info.plist`. Keep both out of Git and provide them through the secure build environment. The Flutter client cannot obtain device FCM tokens until these native Firebase app registrations exist.
4. Create a Firebase service account with permission to send FCM messages. Store the entire JSON as Supabase Edge Function secret `FCM_SERVICE_ACCOUNT_JSON`.
5. Set Supabase Edge Function secret `PUSH_DISPATCH_SECRET` to a long random value. Set the same value as the Database Webhook header `x-push-dispatch-secret`.
6. Configure the Edge Function secrets `SUPABASE_URL` and `SUPABASE_SERVICE_ROLE_KEY` using the project values (Supabase normally injects these for Edge Functions).
7. Create a Database Webhook for `public.notifications`, event INSERT, POST to `https://rqyudnsguyrelbgznaot.supabase.co/functions/v1/send-push-notification`, with JSON payload and the custom header above.

## Client integration still required
The repository currently has no Firebase native configuration, `firebase_core`, or `firebase_messaging` dependency. After the Firebase project is registered and its native configuration files are supplied, add Firebase initialization, runtime permission requests, FCM token registration/refresh, foreground presentation, and token removal on sign-out or push opt-out. Do not enable a partially configured client or claim remote push is live before that step is tested on physical Android/iOS devices.
