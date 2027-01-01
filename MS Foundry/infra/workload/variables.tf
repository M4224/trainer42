variable "location" {
  description = "Azure-Region fuer die Workload-Ressourcen"
  type        = string
  default     = "swedencentral"
}

variable "workload_resource_group_name" {
  description = "Resource Group fuer Storage, Function und Monitoring"
  type        = string
  default     = "pj-mf-p-rg"
}

variable "network_resource_group_name" {
  description = "Resource Group fuer VNet, Private Endpoints und Private DNS"
  type        = string
  default     = "pj-cs-p-rg"
}

variable "state_resource_group_name" {
  description = "Resource Group des Terraform-State-Storage"
  type        = string
  default     = "pj-cs-p-rg"
}

variable "state_storage_account_name" {
  description = "Vorhandener Terraform-State-Storage"
  type        = string
  default     = "pjcspsacc"
}

variable "key_vault_name" {
  description = "Vorhandener gemeinsam genutzter Key Vault"
  type        = string
  default     = "pj-cs-p-kv"
}

variable "key_vault_resource_group_name" {
  description = "Resource Group des gemeinsamen Key Vault"
  type        = string
  default     = "pj-cs-p-rg"
}

variable "log_analytics_workspace_name" {
  description = "Vorhandener Log-Analytics-Workspace"
  type        = string
  default     = "m42demo-logs"
}

variable "log_analytics_resource_group_name" {
  description = "Resource Group des Log-Analytics-Workspace"
  type        = string
  default     = "demo-monitoring"
}

variable "storage_account_name" {
  description = "Global eindeutiger Name des gemeinsamen Function-/Foundry-Storages"
  type        = string
  default     = "pjmfpstacc"
}

variable "deployment_container_name" {
  description = "Privater Blob-Container fuer Flex-Consumption-Deployment-Pakete"
  type        = string
  default     = "mf-func-deploy"
}

variable "function_app_name" {
  description = "Global eindeutiger Name der Function App"
  type        = string
  default     = "pj-mf-p-func"
}

variable "function_plan_name" {
  description = "Name des Flex-Consumption-Plans"
  type        = string
  default     = "pj-mf-p-func-plan"
}

variable "app_insights_name" {
  description = "Name der Application-Insights-Ressource"
  type        = string
  default     = "pj-mf-p-appi"
}

variable "host_identity_name" {
  description = "User-Assigned Identity fuer Function-Host und Storage"
  type        = string
  default     = "pj-mf-p-func-id"
}

variable "auth_identity_name" {
  description = "Separate User-Assigned Identity fuer Easy Auth"
  type        = string
  default     = "pj-mf-p-auth-id"
}

variable "entra_app_name" {
  description = "Name der Entra-App-Registration fuer die Function"
  type        = string
  default     = "pj-mf-p-func-auth"
}

variable "runtime_name" {
  description = "Flex-Consumption-Runtime"
  type        = string
  default     = "python"
}

variable "runtime_version" {
  description = "Version der Flex-Consumption-Runtime"
  type        = string
  default     = "3.13"
}

variable "maximum_instance_count" {
  description = "Maximale Zahl von Flex-Consumption-Instanzen"
  type        = number
  default     = 10
}

variable "cloud_shell_ip_rules" {
  description = "Optionale oeffentliche IPv4-CIDRs fuer direkten Storage-Datenzugriff, jeweils als /32"
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for cidr in var.cloud_shell_ip_rules : can(cidrhost(cidr, 0))])
    error_message = "Jeder Eintrag muss eine gueltige CIDR-Notation haben, zum Beispiel 203.0.113.10/32."
  }
}

variable "tags" {
  description = "Tags fuer alle tag-faehigen Ressourcen"
  type        = map(string)
  default = {
    project    = "pj"
    environment = "p"
    managed_by = "terraform"
  }
}
