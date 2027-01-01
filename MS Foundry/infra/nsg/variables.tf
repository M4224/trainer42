variable "resource_group_name" {
  description = "Name der vorhandenen Central-Services-Resource-Group"
  type        = string
}

variable "location" {
  description = "Azure-Region fuer die NSGs"
  type        = string
}

variable "vnet_name" {
  description = "Name des vorhandenen Shared VNet"
  type        = string
}

variable "runner_subnet_name" {
  description = "Name des vorhandenen Runner-Subnets"
  type        = string
}

variable "functions_subnet_name" {
  description = "Name des vorhandenen Functions-Integration-Subnets"
  type        = string
}

variable "runner_nsg_name" {
  description = "Name der Runner-NSG"
  type        = string
}

variable "functions_nsg_name" {
  description = "Name der Functions-NSG"
  type        = string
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
