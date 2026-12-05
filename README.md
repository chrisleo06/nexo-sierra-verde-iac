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

## 4. Punto de Entrada Único (Ejecución)

1. Crear el archivo `.vault_pass` en la raíz con la clave maestra compartida por el equipo (ignorado por Git).
2. Levantar toda la infraestructura desde cero:
   ```bash
   make up
