# ADR-03: Plataforma de contenedores (Podman y podman-compose)

**Estado:** Aceptada
**Fecha:** 2026-12-10
**Responsable:** Austin Yael Martinez Cordoba, Integrante C (portal, monitoreo y nube), con el servicio de identidad de Christian Daniel Mora Hernandez, Integrante A
**Capa:** Contenedores

**Contexto**

El proyecto exige que al menos tres servicios corran en contenedores y que se levanten sin intervención manual. La infraestructura tiene tres máquinas con contenedores: xal-corp01 (Keycloak), cor-mon01 (Zabbix Server, Zabbix Web y PostgreSQL) y nube-traza en Azure (portal de trazabilidad, PostgreSQL y Caddy). Las VM locales tienen 2 GB de RAM, por lo que la plataforma debe ser ligera, instalarse con apt en Debian 13 y Ubuntu 24.04, y poder desplegarse desde Ansible de forma repetible.

**Opciones consideradas**

Docker con Compose: estándar de la industria, pero requiere un demonio con privilegios de root y su instalación en Debian 13 exige agregar un repositorio externo. Podman con podman-compose: sin demonio, disponible en los repositorios de Debian 13 y Ubuntu 24.04, y compatible con archivos compose. k3s (Kubernetes ligero): orquestación completa, pero agrega un plano de control y un consumo de memoria que las VM de 2 GB no justifican para tres stacks. Servicio administrado de la nube (por ejemplo Azure Container Apps): sin mantenimiento del motor, pero ata el portal al proveedor y no sirve para el laboratorio.

**Criterios de comparación**

Instalación desde repositorios oficiales de la distribución, consumo de recursos en VM de 2 GB, compatibilidad con archivos compose y con Ansible, funcionamiento en el laboratorio y en la nube con el mismo método, y riesgo de dependencia del proveedor.

**Decisión**

Se usa Podman con podman-compose en las tres máquinas. Cada stack se describe en un archivo compose generado por una plantilla de Ansible y se levanta con `podman-compose up -d`. Se ejecutan siete contenedores: sso-keycloak (Keycloak 26.0) en xal-corp01; zabbix-postgres, zabbix-server y zabbix-web (Zabbix 7.0 sobre PostgreSQL 16) en cor-mon01; y portal-db (PostgreSQL 16), portal-web (Flask con gunicorn, construido desde un Containerfile) y portal-caddy (HTTPS automático) en nube-traza. Los contenedores usan política de reinicio automático. Los datos persisten en volúmenes o carpetas del host (`/opt/zabbix/pgdata`, `/opt/portal/pgdata` y el volumen de Keycloak). El puerto 5432 de la base del portal se publica solo en la IP del túnel WireGuard.

No se contenedorizan los servicios que dependen del sistema operativo: BIND9 y OpenLDAP (resolución y autenticación base de todas las sedes), Postfix, Dovecot y OpenDKIM (puertos 25, 587 y 993, sockets LMTP y llaves en disco), el RAID con mdadm, Samba y NFS (acceso directo a dispositivos y permisos de archivos), WireGuard y nftables (red del host) y los agentes de Zabbix.

**Consecuencias aceptadas**

podman-compose es menos maduro que Docker Compose y Ansible detecta los cambios por la salida del comando, no por el estado del contenedor. Ansible ejecuta los contenedores como root, no en modo sin privilegios. Keycloak corre en modo `start-dev`, adecuado para el laboratorio y no para producción. La imagen de Zabbix usa la etiqueta móvil `alpine-7.0-latest`, así que una reconstrucción puede traer una versión menor distinta. Reconstruir requiere descargar imágenes desde internet. Solo la base del portal tiene respaldo automático; los datos de Zabbix y de Keycloak se regeneran con el código y se pierde su historial. No hay orquestación ni conmutación automática ante la caída de una máquina.

**Fuentes consultadas**

Documentación de Podman: https://docs.podman.io
Documentación de podman-compose: https://github.com/containers/podman-compose
Documentación de Docker Compose: https://docs.docker.com/compose
Documentación de k3s: https://docs.k3s.io
Documentación de Azure Container Apps: https://learn.microsoft.com/azure/container-apps
Keycloak en contenedores: https://www.keycloak.org/server/containers
Zabbix 7.0 en contenedores: https://www.zabbix.com/documentation/7.0/en/manual/installation/containers
