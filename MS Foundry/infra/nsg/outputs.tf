output "runner_nsg_id" {
  description = "Resource-ID der Runner-NSG"
  value       = azurerm_network_security_group.runner.id
}

output "functions_nsg_id" {
  description = "Resource-ID der Functions-NSG"
  value       = azurerm_network_security_group.functions.id
}

output "runner_association_id" {
  description = "Resource-ID der NSG-Zuordnung zum Runner-Subnet"
  value       = azurerm_subnet_network_security_group_association.runner.id
}

output "functions_association_id" {
  description = "Resource-ID der NSG-Zuordnung zum Functions-Subnet"
  value       = azurerm_subnet_network_security_group_association.functions.id
}
