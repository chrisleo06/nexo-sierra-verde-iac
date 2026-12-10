#!/usr/bin/env bash
# Crea y arranca cor-win01 (Windows Server 2025) de forma 100% desatendida en VirtualBox
set -euo pipefail

VM_NAME="nexo-cor-win01"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${SCRIPT_DIR}/.win2025"
VDI_PATH="${WORK_DIR}/${VM_NAME}.vdi"
UNATTEND_ISO="${WORK_DIR}/unattend.iso"

# Si la VM ya existe, solo asegurar que esté encendida (idempotente)
if VBoxManage showvminfo "${VM_NAME}" >/dev/null 2>&1; then
  echo "==> La VM ${VM_NAME} ya existe."
  if ! VBoxManage list runningvms | grep -q "\"${VM_NAME}\""; then
    VBoxManage startvm "${VM_NAME}" --type headless
  fi
  exit 0
fi

# Buscar ISO de Windows Server 2025 (Microsoft suele nombrarla *SERVER_EVAL* o *26100* o *2025*)
WIN_ISO="${WIN2025_ISO:-}"
if [ -z "${WIN_ISO}" ]; then
  WIN_ISO=$(find "${HOME}/Descargas" "${HOME}/Downloads" -maxdepth 2 \( -iname "*2025*.iso" -o -iname "*SERVER_EVAL*.iso" -o -iname "*26100*.iso" \) 2>/dev/null | head -n 1 || true)
fi

if [ -z "${WIN_ISO}" ] || [ ! -f "${WIN_ISO}" ]; then
  echo "ERROR: No se encontró la ISO de Windows Server 2025 en ~/Descargas ni ~/Downloads."
  echo "Pasa la ruta con: WIN2025_ISO=/ruta/archivo.iso $0"
  exit 1
fi

if ! command -v genisoimage >/dev/null 2>&1; then
  echo "ERROR: Falta 'genisoimage'. Instálalo con: sudo apt install -y genisoimage"
  exit 1
fi

# Obtener contraseña de Administrador desde variable WINRM_PASSWORD o archivo .vault_pass (sin guardarla en Git)
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
WIN_PASS="${WINRM_PASSWORD:-}"
if [ -z "${WIN_PASS}" ] && [ -f "${REPO_ROOT}/.vault_pass" ]; then
  WIN_PASS="$(tr -d '\r\n' < "${REPO_ROOT}/.vault_pass")"
fi
if [ -z "${WIN_PASS}" ]; then
  echo "ERROR: Define WINRM_PASSWORD o crea ${REPO_ROOT}/.vault_pass antes de ejecutar."
  exit 1
fi

mkdir -p "${WORK_DIR}"
sed "s|__WINRM_PASSWORD__|${WIN_PASS}|g" "${SCRIPT_DIR}/autounattend.xml" > "${WORK_DIR}/autounattend.xml"
cp "${SCRIPT_DIR}/scripts/bootstrap_winrm.ps1" "${WORK_DIR}/bootstrap_winrm.ps1"
genisoimage -quiet -J -r -V "UNATTEND" -o "${UNATTEND_ISO}" "${WORK_DIR}/autounattend.xml" "${WORK_DIR}/bootstrap_winrm.ps1"

# Detectar interfaz Host-Only con red 10.10.0.0/16 (ej. vboxnet1 creada por Vagrant)
HOSTONLY_IF=$(VBoxManage list hostonlyifs | awk '/^Name:/{n=$2} /^IPAddress:.*10\.10\./{print n; exit}')
if [ -z "${HOSTONLY_IF}" ]; then
  HOSTONLY_IF=$(VBoxManage list hostonlyifs | awk '/^Name:/ {print $2; exit}')
fi
if [ -z "${HOSTONLY_IF}" ]; then
  VBoxManage hostonlyif create >/dev/null
  HOSTONLY_IF=$(VBoxManage list hostonlyifs | awk '/^Name:/ {print $2; exit}')
fi

OS_TYPE="Windows2022_64"
if VBoxManage list ostypes | grep -q "Windows2025_64"; then
  OS_TYPE="Windows2025_64"
fi

echo "==> Creando VM ${VM_NAME} (${OS_TYPE}) con instalación desatendida..."
VBoxManage createvm --name "${VM_NAME}" --ostype "${OS_TYPE}" --register
VBoxManage modifyvm "${VM_NAME}" --memory 3072 --cpus 2 --vram 32 --boot1 disk --boot2 dvd --nic1 nat --nic2 hostonly --hostonlyadapter2 "${HOSTONLY_IF}"

VBoxManage createmedium disk --filename "${VDI_PATH}" --size 40960 --format VDI
VBoxManage storagectl "${VM_NAME}" --name "SATA" --add sata --controller IntelAhci
VBoxManage storageattach "${VM_NAME}" --storagectl "SATA" --port 0 --device 0 --type hdd --medium "${VDI_PATH}"
VBoxManage storageattach "${VM_NAME}" --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium "${WIN_ISO}"
VBoxManage storageattach "${VM_NAME}" --storagectl "SATA" --port 2 --device 0 --type dvddrive --medium "${UNATTEND_ISO}"

VBoxManage startvm "${VM_NAME}" --type gui
echo "==> ${VM_NAME} iniciada. Windows Server 2025 se instalará automáticamente (~10-15 min) y activará WinRM en 10.10.30.10."
