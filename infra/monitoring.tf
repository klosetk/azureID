# Phase 4: Entra audit logs to Log Analytics, and a log search alert on
# membership changes to the IT Admin security group.
#
# License scope: the Entra ID diagnostic setting in this file ships
# AuditLogs only. SignInLogs is intentionally not selected, because
# streaming sign in logs through diagnostic settings requires Entra ID
# P1 or P2 and the lab stays on free tier. AuditLogs export works on
# free (confirmed via Microsoft Sentinel's Entra connector docs).

resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-${local.name_prefix}"
  location            = var.location
  resource_group_name = azurerm_resource_group.lab.name

  sku               = "PerGB2018"
  retention_in_days = 30

  tags = local.common_tags
}

resource "azurerm_monitor_aad_diagnostic_setting" "entra_audit" {
  name                       = "diag-${local.name_prefix}-entra"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.law.id

  enabled_log {
    category = "AuditLogs"
  }
}

resource "azurerm_monitor_action_group" "lab" {
  name                = "ag-${local.name_prefix}-lab"
  resource_group_name = azurerm_resource_group.lab.name
  short_name          = "azidlab"

  email_receiver {
    name                    = "lab-owner"
    email_address           = var.alert_email
    use_common_alert_schema = true
  }

  tags = local.common_tags
}

resource "azurerm_monitor_scheduled_query_rules_alert_v2" "itadmin_membership" {
  name                = "alert-${local.name_prefix}-itadmin-membership"
  resource_group_name = azurerm_resource_group.lab.name
  location            = var.location

  description = "Fires when a member is added to or removed from the IT Admin security group (sg-azid-lab-dev-itadmin)."
  severity    = 2
  enabled     = true

  # Evaluate every 5 minutes against a rolling 15 minute window. Entra
  # AuditLogs ingestion latency can be ~5-10 minutes, so the wider
  # window reduces the chance of a change falling between evaluations.
  evaluation_frequency = "PT5M"
  window_duration      = "PT15M"
  scopes               = [azurerm_log_analytics_workspace.law.id]

  auto_mitigation_enabled = true

  criteria {
    query                   = <<-KQL
      AuditLogs
      | where ActivityDisplayName in ("Add member to group", "Remove member from group")
      | where TargetResources has "${azuread_group.role["itadmin"].object_id}"
    KQL
    time_aggregation_method = "Count"
    threshold               = 0
    operator                = "GreaterThan"

    failing_periods {
      minimum_failing_periods_to_trigger_alert = 1
      number_of_evaluation_periods             = 1
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.lab.id]
  }

  tags = local.common_tags
}
