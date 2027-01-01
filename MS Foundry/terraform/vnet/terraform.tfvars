resource_group_name = "pj-cs-p-rg"
location            = "swedencentral"
vnet_name           = "pj-cs-p-vnet"
vnet_address_space  = ["10.42.0.0/16"]

subnets = {
  runner = {
    name             = "pj-cs-p-runner-snet"
    address_prefixes = ["10.42.10.0/26"]
    delegation       = null
  }

  functions = {
    name             = "pj-cs-p-func-snet"
    address_prefixes = ["10.42.20.0/26"]
    delegation       = "Microsoft.App/environments"
  }

  private_endpoints = {
    name             = "pj-cs-p-pe-snet"
    address_prefixes = ["10.42.30.0/26"]
    delegation       = null
  }
}
