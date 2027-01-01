data "azurerm_client_config" "current" {}

data "azuread_client_config" "current" {}

data "terraform_remote_state" "vnet" {
  backend = "azurerm"

  config = {
    resource_group_name  = var.state_resource_group_name
    storage_account_name = var.state_storage_account_name
    container_name       = "tfstate"
    key                  = "ms-foundry/vnet.tfstate"
    use_azuread_auth     = true
  }
}

data "azurerm_resource_group" "workload" {
  name = var.workload_resource_group_name
}

data "azurerm_resource_group" "network" {
  name = var.network_resource_group_name
}

data "azurerm_storage_account" "state" {
  name                = var.state_storage_account_name
  resource_group_name = var.state_resource_group_name
}

data "azurerm_key_vault" "shared" {
  name                = var.key_vault_name
  resource_group_name = var.key_vault_resource_group_name
}

data "azurerm_log_analytics_workspace" "shared" {
  name                = var.log_analytics_workspace_name
  resource_group_name = var.log_analytics_resource_group_name
}
