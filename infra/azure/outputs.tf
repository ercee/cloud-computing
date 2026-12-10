output "swa_url" {
  value = local.swa
}

output "swa_name" {
  value = azurerm_static_web_app.web.name
}

output "function_app" {
  value = azurerm_function_app_flex_consumption.api.name
}

output "function_url" {
  value = "https://${azurerm_function_app_flex_consumption.api.default_hostname}"
}

output "client_id" {
  value = azuread_application.app.client_id
}

output "tenant_id" {
  value = data.azurerm_client_config.me.tenant_id
}

output "key_vault" {
  value = azurerm_key_vault.kv.name
}

output "gha_client_id" {
  value = azuread_application.gha.client_id
}
