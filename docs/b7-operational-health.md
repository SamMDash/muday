# B7 operational health and database performance

## Administrator operational metrics

The Admin tools area includes **Operational health**. It calls `public.get_admin_operational_metrics()`, a SECURITY DEFINER RPC that:

- Requires a non-null authenticated user and `public.is_admin(auth.uid())`.
- Returns aggregate marketplace counts, paid ETB revenue, recent crash/audit counts, database size and PostgreSQL statistics.
- Does not return SQL text, customer content, stack traces, emails, or row-level data.
- Is executable by `authenticated` only; PUBLIC and `anon` are revoked.

The UI performs a convenience admin check, but the database RPC is the authorization boundary.

## Metric definitions

- Revenue counts only orders marked paid, in ETB, excluding cancelled and refunded statuses. Direct seller-arranged settlements are not included.
- New users, orders, crash reports, fatal crashes and audit events use a rolling 24-hour window.
- PostgreSQL live/dead row counts are planner/statistics estimates, not exact counts.
- `pg_stat_statements` counters are cumulative since the statistics collector was last reset and include Supabase platform statements as well as application statements.

## Initial live database assessment

At the time of the B7 assessment:

- 35 public tables; database size approximately 19.4 MB.
- Estimated 1,056 live rows and 193 dead rows across public tables.
- 237k+ statement calls tracked.
- The highest cumulative execution-cost statement was a PostgreSQL timezone catalog query (932 calls; approximately 569 ms mean), not a Muday application query.
- The inspected application-facing statements did not show a repeated high-latency hotspot that justified adding speculative indexes.
- Several foreign-key columns have no dedicated index, but the corresponding tables were empty or had only a few rows during the audit. Do not add indexes solely because a foreign key exists; reassess as these tables grow and query plans demonstrate a need.
- Product catalogue reads had thousands of calls with low observed mean execution time. Existing indexes and pagination should be retained and monitored.

## Crash report observation

The rolling 24-hour sample contained 244 non-fatal reports: 240 from web and 4 from Android; no fatal reports were recorded in that sample. This is a signal to inspect the web report stream for repeated events or noisy exception capture, not evidence that 244 users experienced a fatal crash. Use the Crash reports console to inspect platform/version and diagnostic details. Do not delete or suppress reports without establishing their cause.

## Indexing policy

No additional indexes were applied in this stage. Indexes increase write cost and storage, and the current table volumes are small. Re-run the missing-FK-index and query-plan review after meaningful data growth, and add indexes only where a real access pattern or referential-delete workload justifies them.


## Content report moderation queue

The Admin tools area also exposes a paginated content-report review queue.

- Reports can be filtered by pending review, resolved, dismissed, or all.
- An administrator can inspect the report target, content type, reason and reporter-provided details.
- Review outcomes are limited at the database boundary to `pending_review`, `resolved`, and `dismissed`.
- Internal admin notes are limited to 5,000 characters.
- Review updates record `reviewed_by`, `reviewed_at`, and `updated_at`.
- The existing `trg_platform_audit_content_reports` trigger captures inserts, updates and deletes in the platform audit log.
- Existing admin-only SELECT/UPDATE/DELETE RLS policies remain the authorization boundary.

The report table was empty when the workflow constraint was applied. No existing reports were rewritten or deleted.


## Product moderation corrections

The existing product-management console was audited and corrected:

- Status filters now reflect the database workflow: approved, pending, rejected, not approved, and low stock.
- The active state is derived from `status = 'approved'`, rather than treating every non-`inactive` status as active.
- The previous activate/deactivate menu action only mutated a local UI object. It now invokes the persisted admin approval/rejection workflow.
- Approval no longer attempts to write unsupported approval-note columns.
- Rejection no longer attempts to write unsupported rejection metadata columns; the supported `rejection_reason` field is authoritative.
- The product management service validates status values and requires a non-empty rejection reason before rejecting a product. It clears stale rejection reasons on approval/resubmission and updates the timestamp.

A transactional live-database test exercised reject → approve against an existing product and rolled back the test transaction. The product's actual status was not changed.


The live database now also enforces the product moderation state machine: `pending`, `approved`, and `rejected`. Rejected products must carry a non-empty rejection reason. A transactional test confirmed that a reasonless rejection is blocked and a valid reject → approve transition succeeds; the transaction was rolled back.
