# MUDAY web deployment

The Flutter application is deployed on Vercel.

## Production domains

- **Flutter application and authentication return URL:** `https://app.mudayshop.com`
- **Public marketing website:** `https://mudayshop.com`

The marketing website is not the OAuth callback destination. Social sign-in must return users to the Flutter application domain.

## Vercel project configuration

Configure the Vercel project connected to `SamMDash/muday`:

- **Framework preset:** Other
- **Build command:** `bash scripts/vercel-build.sh`
- **Output directory:** `build/web`
- **Production domain:** `app.mudayshop.com`

Set these environment variables for the Production environment:

- `SUPABASE_URL` — `https://rqyudnsguyrelbgznaot.supabase.co`
- `SUPABASE_ANON_KEY` — the project's publishable/anon key
- `GOOGLE_WEB_CLIENT_ID` — the Google OAuth web client ID
- `GOOGLE_WEB_ORIGIN` — exactly `https://app.mudayshop.com` (no trailing slash)
- `CLOUDINARY_CLOUD_NAME`
- `CLOUDINARY_UPLOAD_PRESET`
- `CLOUDINARY_AVATAR_PRESET`

Never add a Google OAuth client secret, Supabase secret/service-role key, database password, or other backend secret to Vercel's client-side build variables.

The build script pins the OAuth return origin to `https://app.mudayshop.com` and rejects a different value. It deliberately does not use temporary Vercel preview URLs for production OAuth.

## Google OAuth configuration

In Google Cloud Console, configure the Web OAuth client:

- **Authorized JavaScript origin:** `https://app.mudayshop.com`
- **Authorized redirect URI:** `https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`

In Supabase Dashboard → Authentication:

- **Site URL:** `https://app.mudayshop.com`
- **Additional Redirect URLs:** `https://app.mudayshop.com` and `https://app.mudayshop.com/**`
- Enable the Google provider and use the matching Google Web client ID and client secret.

The Google redirect URI is the Supabase callback URL, not either MUDAY domain.

## Apple Sign In

For web Apple OAuth, configure the Apple Services ID and Supabase Apple provider. The Apple return URL is:

`https://rqyudnsguyrelbgznaot.supabase.co/auth/v1/callback`

The app then returns to `https://app.mudayshop.com`.

## Notes

- Android and iOS package/bundle identifiers and the existing `zemen://auth` native callback scheme are retained for compatibility with existing native installations. These are platform identifiers, not public website domains.
- Cloudinary upload preset names are retained because they identify existing Cloudinary resources; rename them only after creating matching new presets in Cloudinary.
- The marketing website repository is separate: `SamMDash/muday-website`.
