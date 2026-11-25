#!/usr/bin/env bash
# Crea RG + Storage + container FUERA del state de Terraform (no se destruye con destroy del POC).
set -euo pipefail

LOCATION="${LOCATION:-westus2}"
RG_NAME="${RG_NAME:-rg-poc-tfstate}"
# Nombre global único (solo minúsculas/números, 3-24).
STORAGE_NAME="${STORAGE_NAME:-stpocghactionstf01}"
CONTAINER="${CONTAINER:-tfstate}"

echo "Subscription: $(az account show --query id -o tsv)"
echo "Creating RG $RG_NAME in $LOCATION ..."
az group create --name "$RG_NAME" --location "$LOCATION" -o table

echo "Creating storage $STORAGE_NAME ..."
az storage account create \
  --name "$STORAGE_NAME" \
  --resource-group "$RG_NAME" \
  --location "$LOCATION" \
  --sku Standard_LRS \
  --kind StorageV2 \
  --min-tls-version TLS1_2 \
  --allow-blob-public-access false \
  -o table

echo "Creating container $CONTAINER ..."
az storage container create \
  --name "$CONTAINER" \
  --account-name "$STORAGE_NAME" \
  --auth-mode login \
  -o table

echo
echo "OK. Backend sugerido:"
echo "  resource_group_name  = \"$RG_NAME\""
echo "  storage_account_name = \"$STORAGE_NAME\""
echo "  container_name       = \"$CONTAINER\""
echo "  key                  = \"poc/dev.terraform.tfstate\""
