# MUDAY administration and observability

## Administrator consoles

The Admin management screen exposes two read-only operational consoles:

- **Audit trail** reads `public.platform_audit_logs`, newest first. It supports entity and action filters and paginated history.
- **Crash reports** reads `public.app_crash_logs`, newest first. It supports fatality and platform filters and paginated diagnostic reports.

Both screens are opened only from the admin tools area and perform a client-side administrator check. Database Row Level Security is the enforcement boundary; the client check is only a navigation and presentation guard.

## Database access model

### Platform audit logs

- Authenticated administrators can SELECT audit records through the `Admins can read platform audit logs` policy.
- No client INSERT, UPDATE, or DELETE policy is exposed.
- Audit triggers record actor identity/role, action, entity, changed field names, and trigger metadata. They do not store old/new row values.

### Crash reports

- Anonymous and authenticated clients can INSERT bounded crash reports under `Clients can submit crash reports`.
- Authenticated administrators can SELECT reports under `Admins can view crash reports`.
- No client UPDATE or DELETE grant/policy is added.
- Reports include error text, stack traces, app version, platform, and breadcrumbs. These diagnostic fields can contain sensitive operational details; access must remain restricted to trusted administrators.

## Operational notes

- Crash reports are paged in batches of 50; the consoles do not load the full tables into memory.
- The crash-report indexes support descending time order and the fatality/platform filters.
- The consoles are intentionally read-only. Triage, remediation, and retention policies remain separate operational workflows.
- The Supabase project used by this branch is `rqyudnsguyrelbgznaot`; production data changes must continue to be applied only through reviewed migrations.
