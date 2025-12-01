# Main resource group
resource "azurerm_resource_group" "main" {
  name     = "rg-${var.project_name}-${var.environment}"
  location = var.location
  tags     = merge(var.tags, { Environment = var.environment })
}

# Generate secure random password for PostgreSQL
resource "random_password" "postgresql_admin" {
  length  = 32
  special = true
}

# Local values for naming consistency
locals {
  name_prefix = "${var.project_name}-${var.environment}"
  
  common_tags = merge(var.tags, {
    Environment = var.environment
    Location    = var.location
  })
}