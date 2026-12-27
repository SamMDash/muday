# MUDAY account deletion email setup

The account-deletion confirmation workflow uses the existing Resend account. It does not require a second Resend API key.

## One-time production setup

1. Open Supabase Dashboard for project `rqyudnsguyrelbgznaot`.
2. Go to **Edge Functions → Secrets**.
3. Add a secret with key `RESEND_API_KEY`.
4. Paste the existing Resend API key currently used for Supabase SMTP, then save.

The SMTP password field and Edge Function environment are separate settings. Reuse the same key value; do not create another key just for account deletion.

The sender is `MUDAY <no-reply@mail.mudayshop.com>`. Ensure the `mail.mudayshop.com` sending domain is verified in Resend.

## User flow

- The signed-in user types `DELETE` in Settings to request a confirmation email.
- The account remains active and local data is untouched at this stage.
- The email link expires after 30 minutes and is single-use.
- Opening the link attempts to launch `muday://auth/account-deletion/confirm`. The app presents a final confirmation screen.
- If the app is unavailable, the hosted confirmation page provides a browser POST confirmation button.
- Only successful token confirmation anonymizes order ownership, removes the configured personal data, deletes the Supabase Auth user, clears local data, and signs the user out.

A missing Resend secret returns a configuration error and does not delete the account.
