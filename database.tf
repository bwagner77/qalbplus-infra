# PostgreSQL Flexible Server
resource "azurerm_postgresql_flexible_server" "main" {
  name                   = "psql-${var. project_name}-${var.environment}-${random_string.suffix.result}"
  resource_group_name    = azurerm_resource_group. main.name
  location               = azurerm_resource_group. main.location
  version                = "14"
  administrator_login    = var.postgresql_admin_username
  administrator_password = random_password.postgresql_admin. result
  
  sku_name   = var.postgresql_sku
  storage_mb = var.postgresql_storage_mb

  backup_retention_days        = 35
  geo_redundant_backup_enabled = true
  auto_grow_enabled            = true

  zone = "1"

  high_availability {
    mode                      = "ZoneRedundant"
    standby_availability_zone = "2"
  }

  tags = local.common_tags
}

# PostgreSQL Firewall Rule - Allow Azure services
resource "azurerm_postgresql_flexible_server_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_postgresql_flexible_server.main.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# PostgreSQL Configuration - SSL enforcement
resource "azurerm_postgresql_flexible_server_configuration" "ssl_enforcement" {
  name      = "require_secure_transport"
  server_id = azurerm_postgresql_flexible_server.main.id
  value     = "on"
}

# PostgreSQL Databases
resource "azurerm_postgresql_flexible_server_database" "patient" {
  name      = "patient_db"
  server_id = azurerm_postgresql_flexible_server.main.id
  collation = "en_US.utf8"
  charset   = "utf8"
}

resource "azurerm_postgresql_flexible_server_database" "provider" {
  name      = "provider_db"
  server_id = azurerm_postgresql_flexible_server.main.id
  collation = "en_US.utf8"
  charset   = "utf8"
}

resource "azurerm_postgresql_flexible_server_database" "appointment" {
  name      = "appointment_db"
  server_id = azurerm_postgresql_flexible_server.main.id
  collation = "en_US.utf8"
  charset   = "utf8"
}

# Redis Cache
resource "azurerm_redis_cache" "main" {
  name                = "redis-${var.project_name}-${var.environment}-${random_string.suffix.result}"
  location            = azurerm_resource_group.main. location
  resource_group_name = azurerm_resource_group.main.name
  capacity            = var.redis_capacity
  family              = "P"
  sku_name            = var.redis_sku
  
  enable_non_ssl_port           = false
  minimum_tls_version           = "1.2"
  public_network_access_enabled = false
  
  redis_version = "6"

  redis_configuration {
    enable_authentication = true
    maxmemory_policy      = "allkeys-lru"
    
    # Enable persistence for Premium tier
    rdb_backup_enabled            = true
    rdb_backup_frequency          = 60
    rdb_backup_max_snapshot_count = 1
    rdb_storage_connection_string = azurerm_storage_account.main.primary_blob_connection_string
  }

  zones = ["1", "2", "3"]
  
  tags = local.common_tags
}

# Private endpoint for Redis
resource "azurerm_private_endpoint" "redis" {
  name                = "pe-${var.project_name}-redis-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group. main.name
  subnet_id           = azurerm_subnet. private_endpoint.id
  tags                = local.common_tags

  private_service_connection {
    name                           = "psc-redis"
    private_connection_resource_id = azurerm_redis_cache.main.id
    is_manual_connection           = false
    subresource_names              = ["redisCache"]
  }

  private_dns_zone_group {
    name                 = "redis-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.redis.id]
  }
}

# Private DNS Zone for Redis
resource "azurerm_private_dns_zone" "redis" {
  name                = "privatelink.redis.cache.windows. net"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "redis" {
  name                  = "redis-vnet-link"
  resource_group_name   = azurerm_resource_group.main. name
  private_dns_zone_name = azurerm_private_dns_zone.redis.name
  virtual_network_id    = azurerm_virtual_network.main.id
  tags                  = local.common_tags
}

# Service Bus Namespace
resource "azurerm_servicebus_namespace" "main" {
  name                = "sb-${var.project_name}-${var.environment}-${random_string.suffix.result}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "Premium"
  capacity            = 1
  
  zone_redundant                   = true
  public_network_access_enabled    = false
  minimum_tls_version              = "1.2"
  local_auth_enabled               = false # Use managed identity

  tags = local.common_tags
}

# Service Bus Queues
resource "azurerm_servicebus_queue" "patient_events" {
  name         = "patient-events-queue"
  namespace_id = azurerm_servicebus_namespace. main.id

  max_size_in_megabytes                = 5120
  default_message_ttl                  = "P14D" # 14 days
  dead_lettering_on_message_expiration = true
  duplicate_detection_history_time_window = "PT10M"
  max_delivery_count                   = 10
  enable_partitioning                  = true
}

resource "azurerm_servicebus_queue" "provider_events" {
  name         = "provider-events-queue"
  namespace_id = azurerm_servicebus_namespace.main.id

  max_size_in_megabytes                = 5120
  default_message_ttl                  = "P14D"
  dead_lettering_on_message_expiration = true
  duplicate_detection_history_time_window = "PT10M"
  max_delivery_count                   = 10
  enable_partitioning                  = true
}

resource "azurerm_servicebus_queue" "appointment_events" {
  name         = "appointment-events-queue"
  namespace_id = azurerm_servicebus_namespace.main. id

  max_size_in_megabytes                = 5120
  default_message_ttl                  = "P14D"
  dead_lettering_on_message_expiration = true
  duplicate_detection_history_time_window = "PT10M"
  max_delivery_count                   = 10
  enable_partitioning                  = true
}

resource "azurerm_servicebus_queue" "notification" {
  name         = "notification-queue"
  namespace_id = azurerm_servicebus_namespace.main.id

  max_size_in_megabytes                = 5120
  default_message_ttl                  = "P14D"
  dead_lettering_on_message_expiration = true
  duplicate_detection_history_time_window = "PT10M"
  max_delivery_count                   = 10
  enable_partitioning                  = true
}

# Service Bus Topic for pub/sub
resource "azurerm_servicebus_topic" "healthcare_events" {
  name         = "healthcare-events-topic"
  namespace_id = azurerm_servicebus_namespace.main.id

  max_size_in_megabytes = 5120
  enable_partitioning   = true
}

resource "azurerm_servicebus_subscription" "search" {
  name               = "search-subscription"
  topic_id           = azurerm_servicebus_topic.healthcare_events.id
  max_delivery_count = 10
}

resource "azurerm_servicebus_subscription" "audit" {
  name               = "audit-subscription"
  topic_id           = azurerm_servicebus_topic.healthcare_events. id
  max_delivery_count = 10
}

# Private endpoint for Service Bus
resource "azurerm_private_endpoint" "servicebus" {
  name                = "pe-${var.project_name}-sb-${var.environment}"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main. name
  subnet_id           = azurerm_subnet.private_endpoint.id
  tags                = local.common_tags

  private_service_connection {
    name                           = "psc-servicebus"
    private_connection_resource_id = azurerm_servicebus_namespace.main.id
    is_manual_connection           = false
    subresource_names              = ["namespace"]
  }

  private_dns_zone_group {
    name                 = "servicebus-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.servicebus.id]
  }
}

# Private DNS Zone for Service Bus
resource "azurerm_private_dns_zone" "servicebus" {
  name                = "privatelink. servicebus.windows.net"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.common_tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "servicebus" {
  name                  = "servicebus-vnet-link"
  resource_group_name   = azurerm_resource_group.main. name
  private_dns_zone_name = azurerm_private_dns_zone.servicebus. name
  virtual_network_id    = azurerm_virtual_network.main.id
  tags                  = local.common_tags
}