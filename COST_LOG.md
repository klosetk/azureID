# Cost log

Every change that could cost money, or could remain running, is recorded here. Target is near zero.

## Phase 0: prerequisites

- Azure free account created. Default directory used, no second tenant.
- $5 budget alert configured in the Azure portal with email notification.
- No chargeable resources deployed.

## Phase 1: Terraform baseline

| When (UTC)       | What                             | Phase | Expected cost | Destroyed (UTC)  |
|------------------|----------------------------------|-------|---------------|------------------|
| 2026-12-28 02:38 | `rg-azid-lab-dev` resource group | 1     | $0.00         | 2026-12-28 02:40 |

A resource group has no charge on its own. The full apply then destroy cycle took about two minutes and left the subscription with no lab resources.

## Phase 2: identity model

| When (UTC)       | What                                                              | Phase | Expected cost | Destroyed (UTC) |
|------------------|-------------------------------------------------------------------|-------|---------------|-----------------|
| 2026-12-28 03:00 | `rg-azid-lab-dev` resource group (recreated)                      | 2     | $0.00         |                 |
| 2026-12-28 03:00 | `sg-azid-lab-dev-helpdesk` Entra security group                   | 2     | $0.00         |                 |
| 2026-12-28 03:00 | `sg-azid-lab-dev-clinicalops` Entra security group                | 2     | $0.00         |                 |
| 2026-12-28 03:00 | `sg-azid-lab-dev-hr` Entra security group                         | 2     | $0.00         |                 |
| 2026-12-28 03:00 | `sg-azid-lab-dev-itadmin` Entra security group                    | 2     | $0.00         |                 |
| 2026-12-28 03:00 | Azure RBAC: Reader on `rg-azid-lab-dev` for Help Desk group       | 2     | $0.00         |                 |
| 2026-12-28 03:00 | Azure RBAC: Contributor on `rg-azid-lab-dev` for IT Admin group   | 2     | $0.00         |                 |

Resource groups, Entra free tier security groups, and Azure RBAC role assignments are all free at this volume. The Phase 2 resources stay live for Phase 3 to build on. Destroy time will be filled in during Phase 6 teardown.

## Phase 3: lifecycle automation

| When (UTC)       | What                                                              | Phase | Expected cost | Destroyed (UTC) |
|------------------|-------------------------------------------------------------------|-------|---------------|-----------------|
| 2026-12-28 03:21 | `app-azid-lab-dev-lifecycle` Entra application registration       | 3     | $0.00         |                 |
| 2026-12-28 03:21 | `app-azid-lab-dev-lifecycle` service principal                    | 3     | $0.00         |                 |
| 2026-12-28 03:21 | Federated identity credential: `github-onboard-main`              | 3     | $0.00         |                 |
| 2026-12-28 03:21 | Federated identity credential: `github-offboard-env`              | 3     | $0.00         |                 |
| 2026-12-28 03:21 | Graph admin consent: `User.ReadWrite.All` (application)           | 3     | $0.00         |                 |
| 2026-12-28 03:21 | Graph admin consent: `GroupMember.ReadWrite.All` (application)    | 3     | $0.00         |                 |
| 2026-12-28 03:21 | Graph admin consent: `Group.Read.All` (application)               | 3     | $0.00         |                 |

Entra app registrations, service principals, federated credentials, and Graph admin consents are all free. No Azure resource plane changes. Destroy time will be filled in during Phase 6 teardown.

### Phase 3 verification

| When (UTC)       | What                                                                 | Phase | Expected cost | Destroyed (UTC) |
|------------------|----------------------------------------------------------------------|-------|---------------|-----------------|
| 2026-12-28       | One fake lab user, created by onboard workflow, now disabled and not in any role group | 3 | $0.00         |                 |

The fake lab user is tenant-only and carries no cost (Entra free tier user accounts are free). It stays in the tenant in a disabled, group-less state until the Phase 6 teardown deletes it.

## Phase 4: logging and alerting

| When (UTC)       | What                                                                                                   | Phase | Expected cost     | Destroyed (UTC) |
|------------------|--------------------------------------------------------------------------------------------------------|-------|-------------------|-----------------|
| 2026-12-28 04:09 | `law-azid-lab-dev` Log Analytics workspace (PerGB2018, 30-day retention)                               | 4     | $0.00             |                 |
| 2026-12-28 04:09 | `diag-azid-lab-dev-entra` Entra diagnostic setting (AuditLogs only; SignInLogs disabled, free tier)    | 4     | $0.00             |                 |
| 2026-12-28 04:09 | `ag-azid-lab-dev-lab` action group with one email receiver                                             | 4     | $0.00             |                 |
| 2026-12-28 04:09 | `alert-azid-lab-dev-itadmin-membership` log search alert (eval PT5M, window PT15M, severity 2)         | 4     | ~$1.50 per month  |                 |

The workspace is within the 5 GB per month ingestion free bucket and the 31 day retention free window. The alert rule is the single ongoing charge; it drops to $0 if the rule is destroyed between tests. Email notifications are free up to 1000 per month per subscription. Destroy times will be filled in at Phase 6 teardown.
