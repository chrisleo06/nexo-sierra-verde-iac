#!/usr/bin/env bash
set -euo pipefail

RAIZ_REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
INVENTARIO="${RAIZ_REPO}/ansible/inventory/hosts.ini"

VMRUN="/mnt/c/Program Files (x86)/VMware/VMware Workstation/vmrun.exe"
VDISK="/mnt/c/Program Files (x86)/VMware/VMware Workstation/vmware-vdiskmanager.exe"
LEASES_NAT="/mnt/c/ProgramData/VMware/vmnetdhcp.leases"

PLANTILLA_DEBIAN_WIN='D:\VMs\plantillas\plantilla-debian13\plantilla-debian13.vmx'
PLANTILLA_WIN_WIN='C:\VMs\plantillas\plantilla-win2025\plantilla-win2025.vmx'
CLAVE_ROOT_DEBIAN="SierraVerde2026!"
LLAVE_SSH="${HOME}/.ssh/id_ed25519"

if [[ ! -d "/mnt/d/VMs" ]]; then
  echo "ERROR: /mnt/d/VMs no esta montado en WSL. Ejecuta primero:"
  echo "  sudo mkdir -p /mnt/d && sudo mount -t drvfs D: /mnt/d"
  exit 1
fi

mkdir -p /mnt/d/VMs/nexo /mnt/c/VMs/nexo

obtener_ip_host() {
  local nombre="$1"
  local ip
  ip="$(awk -v h="$nombre" '$1 == h {
    for (i = 2; i <= NF; i++) {
      if ($i ~ /^ansible_host=/) {
        sub(/^ansible_host=/, "", $i)
        print $i
        exit
      }
    }
  }' "$INVENTARIO")"
  if [[ -z "$ip" ]]; then
    echo "ERROR: No se encontro ansible_host para ${nombre} en ${INVENTARIO}" >&2
    exit 1
  fi
  echo "$ip"
}

ajustar_ram_vmx() {
  local vmx_wsl="$1"
  local ram_mb="$2"
  local tmp_vmx
  tmp_vmx="$(mktemp)"
  if grep -q '^memsize = ' "$vmx_wsl"; then
    sed "s/^memsize = .*/memsize = \"${ram_mb}\"/" "$vmx_wsl" > "$tmp_vmx"
  else
    cat "$vmx_wsl" > "$tmp_vmx"
    echo "memsize = \"${ram_mb}\"" >> "$tmp_vmx"
  fi
  cat "$tmp_vmx" > "$vmx_wsl"
  rm -f "$tmp_vmx"
}

agregar_discos_raid() {
  local dir_wsl="$1"
  local dir_win="$2"
  local vmx_wsl="$3"

  if grep -q '^scsi0:1\.present' "$vmx_wsl"; then
    echo "  -> Discos RAID ya adjuntos en coa-srv01."
    return
  fi

  echo "  -> Creando 2 discos SCSI de 5 GB para RAID en coa-srv01..."
  [[ -f "${dir_wsl}/raid1.vmdk" ]] || "$VDISK" -c -s 5GB -a lsilogic -t 0 "${dir_win}\\raid1.vmdk" >/dev/null
  [[ -f "${dir_wsl}/raid2.vmdk" ]] || "$VDISK" -c -s 5GB -a lsilogic -t 0 "${dir_win}\\raid2.vmdk" >/dev/null

  cat << 'RAIDEOF' >> "$vmx_wsl"
scsi0:1.present = "TRUE"
scsi0:1.fileName = "raid1.vmdk"
scsi0:2.present = "TRUE"
scsi0:2.fileName = "raid2.vmdk"
RAIDEOF
}

vm_encendida() {
  local vmx_win="$1"
  "$VMRUN" -T ws list 2>/dev/null | tr -d '\r' | grep -Fqi "$vmx_win"
}

esperar_puerto() {
  local nombre="$1"
  local ip="$2"
  local puerto="$3"
  echo "  -> Esperando ${nombre} (${ip}:${puerto})..."
  for _ in $(seq 1 45); do
    if nc -z -w 2 "$ip" "$puerto" >/dev/null 2>&1; then
      echo "  -> ${nombre} respondiendo en ${ip}:${puerto}."
      return 0
    fi
    sleep 4
  done
  echo "ERROR: Tiempo agotado esperando a ${nombre} en ${ip}:${puerto}." >&2
  exit 1
}

obtener_ip_nat() {
  local vmx_wsl="$1"
  local vmx_win="$2"
  local ip=""

  ip="$("$VMRUN" -T ws getGuestIPAddress "$vmx_win" 2>/dev/null | tr -d '\r' | grep -Eo '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' || true)"
  if [[ -n "$ip" && "$ip" != 127.* && "$ip" != 169.254.* ]]; then
    echo "$ip"
    return 0
  fi

  local mac
  mac="$(tr -d '\r' < "$vmx_wsl" | awk -F'"' '/^ethernet0\.(generatedAddress|address) = / {print tolower($2); exit}')"
  if [[ -n "$mac" && -f "$LEASES_NAT" ]]; then
    ip="$(tr -d '\r' < "$LEASES_NAT" | awk -v m="$mac" '
      /^lease / { cur=$2 }
      tolower($0) ~ ("hardware ethernet " m ";") { found=cur }
      END { if (found) print found }
    ')"
    if [[ -n "$ip" ]]; then
      echo "$ip"
      return 0
    fi
  fi
  return 1
}

