data "azurerm_resource_group" "central" {
  name = var.resource_group_name
}

resource "azurerm_virtual_network" "shared" {
  name                = var.vnet_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.central.name
  address_space       = var.vnet_address_space
  tags                = var.tags
}

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                 = each.value.name
  resource_group_name  = data.azurerm_resource_group.central.name
  virtual_network_name = azurerm_virtual_network.shared.name
  address_prefixes     = each.value.address_prefixes

  dynamic "delegation" {
    for_each = each.value.delegation == null ? [] : [each.value.delegation]

    content {
      name = "delegation"

      service_delegation {
        name    = delegation.value
        actions = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
      }
    }
  }
}
