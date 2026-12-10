#!/usr/bin/env bash
set -euo pipefail

VMRUN="/mnt/c/Program Files (x86)/VMware/VMware Workstation/vmrun.exe"

destruir_vm() {
  local nombre="$1"
  local vmx_win="$2"
  local dir_wsl="$3"

  echo "=== Eliminando ${nombre} ==="
  if [[ -d "$dir_wsl" ]]; then
    "$VMRUN" -T ws stop "$vmx_win" hard >/dev/null 2>&1 || true
    sleep 2
    "$VMRUN" -T ws deleteVM "$vmx_win" >/dev/null 2>&1 || true
    rm -rf "$dir_wsl"
    echo "  -> ${nombre} eliminada."
  else
    echo "  -> ${nombre} no existe, omitiendo."
  fi
}

destruir_vm "xal-corp01" 'D:\VMs\nexo\xal-corp01\xal-corp01.vmx' "/mnt/d/VMs/nexo/xal-corp01"
destruir_vm "coa-srv01"  'D:\VMs\nexo\coa-srv01\coa-srv01.vmx'   "/mnt/d/VMs/nexo/coa-srv01"
destruir_vm "cor-mon01"  'D:\VMs\nexo\cor-mon01\cor-mon01.vmx'   "/mnt/d/VMs/nexo/cor-mon01"
destruir_vm "cor-win01"  'C:\VMs\nexo\cor-win01\cor-win01.vmx'   "/mnt/c/VMs/nexo/cor-win01"

echo "=== Clones locales destruidos (plantillas intactas) ==="
