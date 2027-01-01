# AzAPI wird verwendet, damit Storage-Container per ARM angelegt werden und
# optionale /32-IP-Regeln nicht durch die AzureRM-Storage-Ressource verloren gehen.
resource "azapi_resource" "shared_storage" {
  type      = "Microsoft.Storage/storageAccounts@2023-05-01"
  name      = var.storage_account_name
  parent_id = data.azurerm_resource_group.workload.id
  location  = var.location
  tags      = var.tags

  body = {
    kind = "StorageV2"
    sku = {
      name = "Standard_LRS"
    }
    properties = {
      accessTier                   = "Hot"
      allowBlobPublicAccess        = false
      allowCrossTenantReplication  = false
      allowSharedKeyAccess         = false
      defaultToOAuthAuthentication = true
      isHnsEnabled                 = false
      minimumTlsVersion            = "TLS1_2"
      supportsHttpsTrafficOnly     = true

      # Uebergang: oeffentlicher Netzwerkpfad bleibt fuer kontrolliertes
      # Deployment bestehen, ist aber per Default-Deny gesperrt. Der vorhandene
      # State-Storage wird durch diesen Stack nicht veraendert.
      publicNetworkAccess = "Enabled"
      networkAcls = {
        bypass             = "AzureServices"
        defaultAction      = "Deny"
        ipRules            = [for cidr in var.cloud_shell_ip_rules : { action = "Allow", value = cidr }]
        virtualNetworkRules = []
      }
    }
  }
}

resource "azapi_resource" "blob_service" {
  type      = "Microsoft.Storage/storageAccounts/blobServices@2023-05-01"
  name      = "default"
  parent_id = azapi_resource.shared_storage.id

  body = {
    properties = {}
  }
}

resource "azapi_resource" "deployment_container" {
  type      = "Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01"
  name      = var.deployment_container_name
  parent_id = azapi_resource.blob_service.id

  body = {
    properties = {
      publicAccess = "None"
    }
  }
}

resource "azurerm_user_assigned_identity" "function_host" {
  name                = var.host_identity_name
  resource_group_name = data.azurerm_resource_group.workload.name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_user_assigned_identity" "function_auth" {
  name                = var.auth_identity_name
  resource_group_name = data.azurerm_resource_group.workload.name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "function_host_blobs" {
  scope                            = azapi_resource.shared_storage.id
  role_definition_name             = "Storage Blob Data Owner"
  principal_id                     = azurerm_user_assigned_identity.function_host.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "function_host_queues" {
  scope                            = azapi_resource.shared_storage.id
  role_definition_name             = "Storage Queue Data Contributor"
  principal_id                     = azurerm_user_assigned_identity.function_host.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "function_host_tables" {
  scope                            = azapi_resource.shared_storage.id
  role_definition_name             = "Storage Table Data Contributor"
  principal_id                     = azurerm_user_assigned_identity.function_host.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}
