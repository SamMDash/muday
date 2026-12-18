# Stage 7 — Seller and admin completion

## Scope

This stage covers seller and administrator work across the Flutter app, Next.js seller portal, and Supabase. It follows the original roadmap's main Stage 7 and is broader than backend workstream B7.

## Seller experience

- Seller dashboard includes order and sales summary metrics.
- Flutter now exposes a dedicated Sales & Analytics screen using the seller-scoped summary RPC.
- Seller analytics reports confirmed sales grouped by currency, order/package counts, pending direct settlements, and fulfillment status distribution.
- Seller order workflows continue to use the secured fulfillment view and server-side status/settlement RPCs.
- Next.js seller portal includes dashboard, product catalogue/create/edit, seller profile, order fulfillment, returns, and currency-aware analytics.

## Administrator experience

- Admin seller approvals, user/role management, product moderation, content reports, crash reports, audit trail, operational health, and screenshot policy are accessible through Flutter admin tools.
- Admin tools now separate seller-only store operations from administrator catalogue moderation. Administrators no longer see seller-only Add Product, Seller Dashboard, or Seller Orders shortcuts.
- Product moderation loads every page of the catalogue rather than silently stopping at the first 100 products.
- Role changes use the admin_update_user_role RPC, which validates the administrator, prevents self-role changes, and updates the profile and seller profile in one database transaction. Demoting a seller disables their approved storefront; re-promoting restores seller access atomically.
- The Next.js admin analytics page now reads aggregated data from get_admin_marketplace_analytics instead of loading entire orders, products, profiles, and seller-profile tables into the server component.

## Security and data integrity

- Generic Flutter product edits cannot change product identity, seller ownership, moderation status, rejection reason, or creation timestamp.
- New Flutter product submissions cannot supply IDs, rejection metadata, or timestamps; the service assigns the authenticated seller and pending moderation state.
- Product deletion verifies that a row was actually deleted instead of returning success when RLS filters the operation.
- Both new admin RPCs deny anon; only authenticated can invoke them, and each RPC performs its own administrator authorization check.

## Database migrations

- 20261217033851_stage7_atomic_admin_user_role_update
- 20261217034041_stage7_admin_marketplace_analytics_rpc
- 20261217034631_stage7_admin_role_demotion_visibility

## Verification performed

- Live database rollback tests verified buyer-to-seller promotion, seller demotion, seller reactivation, and prevention of self-role changes.
- Live database checks verified anonymous execution is revoked for both RPCs.
- Admin analytics RPC was tested for date-range and all-time payload completeness, 14-day order series, and rejection of unauthenticated access.
- Flutter analysis, web production build, and end-to-end browser workflows remain part of the single Stage 7 GitHub Actions verification run after the complete stage changes are committed.