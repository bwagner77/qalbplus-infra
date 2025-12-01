# API Management Service
resource "azurerm_api_management" "main" {
  name                = "apim-${var. project_name}-${var.environment}"
  location            = azurerm_resource_group.main. location
  resource_group_name = azurerm_resource_group.main.name
  publisher_name      = var.apim_publisher_name
  publisher_email     = var.apim_publisher_email
  sku_name            = var.apim_sku

  virtual_network_type = "Internal"
  
  virtual_network_configuration {
    subnet_id = azurerm_subnet.app.id
  }

  identity {
    type = "SystemAssigned"
  }

  # Sign-in and sign-up portal settings
  sign_in {
    enabled = false
  }

  sign_up {
    enabled = false
    terms_of_service {
      enabled          = false
      consent_required = false
    }
  }

  # Security settings
  protocols {
    enable_http2 = true
  }

  security {
    enable_backend_ssl30  = false
    enable_backend_tls10  = false
    enable_backend_tls11  = false
    enable_frontend_ssl30 = false
    enable_frontend_tls10 = false
    enable_frontend_tls11 = false
    
    tls_ecdhe_ecdsa_with_aes128_cbc_sha_ciphers_enabled = false
    tls_ecdhe_ecdsa_with_aes256_cbc_sha_ciphers_enabled = false
    tls_ecdhe_rsa_with_aes128_cbc_sha_ciphers_enabled   = false
    tls_ecdhe_rsa_with_aes256_cbc_sha_ciphers_enabled   = false
    tls_rsa_with_aes128_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes128_cbc_sha_ciphers_enabled         = false
    tls_rsa_with_aes128_gcm_sha256_ciphers_enabled      = true
    tls_rsa_with_aes256_cbc_sha256_ciphers_enabled      = false
    tls_rsa_with_aes256_cbc_sha_ciphers_enabled         = false
    
    triple_des_ciphers_enabled = false
  }

  tags = local.common_tags
}

# API Management Logger (Application Insights)
resource "azurerm_api_management_logger" "appinsights" {
  name                = "appinsights-logger"
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name
  resource_id         = azurerm_application_insights.main.id

  application_insights {
    instrumentation_key = azurerm_application_insights.main.instrumentation_key
  }
}

# API Management Diagnostic
resource "azurerm_api_management_diagnostic" "main" {
  identifier               = "applicationinsights"
  api_management_name      = azurerm_api_management.main.name
  resource_group_name      = azurerm_resource_group.main.name
  api_management_logger_id = azurerm_api_management_logger.appinsights.id

  sampling_percentage       = 100. 0
  always_log_errors         = true
  log_client_ip             = true
  verbosity                 = "information"
  http_correlation_protocol = "W3C"

  frontend_request {
    body_bytes     = 1024
    headers_to_log = ["Authorization", "Content-Type"]
  }

  frontend_response {
    body_bytes     = 1024
    headers_to_log = ["Content-Type"]
  }

  backend_request {
    body_bytes     = 1024
    headers_to_log = ["Content-Type"]
  }

  backend_response {
    body_bytes     = 1024
    headers_to_log = ["Content-Type"]
  }
}

# Named Value for Backend Base URL (will be updated after AKS deployment)
resource "azurerm_api_management_named_value" "backend_url" {
  name                = "backend-base-url"
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main. name
  display_name        = "backend-base-url"
  value               = "http://10.0.20.100" # Placeholder - update with actual internal load balancer IP
}

# API - Patient Management
resource "azurerm_api_management_api" "patient" {
  name                  = "patient-api"
  resource_group_name   = azurerm_resource_group.main.name
  api_management_name   = azurerm_api_management.main.name
  revision              = "1"
  display_name          = "Patient Management API"
  path                  = "api/patient"
  protocols             = ["https"]
  service_url           = "{{backend-base-url}}:8081"
  subscription_required = true

  import {
    content_format = "openapi"
    content_value  = <<EOF
openapi: 3.0.0
info:
  title: Patient Management API
  version: 1.0.0
paths:
  /patients:
    get:
      summary: List patients
      responses:
        '200':
          description: Success
    post:
      summary: Create patient
      responses:
        '201':
          description: Created
  /patients/{id}:
    get:
      summary: Get patient by ID
      parameters:
        - name: id
          in: path
          required: true
          schema:
            type: string
      responses:
        '200':
          description: Success
EOF
  }
}

# API - Provider Management
resource "azurerm_api_management_api" "provider" {
  name                  = "provider-api"
  resource_group_name   = azurerm_resource_group.main. name
  api_management_name   = azurerm_api_management.main.name
  revision              = "1"
  display_name          = "Provider Management API"
  path                  = "api/provider"
  protocols             = ["https"]
  service_url           = "{{backend-base-url}}:8082"
  subscription_required = true
}

