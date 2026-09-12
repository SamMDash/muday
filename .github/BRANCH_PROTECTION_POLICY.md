# Branch Protection Policy (Recommended)

This document defines minimum branch protection rules for `main` and `develop`.

## Required Pull Request Rules
- Require pull request before merge.
- Require at least 1 approval.
- Dismiss stale approvals on new commits.
- Require conversation resolution before merge.
- Require linear history (recommended).

## Required Status Checks
- Build and Test Unified Category System (Flutter analyze for shared layer)
- CI workflow test jobs (Flutter tests)
- Backend workflow test job (Jest, when backend paths are touched)
- Security monitoring workflow for high-risk changes
- High Risk Approval Gate

## High-Risk Change Policy
A PR is high-risk if it changes auth, payment, media upload, schema, or public API contracts.

For high-risk PRs:
- Add label `risk:high`
- Add gate labels:
  - `gate:security-review`
  - `gate:contract-check`
- Require explicit approver from security or platform maintainers
- Configure repository variable `HIGH_RISK_APPROVERS` with a comma-separated list of GitHub usernames allowed to approve high-risk PRs

## Labeling Policy
Every PR should include:
- One `type:*` label
- One or more `area:*` labels
- One `risk:*` label
- Optional `gate:*` labels when applicable

## Rollback Readiness
Every PR must include rollback instructions in the PR template:
- config rollback
- schema rollback (if needed)
- endpoint rollback
