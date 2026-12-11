# ADR-02: Herramienta de configuración (Ansible)

**Estado:** Aceptada
**Fecha:** 2026-12-10
**Responsable:** Joshua Caballero Sordo, Integrante B (sede Coatepec)
**Capa:** Configuración

**Contexto**

Grupo Sierra Verde necesita que cada servidor se configure desde código y se pueda reconstruir sin pasos manuales. En Coatepec, coa-srv01 (Debian 13) concentra correo (Postfix, Dovecot, OpenDKIM), NAS (RAID1, Samba, NFS), respaldos a NAS y Azure Blob, agente Zabbix y firewall. El equipo también configura Windows Server (Córdoba) y la nube, por lo que la herramienta debe servir para ambos sistemas, repetirse sin efectos secundarios y manejar secretos sin exponerlos en Git.

**Opciones consideradas**

Ansible (sin agente, SSH para Linux y WinRM para Windows, roles y playbooks en YAML).

Salt (modelo maestro/minion con agente, YAML y Jinja).

Puppet (agente con catálogo declarativo propio).

cloud-init solo (configuración en el primer arranque).

Scripts bash (sin dependencias).

**Criterios de comparación**

Configura Linux y Windows con una sola herramienta.

Idempotencia: una segunda corrida no cambia nada.

Secretos: cifrado en el repositorio y fuera del historial.

Sin infraestructura extra (sin servidor maestro ni agente permanente).

Validación antes de aplicar y curva de aprendizaje para tres integrantes.

**Decisión**

Se usa Ansible. El rol `coatepec_srv` está dividido en tareas por servicio, con plantillas Jinja2 y handlers. Idempotencia: módulos con estado y `changed_when` explícito en los comandos; la segunda corrida debe terminar con `changed=0`. Secretos: `ansible-vault` con `vars/vault.yml` cifrado, `.vault_pass` ignorado por Git y llave DKIM guardada solo en el vault. Validación: `validate:` en las plantillas críticas (`nft -c`, `doveconf -n`, `openssl pkey`) y `ansible-lint` con perfil production.

**Consecuencias aceptadas**

El nodo de control necesita Ansible 2.15 o superior, las colecciones `ansible.posix` y `community.general`, y `passlib`.

Todo el equipo comparte una sola llave del vault; si se pierde o se filtra, hay que rotarla y recifrar.

Es un modelo de empuje: no detecta ni corrige cambios manuales hechos entre corridas.

La plantilla de Dovecot usa sintaxis 2.4, por lo que el rol exige Debian 13.

Los comandos de shell (por ejemplo `smbpasswd`) requieren lógica propia para ser idempotentes.

Puppet y Salt ofrecen control de estado continuo mediante agentes; se descarta por la escala del proyecto.

**Fuentes consultadas**

Documentación de Ansible: https://docs.ansible.com

Documentación de Salt Project: https://docs.saltproject.io

Documentación de Puppet: https://www.puppet.com/docs

Documentación de cloud-init: https://cloudinit.readthedocs.io

Documentación de Dovecot 2.4: https://doc.dovecot.org
