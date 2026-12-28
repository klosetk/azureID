# Decisions

Short record of choices made while building the lab, with reasoning. New entries go at the bottom of each phase section.

## Phase 1: Terraform baseline

### State backend: local, not committed

Terraform state lives in `infra/terraform.tfstate` on this laptop. It is in `.gitignore` and never pushed.

Why: the lab is single user. A remote backend in an Azure Storage Account would be the right answer for shared use, but it adds a bootstrap step (chicken and egg: a storage account to hold state before any state exists) and a small ongoing cost. Revisit in Phase 3 if GitHub Actions needs shared state.

### No Terraform-managed budget in Phase 1

The $5 budget alert set in the Azure portal during Phase 0 is enough. Managing it in Terraform could race with the portal budget and would need extra permissions. Documented here instead.

### No VM in Phase 1

The brief allows a small VM if needed. Phase 1 does not need one. Deferred to a later phase that explicitly needs a host.

### Naming convention

Pattern: `<resource-type>-azid-lab-<env>`.

Rationale: short, type prefixed, follows the Microsoft Cloud Adoption Framework. Phase 1 produces `rg-azid-lab-dev`.

### Tag set

Every billable resource carries:

- `project` = `azure-identity-lab`
- `owner` = `khadijah`
- `purpose` = `portfolio`
- `delete-by` = `2027-01-26`

Applied via a shared `local.common_tags` map so every resource picks it up.

### Provider versions

- Terraform: `>= 1.17.0, < 2.0.0`
- `hashicorp/azurerm`: `~> 4.0`
- `hashicorp/azuread`: `~> 3.0`

### Subscription and tenant IDs kept out of the repo

`subscription_id` and `tenant_id` are not set in any `.tf` file. They are read from `ARM_SUBSCRIPTION_ID` and `ARM_TENANT_ID` environment variables set at the shell before running `terraform plan`. Example:

```
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export ARM_TENANT_ID=$(az account show --query tenantId -o tsv)
```

## Phase 2: identity model

### Automation language: PowerShell

Phase 3 lifecycle automation will use PowerShell with the Microsoft Graph PowerShell SDK. Recorded now so `automation/` scaffolding and `docs/permissions.md` line up with the choice.

### No Entra P1 or P2 trial started

The lab stays on Entra ID free tier. P1 is required for Conditional Access, role assignable groups (so Entra directory roles cannot be assigned to groups), access reviews, and sign in risk policies.

Consequences:

- Conditional Access is deferred.
- Directory role mappings in `docs/role-model.md` are documented as intent, not applied.
- Phase 3 scripts assign Entra directory roles to individual users rather than to groups, which is free tier compatible.

### Phase 5 (hybrid identity) is out of scope

Dropped. The lab stays cloud only.

### Group naming

Entra security groups use the pattern `sg-azid-lab-dev-<role-slug>`.

### Scope of Phase 2 apply

Phase 2 apply re-creates `rg-azid-lab-dev` and adds four Entra security groups plus two Azure RBAC assignments (Reader for Help Desk, Contributor for IT Admin), all scoped to the resource group. Groups are created with the `hashicorp/azuread` provider, RBAC with `hashicorp/azurerm`. Still $0 expected cost.

## Phase 3: lifecycle automation

### Trigger model: `workflow_dispatch` only

Onboarding and offboarding run only when a human presses Run workflow in GitHub Actions. No push triggers, no request files committed to drive runs. The YAML "request file" the brief refers to is served by the `workflow_dispatch` inputs themselves: display name, mail nickname, role, and dry run flag.

### `dryRun` defaults to true

Every workflow input defaults to `dryRun: true`. Making an actual change requires the operator to flip it to false in the Run workflow dialog. This keeps an accidental Enter harmless.

### Lab guard: name must contain the string "lab"

Both scripts refuse any `DisplayName` or `MailNickname` that does not contain "lab" (case insensitive). `Invoke-Offboarding.ps1` applies the same check to the local part of the UPN. This is a repo level guard against operating on a real user if the lab ever ran in a non lab tenant.

### No Entra directory role assignment in Phase 3

Group membership is the only identity artefact the scripts touch. No Entra directory role is assigned to anyone, group or user, in this phase. Deferred until the lab has a P1 trial, which it does not.

### Log and artifact hygiene

Scripts never print secrets. They mask every UUID and the tenant's `*.onmicrosoft.com` domain in log output through a shared `Hide-Identifier` helper. Workflow logs and uploaded artifacts go through the same path.

### Identifiers live in GitHub repo secrets

`AZURE_CLIENT_ID` and `AZURE_TENANT_ID` are set as repo level secrets and only referenced by workflows. Subscription ID is not used by Phase 3 (Graph only, no Azure resource calls).

### OIDC federation design

One Entra app registration, one service principal, two federated identity credentials bound to the same app. Both use GitHub's extended subject format, which embeds the numeric owner id and repo id so the credential survives a rename of the owner or the repository.

