# Runbook de Recuperación ante Desastres — NEXO como Código

> **Regla del simulacro:** Ninguna recuperación debe requerir configuración manual dentro de los servidores. Todo se reconstruye con el código del repositorio desde WSL.

## Targets principales del `Makefile`
* `make up`: aprovisiona las 4 VMs locales en VMware Workstation Pro, aplica OpenTofu en Azure (exportando `ARM_SUBSCRIPTION_ID` automáticamente) y ejecuta `aprovisionamiento/local/correr_ansible.sh`.
* `make test`: re-ejecuta `aprovisionamiento/local/correr_ansible.sh` para comprobar idempotencia (`changed=0`) o corregir deriva de configuración.
* `make destroy`: destruye los recursos de Azure vía OpenTofu, destruye las VMs locales y limpia `/tmp/nexo_nube_ip.ini`.

## Procedimientos de recuperación por componente

| Componente | Cómo se detecta la falla (Zabbix) | Comando de reconstrucción | RTO medido |
| :--- | :--- | :--- | :--- |
| **Infraestructura completa / VM de sede (Lab)** | Host inaccesible (`Zabbix agent is not available`) + alerta por correo | `make up` (o `make test` si la VM ya fue recreada) | *Por medir* |
| **Despliegue en la Nube (Azure)** | `nube-traza` caído + falla en check HTTPS | `make up` y restaurar BD con `/opt/portal/restore_trazabilidad.sh <archivo>` (o desde Coatepec: `/usr/local/sbin/restaurar_trazabilidad.sh --nube --si ultimo`) | *Por medir* |
| **Zabbix Stack (Córdoba Mon)** | Contenedor detenido / Web 8080 sin respuesta | `cd ansible && ansible-playbook site.yml --vault-password-file ../.vault_pass --tags monitoreo` | *Por medir* |
| **Nodo Windows Server 2025** | Agente Windows caído / unidad `Z:` desmontada | `cd ansible && ansible-playbook site.yml --vault-password-file ../.vault_pass --tags windows` | *Por medir* |
| **Contenedor Keycloak / DNS / LDAP (Xalapa)** | Fallo en endpoint `/realms/sierraverde` o resolución `sierraverde.test` | `cd ansible && ansible-playbook site.yml --vault-password-file ../.vault_pass --tags xalapa` | *Por medir* |
| **Configuración DNS o Correo (Coatepec)** | Fallo de entrega SMTP/DKIM o deriva en configuración | `cd ansible && ansible-playbook site.yml --vault-password-file ../.vault_pass --tags coatepec` (o `make test`) | *Por medir* |
| **Disco de arreglo RAID (Coatepec)** | Alerta `nexo.raid.degradado > 0` en Zabbix y correo a `alertas@sierraverde.test` | Reemplazar disco virtual, agregarlo al arreglo con `mdadm --manage /dev/md0 --add /dev/sdX` y revalidar con `make test` | *Por medir* |
