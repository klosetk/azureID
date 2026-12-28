# workflows

Phase 3 GitHub Actions workflows. Both auth to Azure through OIDC federated credentials on the `app-azid-lab-dev-lifecycle` Entra app. No long lived client secrets.

## `onboard.yml`

Manual trigger. `workflow_dispatch` inputs:

- `displayName`
- `mailNickname`
- `role` (helpdesk | clinicalops | hr | itadmin)
- `dryRun` (default true)

Federated identity subject: `repo:klosetk/azureID:ref:refs/heads/main`. Only runs from `main` can mint an Azure token.

## `offboard.yml`

Manual trigger. `workflow_dispatch` inputs:

- `userPrincipalName`
- `dryRun` (default true)

Runs in the `offboarding-approval` GitHub environment. The environment has a required reviewer and a deployment branch policy that allows only `main`. The job will not start until the reviewer approves it in the Actions UI.

Federated identity subject: `repo:klosetk/azureID:environment:offboarding-approval`. Any run without environment approval cannot mint the Azure token.

## Secrets

- `AZURE_CLIENT_ID`: application (client) id of `app-azid-lab-dev-lifecycle`.
- `AZURE_TENANT_ID`: Entra tenant id.

Both are populated from Terraform outputs after Phase 3 apply, then set with `gh secret set`.

## Artifacts

Each run uploads its JSON Lines log as an artifact named `onboard-log-<run-id>` or `offboard-log-<run-id>`.
