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
