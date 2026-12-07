#!/usr/bin/env bash
# Audita el repositorio e historial de Git buscando secretos o archivos de estado expuestos
set -euo pipefail

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "Aviso: Este directorio aún no es un repositorio Git inicializado."
  exit 0
fi

echo "==> Buscando archivos prohibidos en el historial de Git..."
BAD_FILES=$(git log --all --name-only --pretty=format: | grep -E '\.(tfstate|pem|key|ova|vmdk|vdi)$|^\.vault_pass$' | sort -u || true)
if [ -n "$BAD_FILES" ]; then
  echo "ERROR: Se encontraron archivos prohibidos en el historial:"
  echo "$BAD_FILES"
  exit 1
fi

echo "==> Buscando patrones de contraseñas o llaves privadas en el historial..."
if git log -p --all | grep -E 'BEGIN (RSA|OPENSSH|EC) PRIVATE KEY|AKIA[0-9A-Z]{16}' >/dev/null; then
  echo "ERROR: Posible llave privada o credencial expuesta en el historial de Git."
  exit 1
fi

echo "OK: Sin secretos ni archivos de estado detectados en el historial."
