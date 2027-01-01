terraform {
  required_version = ">= 1.9.0, < 2.0.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.10"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.13"
    }
    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.10"
    }
  }
}

provider "azurerm" {
  features {}

  # Resource Provider muessen einmalig durch einen Administrator registriert werden.
  resource_provider_registrations = "none"
  storage_use_azuread             = true
}

provider "azapi" {
  skip_provider_registration = true
}

provider "azuread" {}
