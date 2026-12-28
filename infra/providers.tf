# Provider configuration.
#
# subscription_id and tenant_id are intentionally NOT set here. They are
# read from environment variables so no real IDs ever land in the repo.
#
# Before running terraform plan or apply, export:
#
#   export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
#   export ARM_TENANT_ID=$(az account show --query tenantId -o tsv)
#
# Authentication uses the signed-in Azure CLI session (az login).

provider "azurerm" {
  features {}
}

provider "azuread" {}
