locals {
  name_prefix = "azid-lab-${var.environment}"

  common_tags = {
    project   = var.project
    owner     = var.owner
    purpose   = var.purpose
    delete-by = var.delete_by
  }

  # Role model. Source of truth is docs/role-model.md.
  # rbac_role is the Azure RBAC role to assign at the lab resource group
  # scope. null means the role gets no Azure RBAC.
  roles = {
    helpdesk = {
      display_name = "Help Desk"
      description  = "Help Desk role. First line support. Reader on the lab resource group so staff can inspect Azure resources while triaging tickets."
      rbac_role    = "Reader"
    }
    clinicalops = {
      display_name = "Clinical Ops"
      description  = "Clinical operations role. End user of the app. No Azure RBAC."
      rbac_role    = null
    }
    hr = {
      display_name = "HR"
      description  = "HR role. Initiates onboarding and offboarding through Phase 3 scripts. No Azure RBAC."
      rbac_role    = null
    }
    itadmin = {
      display_name = "IT Admin"
      description  = "IT Admin role. Contributor on the lab resource group."
      rbac_role    = "Contributor"
    }
  }

  # Subset of roles that need an Azure RBAC assignment.
  rbac_roles = { for k, v in local.roles : k => v.rbac_role if v.rbac_role != null }
}
