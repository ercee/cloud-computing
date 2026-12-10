# GitHub Actions OIDC identity for this subscription and tenant.
data "azurerm_subscription" "current" {}

data "azurerm_storage_account" "state" {
  name                = "sttfstatedea73b"
  resource_group_name = "rg-tfstate"
}

resource "azuread_application" "gha" {
  display_name = "study-notes-github-actions"
}

resource "azuread_service_principal" "gha" {
  client_id = azuread_application.gha.client_id
}

resource "azuread_application_federated_identity_credential" "main" {
  application_id = azuread_application.gha.id
  display_name   = "github-main"
  issuer         = "https://token.actions.githubusercontent.com"
  audiences      = ["api://AzureADTokenExchange"]
  subject        = "repo:ercee@5452108/cloud-computing@1491739719:ref:refs/heads/main"
}

resource "azuread_application_federated_identity_credential" "pr" {
  application_id = azuread_application.gha.id
  display_name   = "github-pull-request"
  issuer         = "https://token.actions.githubusercontent.com"
  audiences      = ["api://AzureADTokenExchange"]
  subject        = "repo:ercee@5452108/cloud-computing@1491739719:pull_request"
}

resource "azurerm_role_assignment" "gha_contributor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Contributor"
  principal_id         = azuread_service_principal.gha.object_id
}

resource "azurerm_role_assignment" "gha_rbac" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "User Access Administrator"
  principal_id         = azuread_service_principal.gha.object_id
}

resource "azurerm_role_assignment" "gha_state" {
  scope                = data.azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azuread_service_principal.gha.object_id
}

# Lets the pipeline manage the Entra app registration in this stack.
resource "azuread_directory_role" "app_admin" {
  display_name = "Application Administrator"
}

resource "azuread_directory_role_assignment" "gha" {
  role_id             = azuread_directory_role.app_admin.template_id
  principal_object_id = azuread_service_principal.gha.object_id
}
