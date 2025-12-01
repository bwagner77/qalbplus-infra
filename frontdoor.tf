# Azure Front Door Profile
resource "azurerm_cdn_frontdoor_profile" "main" {
  name                = "afd-${var.project_name}-${var.environment}"
  resource_group_name = azurerm_resource_group.main. name
  sku_name            = "Premium_AzureFrontDoor"
  tags                = local.common_tags
}

# Front Door Endpoint
resource "azurerm_cdn_frontdoor_endpoint" "main" {
  name                     = "fde-${var. project_name}-${var.environment}"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
  tags                     = local.common_tags
}

# Front Door Origin Group (Application Gateway)
resource "azurerm_cdn_frontdoor_origin_group" "app_gateway" {
  name                     = "og-appgateway"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile. main.id

  load_balancing {
    sample_size                 = 4
    successful_samples_required = 3
    additional_latency_in_milliseconds = 50
  }

  health_probe {
    path                = "/health"
    request_type        = "GET"
    protocol            = "Https"
    interval_in_seconds = 30
  }
}

# Front Door Origin (Application Gateway)
resource "azurerm_cdn_frontdoor_origin" "app_gateway" {
  name                          = "origin-appgateway"
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.app_gateway.id
  
  enabled                        = true
  host_name                      = azurerm_public_ip.app_gateway.ip_address
  http_port                      = 80
  https_port                     = 443
  origin_host_header             = azurerm_public_ip.app_gateway.ip_address
  priority                       = 1
  weight                         = 1000
  certificate_name_check_enabled = true
}

# Front Door Route for API traffic
resource "azurerm_cdn_frontdoor_route" "api" {
  name                          = "route-api"
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.main.id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.app_gateway. id
  cdn_frontdoor_origin_ids      = [azurerm_cdn_frontdoor_origin.app_gateway.id]
  
  supported_protocols    = ["Https"]
  patterns_to_match      = ["/*"]
  forwarding_protocol    = "HttpsOnly"
  link_to_default_domain = true
  https_redirect_enabled = true

  cdn_frontdoor_rule_set_ids = [azurerm_cdn_frontdoor_rule_set.security.id]
}

# Front Door Rule Set for security headers
resource "azurerm_cdn_frontdoor_rule_set" "security" {
  name                     = "SecurityHeaders"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id
}

# Add security headers rule
resource "azurerm_cdn_frontdoor_rule" "security_headers" {
  name                      = "AddSecurityHeaders"
  cdn_frontdoor_rule_set_id = azurerm_cdn_frontdoor_rule_set. security.id
  order                     = 1

  actions {
    response_header_action {
      header_action = "Append"
      header_name   = "X-Content-Type-Options"
      value         = "nosniff"
    }

    response_header_action {
      header_action = "Append"
      header_name   = "X-Frame-Options"
      value         = "DENY"
    }

    response_header_action {
      header_action = "Append"
      header_name   = "X-XSS-Protection"
      value         = "1; mode=block"
    }

    response_header_action {
      header_action = "Append"
      header_name   = "Strict-Transport-Security"
      value         = "max-age=31536000; includeSubDomains"
    }

    response_header_action {
      header_action = "Append"
      header_name   = "Content-Security-Policy"
      value         = "default-src 'self'"
    }
  }
}

# Web Application Firewall Policy
resource "azurerm_cdn_frontdoor_firewall_policy" "main" {
  name                              = "waf${var.project_name}${var.environment}"
  resource_group_name               = azurerm_resource_group.main. name
  sku_name                          = azurerm_cdn_frontdoor_profile.main.sku_name
  enabled                           = true
  mode                              = "Prevention"
  redirect_url                      = "https://www.example.com/blocked"
  custom_block_response_status_code = 403
  custom_block_response_body        = base64encode("Access Denied")

  tags = local.common_tags

  # Managed rule - OWASP
  managed_rule {
    type    = "Microsoft_DefaultRuleSet"
    version = "2.1"
    action  = "Block"
  }

  # Managed rule - Bot protection
  managed_rule {
    type    = "Microsoft_BotManagerRuleSet"
    version = "1.0"
    action  = "Block"
  }

  # Custom rule - Rate limiting
  custom_rule {
    name                           = "RateLimitRule"
    enabled                        = true
    priority                       = 1
    rate_limit_duration_in_minutes = 5
    rate_limit_threshold           = 1000
    type                           = "RateLimitRule"
    action                         = "Block"

    match_condition {
      match_variable     = "RemoteAddr"
      operator           = "IPMatch"
      negation_condition = false
      match_values       = ["0.0.0.0/0"]
    }
  }

  # Custom rule - Geo-filtering (optional - example blocks specific countries)
  # custom_rule {
  #   name     = "GeoFilter"
  #   enabled  = true
  #   priority = 2
  #   type     = "MatchRule"
  #   action   = "Block"
  #
  #   match_condition {
  #     match_variable     = "RemoteAddr"
  #     operator           = "GeoMatch"
  #     negation_condition = false
  #     match_values       = ["CN", "RU"] # Block China and Russia
  #   }
  # }
}

# Associate WAF policy with Front Door
resource "azurerm_cdn_frontdoor_security_policy" "main" {
  name                     = "security-policy"
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.main.id

  security_policies {
    firewall {
      cdn_frontdoor_firewall_policy_id = azurerm_cdn_frontdoor_firewall_policy.main.id

      association {
        domain {
          cdn_frontdoor_domain_id = azurerm_cdn_frontdoor_endpoint.main.id
        }
        patterns_to_match = ["/*"]
      }
    }
  }
}

# Diagnostic settings for Front Door
resource "azurerm_monitor_diagnostic_setting" "frontdoor" {
  name                       = "diag-frontdoor"
  target_resource_id         = azurerm_cdn_frontdoor_profile.main.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace. main.id

  enabled_log {
    category = "FrontDoorAccessLog"
  }

  enabled_log {
    category = "FrontDoorHealthProbeLog"
  }

  enabled_log {
    category = "FrontDoorWebApplicationFirewallLog"
  }

  metric {
    category = "AllMetrics"
    enabled  = true
  }
}