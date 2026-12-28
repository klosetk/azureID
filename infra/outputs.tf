output "resource_group_name" {
  description = "Name of the lab resource group."
  value       = azurerm_resource_group.lab.name
}

output "resource_group_id" {
  description = "Azure resource ID of the lab resource group."
  value       = azurerm_resource_group.lab.id
}

output "location" {
  description = "Region the lab resource group was created in."
  value       = azurerm_resource_group.lab.location
}

output "role_groups" {
  description = "Role slug to Entra security group display name and object id."
  value = {
    for k, g in azuread_group.role : k => {
      display_name = g.display_name
      object_id    = g.object_id
    }
  }
}

output "rbac_assignments" {
  description = "Role slug to Azure RBAC role assignment id, for roles that receive one."
  value = {
    for k, a in azurerm_role_assignment.role : k => {
      role  = a.role_definition_name
      scope = a.scope
      id    = a.id
    }
  }
}
