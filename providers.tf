terraform {
  required_version = ">= 1.6. 0"
  
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3. 5"
    }
  }

  # Backend configuration for state management
  # Uncomment and configure for production use
  # backend "azurerm" {
  #   resource_group_name  = "rg-qalb-tfstate-prod"
  #   storage_account_name = "stqalbtfstateprod"
  #   container_name       = "tfstate"
  #   key                  = "healthcare. tfstate"
  # }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Generate random suffix for globally unique names
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}