preparar_debian() {
  local nombre="$1"
  local ram_mb="$2"
  local con_raid="$3"
  local ip_host
  ip_host="$(obtener_ip_host "$nombre")"

  local dir_wsl="/mnt/d/VMs/nexo/${nombre}"
  local vmx_wsl="${dir_wsl}/${nombre}.vmx"
  local dir_win="D:\\VMs\\nexo\\${nombre}"
  local vmx_win="${dir_win}\\${nombre}.vmx"

  echo "=== Preparando ${nombre} (${ip_host}) ==="
  if [[ ! -f "$vmx_wsl" ]]; then
    echo "  -> Clonando desde plantilla-debian13..."
    "$VMRUN" -T ws clone "$PLANTILLA_DEBIAN_WIN" "$vmx_win" linked -cloneName="$nombre"
    ajustar_ram_vmx "$vmx_wsl" "$ram_mb"
    if [[ "$con_raid" == "si" ]]; then
      agregar_discos_raid "$dir_wsl" "$dir_win" "$vmx_wsl"
    fi
  else
    echo "  -> Clon ya existente, reutilizando ${vmx_win}."
  fi

  if ! vm_encendida "$vmx_win"; then
    echo "  -> Encendiendo ${nombre}..."
    "$VMRUN" -T ws start "$vmx_win" nogui
  fi

  if nc -z -w 2 "$ip_host" 22 >/dev/null 2>&1; then
    echo "  -> ${nombre} ya responde en ${ip_host}:22."
    return 0
  fi

  local script_red
  script_red="set -e
hostnamectl set-hostname '${nombre}'
if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i 's/^127\.0\.1\.1.*/127.0.1.1\t${nombre}.sierraverde.test ${nombre}/' /etc/hosts
else
  echo -e '127.0.1.1\t${nombre}.sierraverde.test ${nombre}' >> /etc/hosts
fi
mkdir -p /etc/network/interfaces.d
grep -q 'interfaces.d' /etc/network/interfaces || echo 'source /etc/network/interfaces.d/*' >> /etc/network/interfaces
cat << 'NETEOF' > /etc/network/interfaces.d/ens34
auto ens34
iface ens34 inet static
    address ${ip_host}/16
NETEOF
ip link set ens34 up
ip addr replace ${ip_host}/16 dev ens34
"

  echo "  -> Esperando acceso SSH (NAT) o VMware Tools en ${nombre}..."
  local configurado="no"
  local ip_nat=""
  for _ in $(seq 1 40); do
    ip_nat="$(obtener_ip_nat "$vmx_wsl" "$vmx_win" || true)"
    if [[ -n "$ip_nat" ]] && nc -z -w 2 "$ip_nat" 22 >/dev/null 2>&1; then
      echo "  -> Configurando ${nombre} (${ip_host}/16) via SSH en ${ip_nat}..."
      if ssh -i "$LLAVE_SSH" -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o ConnectTimeout=5 "debian@${ip_nat}" "sudo bash -s" <<< "$script_red"; then
        configurado="si"
        break
      fi
    fi

    if "$VMRUN" -T ws checkToolsState "$vmx_win" 2>/dev/null | tr -d '\r' | grep -qi "running"; then
      echo "  -> Configurando ${nombre} (${ip_host}/16) via VMware Tools..."
      if "$VMRUN" -T ws -gu root -gp "$CLAVE_ROOT_DEBIAN" runScriptInGuest "$vmx_win" /bin/bash "$script_red"; then
        configurado="si"
        break
      fi
    fi
    sleep 3
  done

  if [[ "$configurado" != "si" ]]; then
    echo "ERROR: No se pudo configurar la red de ${nombre} (sin SSH por NAT ni VMware Tools)." >&2
    exit 1
  fi

  esperar_puerto "$nombre" "$ip_host" 22
}

preparar_windows() {
  local nombre="cor-win01"
  local ip_host
  ip_host="$(obtener_ip_host "$nombre")"

  local vmx_wsl="/mnt/c/VMs/nexo/${nombre}/${nombre}.vmx"
  local vmx_win="C:\\VMs\\nexo\\${nombre}\\${nombre}.vmx"

  echo "=== Preparando ${nombre} (${ip_host}) ==="
  if [[ ! -f "$vmx_wsl" ]]; then
    echo "  -> Clonando desde plantilla-win2025..."
    "$VMRUN" -T ws clone "$PLANTILLA_WIN_WIN" "$vmx_win" linked -cloneName="$nombre"
  else
    echo "  -> Clon ya existente, reutilizando ${vmx_win}."
  fi

  if ! vm_encendida "$vmx_win"; then
    echo "  -> Encendiendo ${nombre}..."
    "$VMRUN" -T ws start "$vmx_win" nogui
  fi

  esperar_puerto "$nombre" "$ip_host" 5986
}

preparar_debian "xal-corp01" 2560 "no"
preparar_debian "coa-srv01"  2048 "si"
preparar_debian "cor-mon01"  2048 "no"
preparar_windows

echo "=== Las 4 VMs locales estan encendidas y listas para Ansible ==="
