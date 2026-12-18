# =============================================================================
#  Acme Corp: storage for backups, customer data and public assets.
#
#  Written quickly by the platform team and shipped straight to production.
#  Nobody reviewed it. Nobody scanned it.
# =============================================================================

terraform {
  required_version = ">= 1.5"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

provider "azurerm" {
  features {}
  # Subscription: export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
}

locals {
  tags = {
    workshop = "devsecops"
    student  = var.prefix
  }
}

# Your resource group, created by Terraform.
resource "azurerm_resource_group" "main" {
  name     = "${var.prefix}-sec-rg"
  location = var.location
  tags     = local.tags
  lifecycle {
    ignore_changes = [tags["created-on"]] # stamped by an Azure Policy
  }
}

resource "random_string" "suffix" {
  length  = 4
  special = false
  upper   = false
}

resource "azurerm_storage_account" "main" {
  name                     = "acme${var.prefix}${random_string.suffix.result}"
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"

  # Anyone on the internet can reach the account's endpoint.
  public_network_access = "Enabled"

  # Phase 4 (Fix): with hardened = true, containers may no longer be made public,
  # and access keys / SAS tokens stop working (Entra ID auth only). That single
  # flip breaks every step of the attack chain at once.
  allow_nested_items_to_be_public = var.hardened ? false : true
  shared_access_key_enabled       = var.hardened ? false : true

  # Phase 4 (Fix): require SAS tokens to carry an expiration policy. With
  # shared_access_key_enabled = false the account issues no SAS at all, but the
  # policy must be declared for the account to be compliant.
  sas_policy {
    expiration_period = "00.01:00:00" # DD.HH:MM:SS — 1 hour
    expiration_action = "Log"
  }

  tags = local.tags
  lifecycle {
    ignore_changes = [tags["created-on"]] # stamped by an Azure Policy
  }
}

# Terraform state backups. Locked down, apart from "backup jobs" that hold a token.
resource "azurerm_storage_container" "tfstate" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

# Customer exports for the finance team. Private.
resource "azurerm_storage_container" "customers" {
  name                  = "customers"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = "private"
}

# Marketing assets for partners. Public, so partners don't need a login.
# Phase 4 (Fix): hardened = true makes this private like the others.
resource "azurerm_storage_container" "public_assets" {
  name                  = "public-assets"
  storage_account_id    = azurerm_storage_account.main.id
  container_access_type = var.hardened ? "private" : "container"
}
