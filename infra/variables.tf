variable "location" {
  description = "Azure region for lab resources."
  type        = string
  default     = "eastus"
}

variable "environment" {
  description = "Short environment name used in resource names and tags."
  type        = string
  default     = "dev"
}

variable "project" {
  description = "Value of the project tag on every resource."
  type        = string
  default     = "azure-identity-lab"
}

variable "owner" {
  description = "Value of the owner tag on every resource."
  type        = string
  default     = "khadijah"
}

variable "purpose" {
  description = "Value of the purpose tag on every resource."
  type        = string
  default     = "portfolio"
}

variable "delete_by" {
  description = "Date (YYYY-MM-DD) by which this resource must be destroyed. Enforced by convention, not automation."
  type        = string
  default     = "2027-01-26"

  validation {
    condition     = can(regex("^[0-9]{4}-[0-9]{2}-[0-9]{2}$", var.delete_by))
    error_message = "delete_by must be a date in YYYY-MM-DD form."
  }
}

variable "alert_email" {
  description = "Email address notified by the Phase 4 action group when the IT Admin membership alert fires. Required. Set in a local terraform.tfvars that is never committed (the file is gitignored)."
  type        = string
  sensitive   = true

  validation {
    condition     = can(regex("^[^@[:space:]]+@[^@[:space:]]+\\.[^@[:space:]]+$", var.alert_email))
    error_message = "alert_email must look like an email address."
  }
}