- `github-onboard-main`: subject `repo:klosetk@268282476/azureID@1514505470:ref:refs/heads/main`. The onboard workflow only runs from `main`, and the subject check enforces that at Azure's end.
- `github-offboard-env`: subject `repo:klosetk@268282476/azureID@1514505470:environment:offboarding-approval`. The offboard workflow uses the `offboarding-approval` GitHub environment, which carries a required reviewer and a branch policy allowing only `main`.

The short subject form (`repo:<owner>/<repo>:...`) was tried first and produced `AADSTS700213`: GitHub now emits the extended form, so the short form no longer matches anything in the token. The numeric ids are public (returned by any unauthenticated GitHub API call) and are safe to commit.

Graph permissions requested are documented in `docs/permissions.md`.

### Scope of Phase 3 apply

Phase 3 apply adds one `azuread_application`, one `azuread_service_principal`, two `azuread_application_federated_identity_credential` resources, and three `azuread_app_role_assignment` resources that grant and admin consent the Graph application permissions. No new Azure resources. Still $0 expected cost.

### Phase 3 verification (complete)

Tested end to end on 2026-12-28. Onboard workflow created one fake lab user via Microsoft Graph and added them to their role group; rerunning with the same inputs was a no op. Offboard workflow sat in "waiting for review" until the environment reviewer approved; after approval it disabled the user and removed them from the role groups, and a rerun was a no op. The done when conditions from the brief are met: a fake user onboarded and offboarded end to end, the gate visibly blocks offboarding until approved, and all actions appear in the uploaded JSON Lines artefact with UUIDs and the tenant domain masked.

The fake test user still exists in the tenant in a disabled, group-less state. It will be hard deleted as part of the Phase 6 teardown.

### Subject format on the federated credentials

Both credentials now use GitHub's extended OIDC subject format (owner id and repo id embedded), not the short form. The short form raised `AADSTS700213` because GitHub stopped emitting subjects in that shape. Reasoning is in the OIDC federation design section above.

## Phase 4: logging and alerting

### Export AuditLogs only (free tier works, SigninLogs skipped)

Microsoft Sentinel's Microsoft Entra ID connector documentation says ingesting sign in logs needs Entra ID P1 or P2, while audit logs have no license requirement. Phase 4 therefore configures a tenant scoped Entra ID diagnostic setting with only the `AuditLogs` category enabled, and leaves `SignInLogs` deliberately off. This keeps the lab on free tier.

### Sensitive object watched: IT Admin group

The brief lets Phase 4 alert on either a privileged role assignment or a sensitive group change. The lab chooses the IT Admin group because:

- it already exists from Phase 2
- the Phase 3 scripts exercise it
- a membership change gives a clean end to end demo without needing a new privileged role assignment

### Alert shape

One log search alert rule (`azurerm_monitor_scheduled_query_rules_alert_v2`), scope = the Log Analytics workspace, evaluation every 5 minutes, rolling window 15 minutes, severity 2, auto mitigation on. KQL filters `AuditLogs` where `ActivityDisplayName` is `Add member to group` or `Remove member from group` and `TargetResources has <IT Admin group object id>`. Threshold: more than zero events.

The 15 minute window with 5 minute evaluation is deliberate: Entra AuditLogs ingestion latency can run 5 to 10 minutes, so a short window could miss a change that landed in LA between evaluations. Overlapping evaluations resolve on the next tick thanks to `auto_mitigation_enabled`.

### Email notification

One `azurerm_monitor_action_group` named `ag-azid-lab-dev-lab` with a single `email_receiver`. The address is provided through the `alert_email` input variable, which has no default and is sensitive. The value lives in an untracked `infra/terraform.tfvars` (gitignored) and never touches the repo. The alert rule's `action` block references the action group, so a firing alert sends mail in addition to showing in the Alerts blade.

### Expected cost

- Log Analytics workspace: $0 to create. Pay as you go ingestion with the first 5 GB per month per workspace included. Entra audit logs for this lab are far below that.
- First 31 days of data retention: $0. The workspace is set to 30 days.
- Diagnostic setting: $0.
- Log search alert rule at 5 minute frequency: approximately $1.50 per month (confirm in the Azure pricing calculator for `eastus`; the public pricing page does not render values in search). No per time series charge in this configuration.
- Action group: $0 for the resource. Email notifications: first 1000 emails per month per subscription are free, then about $2 per 100,000. A lab firing a handful of alerts per month is $0.

Running total while Phase 4 is applied: about $1.50 per month. Destroying the alert rule (or the workspace) between tests takes it back to $0.

### Scope of Phase 4 apply

Phase 4 apply adds one `azurerm_log_analytics_workspace`, one `azurerm_monitor_aad_diagnostic_setting`, and one `azurerm_monitor_scheduled_query_rules_alert_v2`. No new identity objects. No change to Phases 1 through 3.
