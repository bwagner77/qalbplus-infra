variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus2"
}

variable "project_name" {
  description = "Project identifier"
  type        = string
  default     = "qalb"
}

variable "tags" {
  description = "Common tags for all resources"
  type        = map(string)
  default = {
    Project     = "Healthcare Platform"
    ManagedBy   = "Terraform"
    Compliance  = "HIPAA"
  }
}

# Networking
variable "vnet_address_space" {
  description = "VNet address space"
  type        = list(string)
  default     = ["10.0.0.0/16"]
}

variable "subnet_app_gateway" {
  description = "Application Gateway subnet CIDR"
  type        = string
  default     = "10.0.1.0/24"
}

variable "subnet_web" {
  description = "Web tier subnet CIDR"
  type        = string
  default     = "10.0.10.0/24"
}

variable "subnet_app" {
  description = "Application tier subnet CIDR"
  type        = string
  default     = "10.0.20. 0/24"
}

variable "subnet_data" {
  description = "Data tier subnet CIDR"
  type        = string
  default     = "10.0.30. 0/24"
}

variable "subnet_private_endpoint" {
  description = "Private endpoint subnet CIDR"
  type        = string
  default     = "10.0.40.0/24"
}

# AKS
variable "aks_node_count" {
  description = "Initial number of AKS nodes"
  type        = number
  default     = 3
}

variable "aks_node_vm_size" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D4s_v3"
}

variable "aks_min_count" {
  description = "Minimum nodes for autoscaling"
  type        = number
  default     = 3
}

variable "aks_max_count" {
  description = "Maximum nodes for autoscaling"
  type        = number
  default     = 10
}

# Database
variable "postgresql_sku" {
  description = "PostgreSQL SKU"
  type        = string
  default     = "GP_Standard_D4s_v3"
}

variable "postgresql_storage_mb" {
  description = "PostgreSQL storage in MB"
  type        = number
  default     = 262144 # 256 GB
}

variable "postgresql_admin_username" {
  description = "PostgreSQL administrator username"
  type        = string
  default     = "psqladmin"
  sensitive   = true
}

variable "redis_sku" {
  description = "Redis cache SKU"
  type        = string
  default     = "Premium"
}

variable "redis_capacity" {
  description = "Redis cache capacity (0-6 for Premium)"
  type        = number
  default     = 2 # P2
}

# API Management
variable "apim_sku" {
  description = "API Management SKU"
  type        = string
  default     = "Premium_1"
}

variable "apim_publisher_name" {
  description = "API Management publisher name"
  type        = string
  default     = "Healthcare Platform"
}

variable "apim_publisher_email" {
  description = "API Management publisher email"
  type        = string
  default     = "admin@healthcare.example.com"
}

# Allow list for management access
variable "admin_ip_whitelist" {
  description = "List of IPs allowed for admin access"
  type        = list(string)
  default     = [] # Add your IPs here
}