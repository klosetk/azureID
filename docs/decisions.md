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
