# Storage Account for application data
resource "azurerm_storage_account" "main" {
  name                     = "st${var.project_name}${var.environment}${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "ZRS" # Zone-redundant
  account_kind             = "StorageV2"
  
  min_tls_version                 = "TLS1_2"
  enable_https_traffic_only       = true
  public_network_access_enabled   = false
  allow_nested_items_to_be_public = false
  
  blob_properties {
    versioning_enabled  = true
    change_feed_enabled = true
    
    delete_retention_policy {
      days = 30
    }
    
    container_delete_retention_policy {
      days = 30
    }
  }

  tags = local.common_tags
}

# Storage Containers
resource "azurerm_storage_container" "patient_documents" {
  name                  = "patient-documents"
  storage_account_name  = azurerm_storage_account.main. name
  container_access_type = "private"
}

resource "azurerm_storage_container" "medical_images" {
  name                  = "medical-images"
  storage_account_name  = azurerm_storage_account.main. name
  container_access_type = "private"
}

resource "azurerm_storage_container" "static_assets" {
  name                  = "static-assets"
  storage_account_name  = azurerm_storage_account.main. name
  container_access_type = "blob" # Public read for CDN
}

resource "azurerm_storage_container" "backups" {
  name                  = "backups"
  storage_account_name  = azurerm_storage_account.main. name
  container_access_type = "private"
}

# Private endpoint for Storage Account
resource "azurerm_private_endpoint" "storage_blob" {
  name                = "pe-${var.project_name}-blob-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main. name
  subnet_id           = azurerm_subnet.private_endpoint.id
  tags                = local.common_tags

  private_service_connection {
    name                           = "psc-storage-blob"
    private_connection_resource_id = azurerm_storage_account.main.id
    is_manual_connection           = false
    subresource_names              = ["blob"]
  }

  private_dns_zone_group {
    name                 = "blob-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.blob.id]
  }
}

# Private DNS Zone for Blob Storage
resource "azurerm_private_dns_zone" "blob" {
  name                = "privatelink.blob.core.windows. net"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "blob" {
  name                  = "blob-vnet-link"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.blob. name
  virtual_network_id    = azurerm_virtual_network.main.id
  tags                  = local.common_tags
}

# Azure Container Registry
resource "azurerm_container_registry" "main" {
  name                = "acr${var.project_name}${var.environment}${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Premium"
  admin_enabled       = false
  
  public_network_access_enabled = false
  zone_redundancy_enabled       = true
  
  georeplications {
    location                = "westus2"
    zone_redundancy_enabled = true
  }

  network_rule_bypass_option = "AzureServices"

  tags = local.common_tags
}

# Private endpoint for Container Registry
resource "azurerm_private_endpoint" "acr" {
  name                = "pe-${var.project_name}-acr-${var. environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  subnet_id           = azurerm_subnet.private_endpoint.id
  tags                = local.common_tags

  private_service_connection {
    name                           = "psc-acr"
    private_connection_resource_id = azurerm_container_registry. main.id
    is_manual_connection           = false
    subresource_names              = ["registry"]
  }

  private_dns_zone_group {
    name                 = "acr-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.acr.id]
  }
}

# Private DNS Zone for Container Registry
resource "azurerm_private_dns_zone" "acr" {
  name                = "privatelink. azurecr.io"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "acr" {
  name                  = "acr-vnet-link"
  resource_group_name   = azurerm_resource_group.main. name
  private_dns_zone_name = azurerm_private_dns_zone.acr. name
  virtual_network_id    = azurerm_virtual_network.main.id
  tags                  = local.common_tags
}