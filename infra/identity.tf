data "azuread_client_config" "current" {}

resource "azuread_group" "role" {
  for_each = local.roles

  display_name     = "sg-${local.name_prefix}-${each.key}"
  description      = each.value.description
  security_enabled = true
  mail_enabled     = false

  owners = [data.azuread_client_config.current.object_id]

  # Role assignable groups require Entra ID P1. The lab stays on free tier.
  assignable_to_role = false
}

resource "azurerm_role_assignment" "role" {
  for_each = local.rbac_roles

  scope                = azurerm_resource_group.lab.id
  role_definition_name = each.value
  principal_id         = azuread_group.role[each.key].object_id
  principal_type       = "Group"
}
