# Agent Workflow Policy

This file defines a practical agent-based workflow for the Zemen repository.

## Objectives
- Keep changes small and domain-focused.
- Enforce clear ownership and handoffs.
- Prevent cross-layer regressions.
- Standardize release quality gates.

## Agent Catalog

### Intake Agent
- Responsibility: classify requests, set risk, assign owning agent.
- Inputs: issue/PR summary, changed files.
- Outputs: `owner`, `dependencies`, `risk`, `required_checks`.

### Frontend UI Agent
- Responsibility: Flutter presentation layer and UX quality.
- Owns: `lib/features/**/presentation/**`, `lib/shared/widgets/**`, `lib/core/design/**`.

### Frontend State Agent
- Responsibility: Riverpod providers, state transitions, route guard logic.
- Owns: `lib/features/**/services/**`, `lib/features/**/presentation/providers/**`, `lib/shared/providers/**`, `lib/main.dart` routing logic.

### Frontend API Agent
- Responsibility: client endpoint integration, DTO mapping, cache behavior.
- Owns: `lib/core/services/api/**`, `lib/core/services/http/**`, `lib/app/config/config.dart`, feature API services.

### Backend API Agent
- Responsibility: route/controller behavior and API contract stability.
- Owns: `server/routes/**`, `server/controllers/**`, API registration in `server/index.js` and `server/server.js`.

### Database Agent
- Responsibility: schema consistency, indexes, seed/migration safety.
- Owns: `server/models/**`, `server/seeds/**`, `server/scripts/**`, `server/config/db.js`.

### Auth Agent
- Responsibility: authentication, token lifecycle, role-based access.
- Owns: `lib/features/auth/**`, `server/controllers/authController.js`, `server/middlewares/authMiddleware.js`, `server/routes/authRoutes.js`.

### Security Agent
- Responsibility: input validation, abuse protection, secure defaults.
- Owns: `server/middlewares/securityMiddleware.js`, auth-protected endpoint policies, security workflows.

### Media Pipeline Agent
- Responsibility: upload validation, object storage, image delivery reliability.
- Owns: `server/middlewares/uploadMiddleware.js`, `server/routes/imageRoutes.js`, storage services.

### Testing Agent
- Responsibility: test strategy, regression protection, impacted-suite execution.
- Owns: `test/**`, `integration_test/**`, `server/tests/**`, `server/jest.config.js`.

### CI/CD Agent
- Responsibility: pipeline quality gates, release safety, deployment readiness.
- Owns: `.github/workflows/**`, `server/.github/workflows/**`.

### Documentation Agent
- Responsibility: docs, ADRs, runbooks, changelog alignment with behavior changes.
- Owns: `README.md`, `docs/**`, `.github/**` process docs.

## Assignment Rules (Path-Based)
- Changes in Flutter presentation paths assign Frontend UI Agent.
- Changes in providers, auth state, route guards assign Frontend State Agent.
- Changes in API clients/config assign Frontend API Agent.
- Changes in `server/routes` or `server/controllers` assign Backend API Agent.
- Changes in `server/models`, seeds, migration scripts assign Database Agent.
- Changes in auth middleware/controllers assign Auth Agent.
- Changes in security middleware or security workflows assign Security Agent.
- Changes in upload/storage/image proxy assign Media Pipeline Agent.
- Any test changes assign Testing Agent.
- Any workflow/deployment changes assign CI/CD Agent.
- Any architecture/process docs changes assign Documentation Agent.

## Standard Handoff
Every PR must include these fields:
- Change summary
- Contract impact (API/schema/auth/cache)
- Top risks
- Required checks
- Rollback plan

## Risk Levels
- Low: single-domain, no contract or auth changes.
- Medium: cross-domain or cache/state behavior changes.
- High: auth, payment, upload/media, schema, or public API contract changes.

## Required Gates by Risk
- Low: domain tests + lint/analyze.
- Medium: low gates + integration tests for impacted flow.
- High: medium gates + Security Agent review + contract checks + release checklist.

## Branch Protection Recommendation
Require these status checks:
- Flutter analyze
- Flutter unit/widget tests
- Backend Jest tests
- Security scan workflow
- High Risk Approval Gate
- No unresolved review comments

## High-Risk Approval Configuration
- Configure repository variable `HIGH_RISK_APPROVERS` with comma-separated GitHub usernames.
- Example: `securitylead,platformowner`.
- For PRs labeled `risk:high`, merge is blocked until one configured approver submits an APPROVED review.

## Repository-Specific Notes
- Keep `AppDesignSystem` usage in Flutter UI.
- Prefer existing feature module structure (`data`, `presentation`, `services`, `utils`).
- Avoid large refactors in one PR; split by domain and risk.
