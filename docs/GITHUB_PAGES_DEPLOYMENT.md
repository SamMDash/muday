# GitHub Pages deployment

The Flutter web app is deployed to Vercel. The production app domain is
`https://app.mudayshop.com`; the public marketing website is
`https://mudayshop.com`. Keep OAuth redirects on the app subdomain.

Before the first deployment, open the repository's **Settings → Pages** and
select **GitHub Actions** as the build and deployment source. The deployed URL
is shown in the `deploy-web` job and on the workflow summary.

## Legacy GitHub Pages configuration

For this repository, the default base path is `/zemen-flutter/`, so the app is
published at:

`https://app.mudayshop.com/`

No manual input is needed when creating a release tag. For manual runs, leave
the default base path unchanged unless the site is hosted elsewhere.

## Canonical custom domain

When the Pages site uses a custom domain such as `https://app.mudayshop.com`, run the
workflow manually with:

- **Base path:** `/`
- **Public web-app URL:** `https://app.mudayshop.com/`

Also configure the custom domain in GitHub Pages and add the deployed app URL
to Supabase Auth's allowed redirect URLs. Configure the Google OAuth client
with the URLs required by its Supabase provider setup. OAuth providers reject
unregistered URLs by design.

## Required GitHub Actions secrets

The web build expects the same client-safe configuration already used for the
mobile builds:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`
- `GOOGLE_WEB_CLIENT_ID`
- `CLOUDINARY_CLOUD_NAME`
- `CLOUDINARY_UPLOAD_PRESET`
- `CLOUDINARY_AVATAR_PRESET`

`SUPABASE_ANON_KEY` and the OAuth client ID are public client identifiers; do
not place service-role credentials or OAuth client secrets in the web build.
