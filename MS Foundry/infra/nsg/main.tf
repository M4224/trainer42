data "azurerm_resource_group" "central" {
  name = var.resource_group_name
}

data "azurerm_virtual_network" "shared" {
  name                = var.vnet_name
  resource_group_name = data.azurerm_resource_group.central.name
}

data "azurerm_subnet" "runner" {
  name                 = var.runner_subnet_name
  virtual_network_name = data.azurerm_virtual_network.shared.name
  resource_group_name  = data.azurerm_resource_group.central.name
}

data "azurerm_subnet" "functions" {
  name                 = var.functions_subnet_name
  virtual_network_name = data.azurerm_virtual_network.shared.name
  resource_group_name  = data.azurerm_resource_group.central.name
}

resource "azurerm_network_security_group" "runner" {
  name                = var.runner_nsg_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.central.name
  tags                = var.tags

  security_rule {
    name                       = "DenyAllInbound"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_security_group" "functions" {
  name                = var.functions_nsg_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.central.name
  tags                = var.tags

  # Vorerst keine eigenen Regeln. Die Azure-Standardregeln bleiben aktiv.
  # Eine restriktive Outbound-Matrix folgt nach der Abhängigkeitsinventur.
}

resource "azurerm_subnet_network_security_group_association" "runner" {
  subnet_id                 = data.azurerm_subnet.runner.id
  network_security_group_id = azurerm_network_security_group.runner.id
}

resource "azurerm_subnet_network_security_group_association" "functions" {
  subnet_id                 = data.azurerm_subnet.functions.id
  network_security_group_id = azurerm_network_security_group.functions.id
}
