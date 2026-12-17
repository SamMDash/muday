# Stage 5 — Next.js website deployment and buyer workflows

Scope: W1–W6 in the original MUDAY roadmap. This stage covers the Next.js website only; Flutter remains a separate frontend track.

## Current verified baseline

- Vercel Muday2 project: `muday`, linked to `SamMDash/muday`.
- Project framework: Next.js.
- Production branch: `feat/ethiopian-luxe`.
- Latest inspected deployment state: READY.
- Muday2 project aliases include `muday-mudayshop.vercel.app` and the branch alias `muday-git-feat-ethiopian-luxe-mudayshop.vercel.app`.
- No primary-account Vercel project or custom production domain is changed by this stage.
- Root `vercel.json` is empty, so it no longer overrides the Next.js application with the previous Flutter Web build.
- The regular verification workflow is manual-only. Do not run it on each commit; run once after the complete implementation stage and after the user's Actions allowance is available.

## W1 — Deployment and application foundation

- [x] Next.js is the Vercel framework for the Muday2 project.
- [x] Ethiopian Luxe branch is the configured production branch.
- [x] Root Vercel configuration no longer redirects all routes to Flutter Web.
- [x] A successful production deployment has been observed.
- [x] Preview and production project aliases are separate from the primary Vercel project.
- [ ] Confirm the final custom-domain decision before attaching any custom domain.
- [ ] Confirm Supabase Auth redirect allow-list coverage for the production Vercel alias before adding a production `NEXT_PUBLIC_SITE_URL` variable.

## W2 — Authentication and account experience

Implemented routes and workflows:
- Email/password login and registration.
- Google and Apple OAuth initiation from the login page.
- PKCE callback at `/auth/callback`, with internal redirect-path validation.
- Email confirmation after registration.
- Password reset request and authenticated password update.
- Account overview, profile settings, saved addresses and notification preferences.

Changes in this stage:
- Password-reset redirects now prefer the configured canonical site URL, validate the URL protocol, and use the request origin only as a fallback.
- Removed literal escaped newline artifacts from the forgot-password and reset-password page headings.
- Account password changes now require the current password for email/password accounts. Social-only accounts are directed to the email reset flow instead of being allowed to change credentials using only an existing session.
- Seller registration callback URLs now use the configured site URL first and no longer fall back to the unrelated `https://mudayshop.com` domain.
- The default metadata base now uses the verified Muday2 production alias instead of the unassigned `app.mudayshop.com` domain.

Outstanding:
- [ ] Exercise Google and Apple OAuth against the live Supabase provider configuration and redirect allow-list.
- [ ] Exercise email confirmation and password reset using a real test account.
- [ ] Decide whether existing buyer accounts should be able to submit a seller application without creating a separate account. Current UI directs an already-authenticated user to the existing-account information page; do not bypass the database's seller-role protections.

## W3 — Storefront and product discovery

Existing implementation includes:
- Homepage and featured product sections.
- Category pages and all-products catalogue.
- Search page and asynchronous search suggestions.
- Sorting, stock and ETB price filters.
- Product detail, image gallery, reviews and ratings.
- Seller directory and public seller storefronts.
- Product metadata and Product structured data.

Live data check:
- The approved product catalogue currently contains ETB-priced items only, so the catalogue's ETB price bands match the current live inventory.
- Product and seller queries use approved/published records for public storefronts.
- Search suggestions cap and normalize untrusted search terms before constructing PostgREST filters.
- Product JSON-LD serializes seller-controlled text with script-breakout escaping before insertion into the structured-data script element.

Outstanding:
- [x] Smoke-tested the live homepage, catalogue, category page, search, product detail, seller directory, seller storefront and search-suggestion API on the verified Muday2 deployment.
- [ ] Browser-test interactive search suggestions, filters, sorting, pagination and product gallery behavior.
- [ ] Verify empty, loading, error and out-of-stock states with representative data.

## W4 — Buyer commerce

Existing implementation includes:
- Cart and wishlist.
- Membership gating for checkout and order history.
- Address selection and delivery details.
- Direct seller-arranged payment only.
- Server-side checkout payload normalization.
- Cart and wishlist persistence now validate restored local data, safely handle unavailable/full browser storage, and clamp cart quantities to valid limits.
- Product add-to-cart controls account for quantities already in the bag so the requested amount cannot exceed the currently reported stock.
- Database RPC `create_order_with_inventory` as the authority for price, currency, availability, stock reservation and order creation.
- Order confirmation, history, tracking, cancellation and return requests.
- Product-payment processing remains disabled; no Stripe/card/online product settlement is enabled.

Outstanding:
- [ ] Test concurrent stock reservation and idempotent retry against a disposable test environment.
- [ ] Test a complete buyer order lifecycle with buyer and seller accounts.
- [ ] Verify address persistence failures do not mislead users after a successfully created order.

## W5 — Seller portal

Existing implementation includes:
- Seller application and approval status.
- Seller dashboard and currency-aware aggregate metrics via `get_seller_fulfillment_summary`.
- Product creation, editing, image upload and listing review.
- Seller order and fulfillment management.
- Direct settlement confirmation.
- Return review and restocking.
- Seller fulfillment/settlement/return action errors are logged server-side and returned to users as generic actionable messages rather than raw database errors.
- Shop profile and public storefront.

Outstanding:
- [ ] Exercise seller application, approval, product creation and order fulfillment end to end.
- [ ] Review existing-buyer seller application conversion separately; current database insert protection requires a seller role and the self-application workflow currently creates a new seller account.
- [ ] Verify seller metrics and fulfillment data against known test orders.

## W6 — Website quality

Existing implementation includes:
- Responsive Next.js layouts and shared site navigation.
- Metadata and product structured data.
- Optimized Next.js image handling for Cloudinary, Supabase and Unsplash.
- Keyboard-accessible search suggestions, skip-to-content navigation and focus-visible states.
- Loading/error/empty states across core commerce routes.

Outstanding:
- [x] Smoke-tested public and protected route responses on the live deployment; unauthenticated account, orders and checkout requests redirect to login.
- [ ] Run browser-level desktop, tablet and mobile checks.
- [ ] Perform accessibility checks for keyboard navigation, labels, focus order and contrast.
- [ ] Check image loading, caching and Core Web Vitals on the verified Muday2 deployment.
- [ ] Complete the full verification workflow once after this stage is implemented and the user confirms Actions credits have reset.

## Verification policy

No GitHub Actions workflow was triggered during the current Stage 5 implementation work. Code-level review and read-only live configuration/database checks were used instead. The manual comprehensive workflow remains pending until the user confirms the Actions allowance is available.
