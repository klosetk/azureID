locals {
  name_prefix = "azid-lab-${var.environment}"

  common_tags = {
    project   = var.project
    owner     = var.owner
    purpose   = var.purpose
    delete-by = var.delete_by
  }
}
