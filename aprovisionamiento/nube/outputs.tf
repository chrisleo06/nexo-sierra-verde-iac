output "public_ip" {
  description = "IP pública de la VM del Portal en Azure"
  value       = azurerm_public_ip.portal.ip_address
}

output "fqdn" {
  description = "FQDN público de Azure para certificado HTTPS automático"
  value       = azurerm_public_ip.portal.fqdn
}

output "storage_account_name" {
  description = "Nombre de la cuenta de Azure Blob Storage para respaldos"
  value       = azurerm_storage_account.respaldos.name
}

output "storage_container_name" {
  description = "Contenedor Blob para respaldos"
  value       = azurerm_storage_container.respaldos.name
}

output "blob_sas_url" {
  description = "URL SAS con permisos rwl para respaldos de Coatepec y Portal"
  value       = "https://${azurerm_storage_account.respaldos.name}.blob.core.windows.net/${azurerm_storage_container.respaldos.name}${data.azurerm_storage_account_blob_container_sas.respaldos.sas}"
  sensitive   = true
}
