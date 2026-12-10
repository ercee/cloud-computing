terraform {
  required_version = ">= 1.8"
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.20" }
    azuread = { source = "hashicorp/azuread", version = "~> 3.0" }
  }
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "sttfstatedea73b"
    container_name       = "tfstate"
    key                  = "azure.tfstate"
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy = true
    }
  }
  subscription_id     = var.subscription_id
  storage_use_azuread = true
}

data "azurerm_client_config" "me" {}

data "terraform_remote_state" "aws" {
  backend = "s3"
  config = {
    bucket = "tfstate-672487257541-eu-west-1"
    key    = "aws/terraform.tfstate"
    region = "eu-west-1"
  }
}

locals {
  aws = data.terraform_remote_state.aws.outputs
  swa = "https://${azurerm_static_web_app.web.default_host_name}"
}

resource "azurerm_resource_group" "main" {
  name     = "rg-study-notes"
  location = var.location
}

# ---------- Front end ----------
resource "azurerm_static_web_app" "web" {
  name                = "swa-study-notes"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.swa_location
  sku_tier            = "Free"
  sku_size            = "Free"
}

# ---------- Entra ID app registration ----------
resource "azuread_application" "app" {
  display_name     = "study-notes"
  sign_in_audience = "AzureADMyOrg"

  api {
    requested_access_token_version = 2
    oauth2_permission_scope {
      id                         = "6a5b5f0c-5d3e-4f3b-9d0a-2f6f3d1c7a11"
      value                      = "access_as_user"
      type                       = "User"
      admin_consent_display_name = "Access Study Notes"
      admin_consent_description  = "Call the Study Notes API as the user"
      user_consent_display_name  = "Access Study Notes"
      user_consent_description   = "Call the Study Notes API on your behalf"
    }
  }

  single_page_application {
    redirect_uris = ["${local.swa}/", "http://localhost:4280/"]
  }

  # The identifier URI is managed by azuread_application_identifier_uri.
  lifecycle {
    ignore_changes = [identifier_uris]
  }
}

resource "azuread_application_identifier_uri" "app" {
  application_id = azuread_application.app.id
  identifier_uri = "api://${azuread_application.app.client_id}"
}

resource "azuread_service_principal" "app" {
  client_id = azuread_application.app.client_id
}

# ---------- Key Vault ----------
resource "azurerm_key_vault" "kv" {
  name                       = "kv-snotes-${var.suffix}"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  tenant_id                  = data.azurerm_client_config.me.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
}

resource "azurerm_role_assignment" "deployer_kv" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.me.object_id
}

resource "azurerm_role_assignment" "gha_kv" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = azuread_service_principal.gha.object_id
}

resource "azurerm_key_vault_secret" "aws_key_id" {
  name         = "aws-access-key-id"
  value        = local.aws.api_access_key_id
  key_vault_id = azurerm_key_vault.kv.id
  depends_on = [
    azurerm_role_assignment.deployer_kv,
    azurerm_role_assignment.gha_kv,
  ]
}

resource "azurerm_key_vault_secret" "aws_secret" {
  name         = "aws-secret-access-key"
  value        = local.aws.api_secret_access_key
  key_vault_id = azurerm_key_vault.kv.id
  depends_on = [
    azurerm_role_assignment.deployer_kv,
    azurerm_role_assignment.gha_kv,
  ]
}

# ---------- API (Functions, Flex Consumption) ----------
resource "azurerm_storage_account" "func" {
  name                            = "stfunc${var.suffix}"
  resource_group_name             = azurerm_resource_group.main.name
  location                        = azurerm_resource_group.main.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
}

resource "azurerm_storage_container" "deploy" {
  name                  = "deployments"
  storage_account_id    = azurerm_storage_account.func.id
  container_access_type = "private"
}

resource "azurerm_service_plan" "func" {
  name                = "plan-study-notes"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  os_type             = "Linux"
  sku_name            = "FC1"
}

resource "azurerm_function_app_flex_consumption" "api" {
  name                = "func-study-notes-${var.suffix}"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  service_plan_id     = azurerm_service_plan.func.id
  https_only          = true

  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.func.primary_blob_endpoint}${azurerm_storage_container.deploy.name}"
  storage_authentication_type = "StorageAccountConnectionString"
  storage_access_key          = azurerm_storage_account.func.primary_access_key

  runtime_name           = "node"
  runtime_version        = "20"
  maximum_instance_count = 40
  instance_memory_in_mb  = 2048

  identity {
    type = "SystemAssigned"
  }

  site_config {
    cors {
      allowed_origins = [local.swa, "http://localhost:4280"]
    }
  }

  app_settings = {
    TENANT_ID       = data.azurerm_client_config.me.tenant_id
    API_AUDIENCE    = azuread_application.app.client_id
    AWS_REGION_NAME = "eu-west-1"
    UPLOAD_BUCKET   = local.aws.bucket
    TABLE_NAME      = local.aws.table
    AWS_KEY_ID      = "@Microsoft.KeyVault(SecretUri=${azurerm_key_vault_secret.aws_key_id.versionless_id})"
    AWS_SECRET_KEY  = "@Microsoft.KeyVault(SecretUri=${azurerm_key_vault_secret.aws_secret.versionless_id})"
  }
}

resource "azurerm_role_assignment" "func_kv" {
  scope                = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_function_app_flex_consumption.api.identity[0].principal_id
}
