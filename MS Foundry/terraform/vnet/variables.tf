variable "resource_group_name" {
  description = "Name der vorhandenen Central-Services-Resource-Group"
  type        = string
}

variable "location" {
  description = "Azure-Region fuer das VNet und alle Subnets"
  type        = string
}

variable "vnet_name" {
  description = "Name des Shared VNet"
  type        = string
}

variable "vnet_address_space" {
  description = "Adressraum des Shared VNet"
  type        = list(string)
}

variable "subnets" {
  description = "Subnets mit optionaler Service-Delegierung"
  type = map(object({
    name             = string
    address_prefixes = list(string)
    delegation       = optional(string)
  }))
}

variable "tags" {
  description = "Einheitliche Tags fuer alle erstellten Ressourcen"
  type        = map(string)
  default = {
    project      = "pj"
    environment  = "p"
    domain       = "cs"
    "managed-by" = "terraform"
  }
}
