output "resource_group" {
  value = data.azurerm_resource_group.main.name
}

output "storage_account_name" {
  value = azurerm_storage_account.main.name
}

output "storage_endpoint" {
  value = azurerm_storage_account.main.primary_blob_endpoint
}
