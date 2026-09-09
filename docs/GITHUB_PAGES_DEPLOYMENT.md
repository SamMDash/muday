# GitHub Pages deployment

The **Build and Release App** workflow builds and deploys the Flutter web app
when a `v*.*.*` tag is pushed, or when it is run manually with **Build and
Deploy Web Application** selected. It uses GitHub Pages' artifact deployment
flow, so it does not create or overwrite a `gh-pages` branch.

Before the first deployment, open the repository's **Settings → Pages** and
select **GitHub Actions** as the build and deployment source. The deployed URL
is shown in the `deploy-web` job and on the workflow summary.

## Repository Pages (default)

For this repository, the default base path is `/zemen-flutter/`, so the app is
published at:

`https://sammdash.github.io/zemen-flutter/`

No manual input is needed when creating a release tag. For manual runs, leave
the default base path unchanged unless the site is hosted elsewhere.

## Custom domain

When the Pages site uses a custom domain such as `https://zemen.com`, run the
workflow manually with:

- **Base path:** `/`
- **Public web-app URL:** `https://zemen.com/`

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
