# NEXO como Código — Grupo Sierra Verde Agroindustrial S.A. de C.V.

Repositorio de Infraestructura como Código (IaC) para el aprovisionamiento, configuración idempotente y recuperación automatizada de las sedes de Grupo Sierra Verde Agroindustrial (Proyecto Integrador Final - LICIC FEI UV).

## 1. Contrato de Red y Direccionamiento (`10.10.0.0/16`)

* **Dominio interno:** `sierraverde.test`
* **Base DN (OpenLDAP):** `dc=sierraverde,dc=test`
* **Unidades Organizacionales (OUs):** `ou=Xalapa`, `ou=Coatepec`, `ou=Cordoba`, `ou=Huatusco`, `ou=Usuarios`, `ou=Grupos`

| Sede / Plano | Hostname (FQDN) | IP Fija | Sistema Operativo | Responsable | Servicios |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Xalapa (Corp)** | `xal-corp01.sierraverde.test` | `10.10.10.10` | Debian 13 | Integrante A | DNS (Bind9), OpenLDAP, Keycloak (contenedor) |
| **Coatepec** | `coa-srv01.sierraverde.test` | `10.10.20.10` | Debian 13 | Integrante B | Correo Postfix/Dovecot (SPF/DKIM/DMARC), RAID `mdadm`, NAS (Samba/NFS) |
| **Córdoba (Win)** | `cor-win01.sierraverde.test` | `10.10.30.10` | Windows Server 2025 | Integrante C | Cliente NAS Windows, Agente Zabbix |
| **Córdoba (Mon)** | `cor-mon01.sierraverde.test` | `10.10.30.20` | Debian 13 | Integrante C | Zabbix Server + Web + BD (contenedores) |
| **Nube (Azure)** | `nube-traza.sierraverde.test` | `10.10.40.10` (Túnel) | Ubuntu/Debian Cloud | Integrante C | Portal Trazabilidad + BD (contenedores) + Blob Storage |

## 2. Usuarios de Prueba (OpenLDAP / SSO)

Todos los servicios integrados con autenticación centralizada y SSO deben validar contra estas cuentas:

* `admin.ti` — Administrador de TI (acceso total a portal, Zabbix y correo)
* `operador.lotes` — Operador de planta (acceso a portal de trazabilidad, correo y recurso NAS)
* `auditor.sv` — Auditor externo (acceso de consulta para validación)

## 3. Estructura de Trabajo por Integrante

Cada integrante desarrolla exclusivamente dentro de su carpeta asignada para evitar conflictos en Git:

* **Integrante A:** `aprovisionamiento/local/` y `ansible/roles/xalapa_base/`
* **Integrante B:** `ansible/roles/coatepec_srv/`
* **Integrante C:** `aprovisionamiento/nube/`, `ansible/roles/cordoba_win/`, `ansible/roles/cordoba_mon/` y `ansible/roles/nube_portal/`

## 4. Prerrequisitos del Nodo de Control (WSL)

El despliegue se ejecuta desde **WSL (Ubuntu/Debian)** controlando **VMware Workstation Pro** (4 VMs locales) y **Azure** mediante OpenTofu + Azure CLI:

1. **Herramientas del sistema y Python:**
   ```bash
   sudo apt update && sudo apt install -y ansible python3-winrm python3-requests-ntlm python3-passlib
   ```
   Además deben estar instalados en el `PATH`:
   * `tofu` (OpenTofu >= 1.6)
   * `az` (Azure CLI autenticado con `az login` sobre la suscripción educativa)
   * Llave SSH pública en `~/.ssh/id_ed25519.pub` (o la ruta configurada en `aprovisionamiento/nube/terraform.tfvars`)

2. **Colecciones de Ansible requeridas:**
   ```bash
   ansible-galaxy collection install ansible.posix community.general ansible.windows
   ```

3. **Variables y secretos locales (fuera de Git):**
   * Crear `.vault_pass` en la raíz del repositorio con la clave maestra del equipo (ignorado por Git).
   * Copiar `aprovisionamiento/nube/terraform.tfvars.example` a `aprovisionamiento/nube/terraform.tfvars` (ignorado por Git) y ajustar `allowed_ssh_cidr` y `ssh_public_key_path` (`location = "northcentralus"`, `vm_size = "Standard_B2als_v2"`).

## 5. Punto de Entrada Único (Targets del `Makefile`)

* **Construir toda la infraestructura desde cero** (VMs locales en VMware + recursos en Azure con OpenTofu + configuración Ansible con inyección dinámica de IP, FQDN y credenciales de Azure Blob):
  ```bash
  make up
  ```
* **Validar idempotencia** (re-ejecuta Ansible sobre el entorno desplegado; debe reportar `changed=0`):
  ```bash
  make test
  ```
* **Destruir limpiamente la infraestructura** (elimina recursos de Azure con OpenTofu, VMs locales y el inventario temporal `/tmp/nexo_nube_ip.ini`):
  ```bash
  make destroy
  ```

### Validaciones sin levantar infraestructura
```bash
cd ansible && ansible-playbook site.yml --syntax-check --vault-password-file ../.vault_pass && cd ..
make -n up
bash pruebas/verificar_secretos.sh
```
