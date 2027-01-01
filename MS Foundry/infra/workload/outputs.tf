output "storage_account_name" {
  description = "Gemeinsamer Storage fuer Function und spaeteres Foundry"
  value       = azapi_resource.shared_storage.name
}

output "deployment_container_url" {
  description = "Privater Container fuer Flex-Consumption-Deployment-Pakete"
  value       = "https://${var.storage_account_name}.blob.core.windows.net/${var.deployment_container_name}"
}

output "function_app_name" {
  description = "Name der Function App"
  value       = azapi_resource.function.name
}

output "function_test_url" {
  description = "HTTP-Testendpoint hinter obligatorischer Entra-ID-Anmeldung"
  value       = "https://${azapi_resource.function.output.properties.defaultHostName}/api/whoami"
}

output "entra_application_client_id" {
  description = "Client-ID der Entra-App-Registration fuer Easy Auth"
  value       = azuread_application.function_auth.client_id
}

output "function_host_identity_client_id" {
  description = "Client-ID der Function-Host-Identity"
  value       = azurerm_user_assigned_identity.function_host.client_id
}

output "private_endpoint_ids" {
  description = "Resource-IDs aller Private Endpoints nach logischem Schluessel"
  value = merge(
    { for key, endpoint in azurerm_private_endpoint.pre_function : key => endpoint.id },
    { function = azurerm_private_endpoint.function.id }
  )
}
