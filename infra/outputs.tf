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

output "lifecycle_app_client_id" {
  description = "Application (client) ID of the lifecycle automation app. Copy this into the GitHub repo secret AZURE_CLIENT_ID. Not committed."
  value       = azuread_application.lifecycle.client_id
  sensitive   = true
}

output "tenant_id" {
  description = "Entra tenant ID. Copy this into the GitHub repo secret AZURE_TENANT_ID. Not committed."
  value       = data.azuread_client_config.current.tenant_id
  sensitive   = true
}

output "log_analytics_workspace_name" {
  description = "Name of the Log Analytics workspace that receives Entra AuditLogs."
  value       = azurerm_log_analytics_workspace.law.name
}

output "itadmin_membership_alert_name" {
  description = "Name of the log search alert rule watching IT Admin group membership changes."
  value       = azurerm_monitor_scheduled_query_rules_alert_v2.itadmin_membership.name
}
