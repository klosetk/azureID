# Entra app registration for GitHub Actions lifecycle automation.
#
# OIDC federated credentials from GitHub replace long lived client secrets.
# Two federated credentials bind the same service principal to two distinct
# GitHub Actions contexts: the onboard workflow on main, and the offboard
# workflow through the offboarding-approval GitHub environment.

locals {
  # GitHub extended OIDC subject identifiers.
  #
  # GitHub now presents OIDC tokens whose `sub` claim embeds the numeric
  # owner id and repo id so the federated credential keeps matching if
  # the owner or repo gets renamed. Both numeric ids are public (returned
  # by any unauthenticated GitHub API call) and are safe to commit.
  github_owner    = "klosetk"
  github_owner_id = "268282476"
  github_repo     = "azureID"
  github_repo_id  = "1514505470"

  github_subject_prefix = "repo:${local.github_owner}@${local.github_owner_id}/${local.github_repo}@${local.github_repo_id}"

  graph_app_roles = [
    "User.ReadWrite.All",
    "GroupMember.ReadWrite.All",
    "Group.Read.All",
  ]
}

data "azuread_service_principal" "msgraph" {
  client_id = "00000003-0000-0000-c000-000000000000"
}

resource "azuread_application" "lifecycle" {
  display_name     = "app-${local.name_prefix}-lifecycle"
  description      = "Lifecycle automation (onboarding and offboarding) for the Azure Identity Lab. OIDC only, no secrets."
  sign_in_audience = "AzureADMyOrg"

  owners = [data.azuread_client_config.current.object_id]

  required_resource_access {
    resource_app_id = data.azuread_service_principal.msgraph.client_id

    dynamic "resource_access" {
      for_each = toset(local.graph_app_roles)
      content {
        id   = data.azuread_service_principal.msgraph.app_role_ids[resource_access.value]
        type = "Role"
      }
    }
  }
}

resource "azuread_service_principal" "lifecycle" {
  client_id = azuread_application.lifecycle.client_id

  owners = [data.azuread_client_config.current.object_id]
}

# Admin consent for each Graph app role. Each assignment grants the
# service principal the right to call Graph with that permission.
resource "azuread_app_role_assignment" "graph" {
  for_each = toset(local.graph_app_roles)

  app_role_id         = data.azuread_service_principal.msgraph.app_role_ids[each.value]
  principal_object_id = azuread_service_principal.lifecycle.object_id
  resource_object_id  = data.azuread_service_principal.msgraph.object_id
}

# Federated credential 1: onboard workflow, main branch.
resource "azuread_application_federated_identity_credential" "onboard_main" {
  application_id = azuread_application.lifecycle.id
  display_name   = "github-onboard-main"
  description    = "GitHub OIDC for the onboard workflow on main."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${local.github_subject_prefix}:ref:refs/heads/main"
}

# Federated credential 2: offboard workflow, offboarding-approval environment.
# The environment carries the required reviewer and the main only branch policy.
resource "azuread_application_federated_identity_credential" "offboard_env" {
  application_id = azuread_application.lifecycle.id
  display_name   = "github-offboard-env"
  description    = "GitHub OIDC for the offboard workflow bound to the offboarding-approval environment."
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://token.actions.githubusercontent.com"
  subject        = "${local.github_subject_prefix}:environment:offboarding-approval"
}
