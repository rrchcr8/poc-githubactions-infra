terraform {
  required_version = ">= 1.6.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  # Remote state (RG/storage creados con scripts/bootstrap-tfstate.sh — NO forman parte de este state).
  backend "azurerm" {
    resource_group_name  = "rg-poc-tfstate"
    storage_account_name = "stpocghactionstf01"
    container_name       = "tfstate"
    key                  = "poc/dev.terraform.tfstate"
  }
}

provider "azurerm" {
  features {}
  # En suscripciones nuevas el default registra docenas de providers (lento / se cuelga).
  # Solo registramos lo que usa este POC: App Service + Storage.
  resource_provider_registrations = "none"
  resource_providers_to_register = [
    "Microsoft.Web",
    "Microsoft.Storage",
  ]
  # Local: az login. CI: azure/login (OIDC o SP).
}