# API - Appointment Management
resource "azurerm_api_management_api" "appointment" {
  name                  = "appointment-api"
  resource_group_name   = azurerm_resource_group.main.name
  api_management_name   = azurerm_api_management.main.name
  revision              = "1"
  display_name          = "Appointment Management API"
  path                  = "api/appointment"
  protocols             = ["https"]
  service_url           = "{{backend-base-url}}:8085"
  subscription_required = true
}

# API - Search Service
resource "azurerm_api_management_api" "search" {
  name                  = "search-api"
  resource_group_name   = azurerm_resource_group.main.name
  api_management_name   = azurerm_api_management.main. name
  revision              = "1"
  display_name          = "Search API"
  path                  = "api/search"
  protocols             = ["https"]
  service_url           = "{{backend-base-url}}:8084"
  subscription_required = true
}

# API - Moderator Operations
resource "azurerm_api_management_api" "moderator" {
  name                  = "moderator-api"
  resource_group_name   = azurerm_resource_group.main.name
  api_management_name   = azurerm_api_management.main.name
  revision              = "1"
  display_name          = "Moderator Operations API"
  path                  = "api/moderator"
  protocols             = ["https"]
  service_url           = "{{backend-base-url}}:8083"
  subscription_required = true
}

# API Policy - Global (JWT validation, rate limiting)
resource "azurerm_api_management_api_policy" "global" {
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main. name

  xml_content = <<XML
<policies>
  <inbound>
    <!-- Validate JWT token -->
    <validate-jwt header-name="Authorization" failed-validation-httpcode="401" failed-validation-error-message="Unauthorized">
      <openid-config url="https://login.microsoftonline.com/{tenant-id}/v2.0/. well-known/openid-configuration" />
      <audiences>
        <audience>api://healthcare-platform</audience>
      </audiences>
    </validate-jwt>
    
    <!-- Rate limiting per user -->
    <rate-limit-by-key calls="1000" renewal-period="3600" counter-key="@(context.Request.Headers.GetValueOrDefault("Authorization","").AsJwt()?.Subject)" />
    
    <!-- CORS policy -->
    <cors allow-credentials="true">
      <allowed-origins>
        <origin>https://healthcare. example.com</origin>
      </allowed-origins>
      <allowed-methods>
        <method>GET</method>
        <method>POST</method>
        <method>PUT</method>
        <method>DELETE</method>
        <method>OPTIONS</method>
      </allowed-methods>
      <allowed-headers>
        <header>*</header>
      </allowed-headers>
    </cors>
    
    <!-- Set backend timeout -->
    <set-backend-service base-url="{{backend-base-url}}" />
  </inbound>
  
  <backend>
    <forward-request timeout="30" />
  </backend>
  
  <outbound>
    <!-- Remove backend headers -->
    <set-header name="X-Powered-By" exists-action="delete" />
    <set-header name="X-AspNet-Version" exists-action="delete" />
  </outbound>
  
  <on-error>
    <set-variable name="error" value="@(context.LastError)" />
    <return-response>
      <set-status code="500" reason="Internal Server Error" />
      <set-body>@{
        return new JObject(
          new JProperty("error", "An error occurred processing your request"),
          new JProperty("traceId", context.RequestId)
        ).ToString();
      }</set-body>
    </return-response>
  </on-error>
</policies>
XML
}

# API Management Product - Healthcare Platform
resource "azurerm_api_management_product" "healthcare" {
  product_id            = "healthcare-platform"
  api_management_name   = azurerm_api_management.main.name
  resource_group_name   = azurerm_resource_group.main.name
  display_name          = "Healthcare Platform"
  description           = "Access to all healthcare APIs"
  subscription_required = true
  approval_required     = true
  published             = true
  
  subscriptions_limit = 100
}

# Link APIs to Product
resource "azurerm_api_management_product_api" "patient" {
  api_name            = azurerm_api_management_api.patient.name
  product_id          = azurerm_api_management_product.healthcare. product_id
  api_management_name = azurerm_api_management. main.name
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_api_management_product_api" "provider" {
  api_name            = azurerm_api_management_api.provider.name
  product_id          = azurerm_api_management_product. healthcare.product_id
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group. main.name
}

resource "azurerm_api_management_product_api" "appointment" {
  api_name            = azurerm_api_management_api.appointment.name
  product_id          = azurerm_api_management_product.healthcare.product_id
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_api_management_product_api" "search" {
  api_name            = azurerm_api_management_api.search. name
  product_id          = azurerm_api_management_product.healthcare.product_id
  api_management_name = azurerm_api_management.main.name
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_api_management_product_api" "moderator" {
  api_name            = azurerm_api_management_api.moderator.name
  product_id          = azurerm_api_management_product.healthcare.product_id
  api_management_name = azurerm_api_management.main. name
  resource_group_name = azurerm_resource_group.main.name
}

# Diagnostic settings for API Management
resource "azurerm_monitor_diagnostic_setting" "apim" {
  name                       = "diag-apim"
  target_resource_id         = azurerm_api_management. main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id

  enabled_log {
    category = "GatewayLogs"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}