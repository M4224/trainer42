output "vnet_id" {
  description = "Resource-ID des Shared VNet"
  value       = azurerm_virtual_network.shared.id
}

output "vnet_name" {
  description = "Name des Shared VNet"
  value       = azurerm_virtual_network.shared.name
}

output "subnet_ids" {
  description = "Resource-IDs der Subnets nach logischem Schluessel"
  value       = { for key, subnet in azurerm_subnet.this : key => subnet.id }
}

output "functions_subnet_id" {
  description = "Subnet-ID fuer die spaetere Flex-Consumption-VNet-Integration"
  value       = azurerm_subnet.this["functions"].id
}
