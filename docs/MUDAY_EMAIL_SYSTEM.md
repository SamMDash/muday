# Muday transactional email system

 Muday's authentication emails are composed by Supabase Auth. Resend is the SMTP delivery provider (`mail.mudayshop.com`); SMTP transports the message but does not apply Resend dashboard templates. The authoritative templates for signup confirmation, recovery, invitations, magic links, email changes and reauthentication are therefore the HTML files in `supabase/templates/`.

## Brand direction

- Warm ink: `#211C18`
- Antique gold: `#A9783F`
- Champagne: `#E5CE9B`
- Ivory canvas: `#F7F3EB`
- Porcelain content surface: `#FFFCF7`
- Primary text: `#2B211A`
- Muted text: `#716457`

The design uses a restrained typographic MUDAY wordmark, a gold top rule, warm editorial typography, generous whitespace, high-contrast calls to action and a compact footer. Layout is table-based and styles are inline for broad email-client compatibility.

## Templates included

| Supabase Auth template | Subject |
| --- | --- |
| Confirm signup | Welcome to Muday — confirm your email |
| Reset password | Reset your Muday password |
| Invite user | You're invited to join Muday |
| Magic link | Your secure Muday sign-in link |
| Change email | Confirm your new Muday email address |
| Reauthentication | One-time verification code |
| Password changed notification | Muday security alert: your password was changed |
| Email changed notification | Muday security alert: your email address was changed |

Security notifications for password and email changes are enabled in the local Supabase configuration.

## Apply to the hosted Supabase project

The `content_path` entries in `supabase/config.toml` make these templates available to local Supabase development. For a hosted project, Supabase requires the templates to be applied in **Dashboard → Authentication → Email Templates**, or through the Supabase Management API. Copy the matching HTML file contents into each corresponding template and set the subjects listed above. Enable the password-changed and email-changed security notifications in the project's Auth notification settings.

Do not paste these Supabase templates into Resend's template editor: Supabase uses Go-template variables such as `{{ .ConfirmationURL }}`, while Resend's template editor uses its own variable syntax. The existing Resend dashboard template named `Welcome Email` is a separate resource and is not automatically used by Supabase SMTP.

## SMTP sender

Use the verified Resend sending domain with the sender identity:

`Muday <no-reply@mail.mudayshop.com>`

Keep the Resend API key and SMTP credentials in Supabase's secret/settings store only. Never commit credentials to this repository.

## Verification checklist

1. Send a real signup confirmation to a test inbox and verify the CTA and fallback URL.
2. Test password recovery and confirm the link returns to Muday's password-reset flow.
3. Test invite, magic-link, email-change and reauthentication flows if enabled in the app.
4. Trigger password-changed and email-changed security notifications and verify they arrive.
5. Check Gmail mobile, Gmail web, Apple Mail and Outlook for clipping, contrast, wrapping and button usability.
6. Confirm SPF, DKIM and DMARC alignment for `mail.mudayshop.com`, then monitor Resend delivery, bounce and complaint events.