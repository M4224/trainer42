resource "azurerm_service_plan" "function" {
  name                = var.function_plan_name
  resource_group_name = data.azurerm_resource_group.workload.name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "FC1"
  tags                = var.tags
}

resource "azurerm_application_insights" "function" {
  name                = var.app_insights_name
  resource_group_name = data.azurerm_resource_group.workload.name
  location            = var.location
  workspace_id        = data.azurerm_log_analytics_workspace.shared.id
  application_type    = "web"
  tags                = var.tags
}

resource "azuread_application" "function_auth" {
  display_name     = var.entra_app_name
  sign_in_audience = "AzureADMyOrg"
  owners           = [data.azuread_client_config.current.object_id]

  web {
    redirect_uris = [
      "https://${var.function_app_name}.azurewebsites.net/.auth/login/aad/callback"
    ]
  }
}

resource "azuread_application_federated_identity_credential" "function_auth" {
  application_id = azuread_application.function_auth.id
  display_name   = "${var.function_app_name}-easy-auth"
  description    = "Easy Auth fuer ${var.function_app_name} mit der separaten Auth-Identity"
  audiences      = ["api://AzureADTokenExchange"]
  issuer         = "https://login.microsoftonline.com/${data.azurerm_client_config.current.tenant_id}/v2.0"
  subject        = azurerm_user_assigned_identity.function_auth.principal_id
}

# AzAPI verhindert die unerwuenschte Injektion eines unpraefixierten
# AzureWebJobsStorage-Connection-Strings durch den AzureRM-Provider.
resource "azapi_resource" "function" {
  type                       = "Microsoft.Web/sites@2024-04-01"
  name                       = var.function_app_name
  parent_id                  = data.azurerm_resource_group.workload.id
  location                   = var.location
  tags                       = var.tags
  schema_validation_enabled  = false
  response_export_values     = ["properties.defaultHostName"]

  identity {
    type = "UserAssigned"
    identity_ids = [
      azurerm_user_assigned_identity.function_host.id,
      azurerm_user_assigned_identity.function_auth.id
    ]
  }

  body = {
    kind = "functionapp,linux"
    properties = {
      serverFarmId            = azurerm_service_plan.function.id
      reserved                = true
      httpsOnly               = true
      publicNetworkAccess     = "Enabled"
      virtualNetworkSubnetId  = data.terraform_remote_state.vnet.outputs.subnet_ids["functions"]

      functionAppConfig = {
        deployment = {
          storage = {
            type  = "blobContainer"
            value = "https://${var.storage_account_name}.blob.core.windows.net/${var.deployment_container_name}"
            authentication = {
              type                           = "UserAssignedIdentity"
              userAssignedIdentityResourceId = azurerm_user_assigned_identity.function_host.id
            }
          }
        }
        runtime = {
          name    = var.runtime_name
          version = var.runtime_version
        }
        scaleAndConcurrency = {
          maximumInstanceCount = var.maximum_instance_count
          instanceMemoryMB     = 2048
        }
      }

      siteConfig = {
        minTlsVersion = "1.2"
        ftpsState     = "Disabled"
        appSettings = [
          {
            name  = "AzureWebJobsStorage__accountName"
            value = var.storage_account_name
          },
          {
            name  = "AzureWebJobsStorage__blobServiceUri"
            value = "https://${var.storage_account_name}.blob.core.windows.net"
          },
          {
            name  = "AzureWebJobsStorage__queueServiceUri"
            value = "https://${var.storage_account_name}.queue.core.windows.net"
          },
          {
            name  = "AzureWebJobsStorage__tableServiceUri"
            value = "https://${var.storage_account_name}.table.core.windows.net"
          },
          {
            name  = "AzureWebJobsStorage__credential"
            value = "managedidentity"
          },
          {
            name  = "AzureWebJobsStorage__clientId"
            value = azurerm_user_assigned_identity.function_host.client_id
          },
          {
            name  = "APPLICATIONINSIGHTS_CONNECTION_STRING"
            value = azurerm_application_insights.function.connection_string
          },
          {
            name  = "OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID"
            value = azurerm_user_assigned_identity.function_auth.client_id
          }
        ]
      }
    }
  }

  depends_on = [
    azapi_resource.deployment_container,
    azurerm_role_assignment.function_host_blobs,
    azurerm_role_assignment.function_host_queues,
    azurerm_role_assignment.function_host_tables,
    azurerm_private_endpoint.pre_function,
    azurerm_private_dns_zone_virtual_network_link.this
  ]
}

# authsettingsV2 wird von Azure automatisch mit der Function angelegt.
# Daher nur ihre Properties aktualisieren, nicht die Singleton-Ressource neu erstellen.
# Beim Destroy von azapi_update_resource bleiben diese Einstellungen in Azure bestehen.
resource "azapi_update_resource" "function_auth_settings" {
  type        = "Microsoft.Web/sites/config@2022-09-01"
  resource_id = "${azapi_resource.function.id}/config/authsettingsV2"

  body = {
    properties = {
      platform = {
        enabled = true
      }
      globalValidation = {
        requireAuthentication       = true
        unauthenticatedClientAction = "RedirectToLoginPage"
        redirectToProvider          = "azureActiveDirectory"
      }
      identityProviders = {
        azureActiveDirectory = {
          enabled = true
          registration = {
            clientId                 = azuread_application.function_auth.client_id
            clientSecretSettingName  = "OVERRIDE_USE_MI_FIC_ASSERTION_CLIENTID"
            openIdIssuer             = "https://login.microsoftonline.com/${data.azurerm_client_config.current.tenant_id}/v2.0"
          }
        }
      }
      login = {
        tokenStore = {
          enabled = true
        }
      }
      httpSettings = {
        requireHttps = true
      }
    }
  }

  depends_on = [
    azuread_application_federated_identity_credential.function_auth
  ]
}
