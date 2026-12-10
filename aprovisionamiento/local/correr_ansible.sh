#!/usr/bin/env bash
set -euo pipefail

AZURE_IP=$(tofu -chdir=aprovisionamiento/nube output -raw public_ip)
AZURE_FQDN=$(tofu -chdir=aprovisionamiento/nube output -raw fqdn)
STORAGE_ACC=$(tofu -chdir=aprovisionamiento/nube output -raw storage_account_name)
STORAGE_CONT=$(tofu -chdir=aprovisionamiento/nube output -raw storage_container_name)

RG=$(az storage account list --query "[?name=='${STORAGE_ACC}'].resourceGroup | [0]" -o tsv)
STORAGE_KEY=$(az storage account keys list -g "$RG" -n "$STORAGE_ACC" --query '[0].value' -o tsv)
EXPIRA=$(date -u -d "+30 days" '+%Y-%m-%dT00:00Z')
SAS_TOKEN=$(az storage container generate-sas \
  --account-name "$STORAGE_ACC" \
  --name "$STORAGE_CONT" \
  --account-key "$STORAGE_KEY" \
  --permissions racwl \
  --expiry "$EXPIRA" \
  --https-only \
  -o tsv)
BLOB_SAS_URL="https://${STORAGE_ACC}.blob.core.windows.net/${STORAGE_CONT}?${SAS_TOKEN}"

cat << INV > /tmp/nexo_nube_ip.ini
[nube]
nube-traza ansible_host=${AZURE_IP}
INV

ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook \
  -i ansible/inventory/hosts.ini \
  -i /tmp/nexo_nube_ip.ini \
  ansible/site.yml \
  --vault-password-file .vault_pass \
  -e "azure_public_ip=${AZURE_IP}" \
  -e "azure_fqdn=${AZURE_FQDN}" \
  -e "azure_storage_account=${STORAGE_ACC}" \
  -e "vault_azure_storage_key=${STORAGE_KEY}" \
  -e "vault_blob_sas_url=${BLOB_SAS_URL}"
