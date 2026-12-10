terraform {
  required_version = ">= 1.6.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "none"
}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  common_tags = {
    proyecto = "nexo-sierraverde"
    entorno  = "educativo"
    sede     = "nube-traza"
  }
}

resource "azurerm_resource_group" "nexo" {
  name     = "rg-nexo-sierraverde"
  location = var.location
  tags     = local.common_tags
}

# Red virtual y subred en Azure
resource "azurerm_virtual_network" "nexo" {
  name                = "vnet-nexo-nube"
  address_space       = ["10.20.0.0/16"]
  location            = azurerm_resource_group.nexo.location
  resource_group_name = azurerm_resource_group.nexo.name
  tags                = local.common_tags
}

resource "azurerm_subnet" "nexo" {
  name                 = "snet-nexo-portal"
  resource_group_name  = azurerm_resource_group.nexo.name
  virtual_network_name = azurerm_virtual_network.nexo.name
  address_prefixes     = ["10.20.1.0/24"]
}

# IP pública estática con etiqueta DNS (*.cloudapp.azure.com) para certificado HTTPS válido
resource "azurerm_public_ip" "portal" {
  name                = "pip-nexo-portal"
  location            = azurerm_resource_group.nexo.location
  resource_group_name = azurerm_resource_group.nexo.name
  allocation_method   = "Static"
  sku                 = "Standard"
  domain_name_label   = "nexo-traza-${random_string.suffix.result}"
  tags                = local.common_tags
}

# Reglas de red mínimas (Principio de menor privilegio)
resource "azurerm_network_security_group" "portal" {
  name                = "nsg-nexo-portal"
  location            = azurerm_resource_group.nexo.location
  resource_group_name = azurerm_resource_group.nexo.name
  tags                = local.common_tags

  security_rule {
    name                       = "Allow-HTTP-ACME"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "80"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-HTTPS-Portal"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-WireGuard-Lab"
    priority                   = 120
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Udp"
    source_port_range          = "*"
    destination_port_range     = "51820"
    source_address_prefix      = var.allowed_ssh_cidr
    destination_address_prefix = "*"
  }

  security_rule {
    name                       = "Allow-SSH-Admin"
    priority                   = 130
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "22"
    source_address_prefix      = var.allowed_ssh_cidr
    destination_address_prefix = "*"
  }
}

resource "azurerm_network_interface" "portal" {
  name                = "nic-nexo-portal"
  location            = azurerm_resource_group.nexo.location
  resource_group_name = azurerm_resource_group.nexo.name
  tags                = local.common_tags

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.nexo.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.portal.id
  }
}

resource "azurerm_network_interface_security_group_association" "portal" {
  network_interface_id      = azurerm_network_interface.portal.id
  network_security_group_id = azurerm_network_security_group.portal.id
}

# VM económica en Azure for Students
resource "azurerm_linux_virtual_machine" "portal" {
  name                            = "vm-nexo-traza"
  resource_group_name             = azurerm_resource_group.nexo.name
  location                        = azurerm_resource_group.nexo.location
  size                            = var.vm_size
  admin_username                  = "azureuser"
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.portal.id]
  tags                            = local.common_tags

  admin_ssh_key {
    username   = "azureuser"
    public_key = file(pathexpand(var.ssh_public_key_path))
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

# Almacenamiento de objetos (Azure Blob) para respaldos de la BD de trazabilidad (U4)
resource "azurerm_storage_account" "respaldos" {
  name                     = "stnexorespaldos${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.nexo.name
  location                 = azurerm_resource_group.nexo.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  min_tls_version          = "TLS1_2"
  tags                     = local.common_tags
}

resource "azurerm_storage_container" "respaldos" {
  name                  = "respaldos-trazabilidad"
  storage_account_id    = azurerm_storage_account.respaldos.id
  container_access_type = "private"
}

data "azurerm_storage_account_blob_container_sas" "respaldos" {
  connection_string = azurerm_storage_account.respaldos.primary_connection_string
  container_name    = azurerm_storage_container.respaldos.name
  https_only        = true

  start  = "2026-12-01T00:00:00Z"
  expiry = "2027-02-01T00:00:00Z"

  permissions {
    read   = true
    add    = true
    create = true
    write  = true
    delete = false
    list   = true
  }
}
