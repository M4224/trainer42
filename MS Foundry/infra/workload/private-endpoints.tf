locals {
  private_dns_zones = {
    blob  = "privatelink.blob.core.windows.net"
    queue = "privatelink.queue.core.windows.net"
    table = "privatelink.table.core.windows.net"
    file  = "privatelink.file.core.windows.net"
    vault = "privatelink.vaultcore.azure.net"
    sites = "privatelink.azurewebsites.net"
  }

  pre_function_endpoints = {
    tfstate_blob = {
      name               = "pj-cs-p-tfstate-pe"
      target_id          = data.azurerm_storage_account.state.id
      subresource_name   = "blob"
      private_dns_zone   = "blob"
    }
    shared_blob = {
      name               = "pj-cs-p-mfst-pe-blob"
      target_id          = azapi_resource.shared_storage.id
      subresource_name   = "blob"
      private_dns_zone   = "blob"
    }
    shared_queue = {
      name               = "pj-cs-p-mfst-pe-queue"
      target_id          = azapi_resource.shared_storage.id
      subresource_name   = "queue"
      private_dns_zone   = "queue"
    }
    shared_table = {
      name               = "pj-cs-p-mfst-pe-table"
      target_id          = azapi_resource.shared_storage.id
      subresource_name   = "table"
      private_dns_zone   = "table"
    }
    shared_file = {
      name               = "pj-cs-p-mfst-pe-file"
      target_id          = azapi_resource.shared_storage.id
      subresource_name   = "file"
      private_dns_zone   = "file"
    }
    key_vault = {
      name               = "pj-cs-p-kv-pe"
      target_id          = data.azurerm_key_vault.shared.id
      subresource_name   = "vault"
      private_dns_zone   = "vault"
    }
  }
}

resource "azurerm_private_dns_zone" "this" {
  for_each            = local.private_dns_zones
  name                = each.value
  resource_group_name = data.azurerm_resource_group.network.name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "this" {
  for_each              = local.private_dns_zones
  name                  = "${data.terraform_remote_state.vnet.outputs.vnet_name}-link"
  resource_group_name   = data.azurerm_resource_group.network.name
  private_dns_zone_name = azurerm_private_dns_zone.this[each.key].name
  virtual_network_id    = data.terraform_remote_state.vnet.outputs.vnet_id
  registration_enabled  = false
  tags                  = var.tags
}

resource "azurerm_private_endpoint" "pre_function" {
  for_each            = local.pre_function_endpoints
  name                = each.value.name
  resource_group_name = data.azurerm_resource_group.network.name
  location            = var.location
  subnet_id           = data.terraform_remote_state.vnet.outputs.subnet_ids["private_endpoints"]
  tags                = var.tags

  private_service_connection {
    name                           = "${each.value.name}-conn"
    private_connection_resource_id = each.value.target_id
    subresource_names              = [each.value.subresource_name]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.this[each.value.private_dns_zone].id]
  }
}

# Die Function wird erst nach Storage-/Key-Vault-Endpoints erstellt. Ihr eigener
# Endpoint folgt danach, damit kein Dependency-Zyklus entsteht.
resource "azurerm_private_endpoint" "function" {
  name                = "pj-cs-p-func-pe"
  resource_group_name = data.azurerm_resource_group.network.name
  location            = var.location
  subnet_id           = data.terraform_remote_state.vnet.outputs.subnet_ids["private_endpoints"]
  tags                = var.tags

  private_service_connection {
    name                           = "pj-cs-p-func-pe-conn"
    private_connection_resource_id = azapi_resource.function.id
    subresource_names              = ["sites"]
    is_manual_connection           = false
  }

  private_dns_zone_group {
    name                 = "default"
    private_dns_zone_ids = [azurerm_private_dns_zone.this["sites"].id]
  }
}
