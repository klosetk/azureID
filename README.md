# azureID

Azure Identity Lab. This is a lab, not production.

A small, low cost Azure environment that shows identity first cloud automation and governance. Onboarding and offboarding run from code, access follows roles, risky actions wait for an approval gate, and every action leaves a record.

This is a portfolio project by Khadijah Ellis. All users, groups, and data inside the tenant are fake.

## Why

To model, in code, the lifecycle work that normally happens by hand in a help desk ticket queue: creating a person, giving them the right access, taking it back when they leave, and keeping an audit trail.

## What is in the repo

- `infra/` Terraform for Azure resources
- `automation/` onboarding and offboarding scripts
- `.github/workflows/` GitHub Actions, OIDC to Azure, no long lived secrets
- `docs/` decisions, role model, runbook, permissions
- `COST_LOG.md` what was created, when, expected cost, when it was destroyed
- `CLAUDE.md` the full project brief and the rules Claude Code runs under

Only `CLAUDE.md`, `README.md`, and `.gitignore` exist today. The rest is built up across phases.

## Phases

0. Prerequisites set up by hand: free Azure account, $5 budget alert, Azure CLI, Terraform, GitHub repo.
1. Terraform baseline: resource group, tags, naming, local state, verified plan, apply, destroy.
2. Identity model: four to five fake roles, Entra groups, RBAC.
3. Lifecycle automation: onboarding and offboarding from code, with an approval gate.
4. Logging and alerting: Entra audit logs, one alert on a sensitive change.
5. Optional hybrid identity lab.
6. Documentation and teardown.

See `CLAUDE.md` for the full plan and the hard rules Claude Code follows.

## How to deploy

Not deployable yet. Phase 1 is in progress.

## How to destroy

Not deployable yet. Phase 1 is in progress. Once Phase 1 lands, teardown is `terraform destroy` from `infra/` after showing the plan.

## Cost

Target is near zero. The Azure account has a $5 budget alert set in the portal. Every change that could cost money gets logged in `COST_LOG.md`.

## Safety notes

- Fake users and fake test data only, no real names, emails, or company data.
- Secrets, Terraform state files, and `.tfvars` with real tenant or subscription IDs are not committed.
- Tenant and subscription IDs stay out of the repo.
- GitHub Actions uses OIDC federated credentials, not client secrets.
- Every billable resource is tagged with `project=azure-identity-lab`, `owner=khadijah`, `purpose=portfolio`, and `delete-by=<date>`.

## Author

Khadijah Ellis. Portfolio project, not employer work.
