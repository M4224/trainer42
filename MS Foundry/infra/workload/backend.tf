terraform {
  backend "azurerm" {
    resource_group_name  = "pj-cs-p-rg"
    storage_account_name = "pjcspsacc"
    container_name       = "tfstate"
    key                  = "ms-foundry/workload.tfstate"
    use_azuread_auth     = true
  }
}
