# Runbook de Recuperación ante Desastres — NEXO como Código

> **Regla del simulacro:** Ninguna recuperación debe requerir configuración manual dentro de los servidores. Todo se reconstruye con el código del repositorio.

| Componente | Cómo se detecta la falla (Zabbix) | Comando de reconstrucción | RTO medido |
| :--- | :--- | :--- | :--- |
| **VM completa de una sede (Lab)** | Host inaccesible (`Zabbix agent is not available`) | `make up-lab && make provision` | *Por medir* |
| **Despliegue en la Nube (Azure)** | `nube-traza` caído + falla en check HTTPS | `make up-nube && make provision` + `/opt/portal/restore_trazabilidad.sh <archivo>` | *Por medir* |
| **Zabbix Stack (Córdoba Mon)** | Contenedor detenido / Web 8080 sin respuesta | `cd ansible && ansible-playbook site.yml --tags monitoreo` | *Por medir* |
| **Nodo Windows Server 2025** | Agente Windows caído / NAS desmontado | `cd ansible && ansible-playbook site.yml --tags windows` | *Por medir* |
| **Contenedor Keycloak (Xalapa)** | Fallo en endpoint `/realms/sierraverde` | `cd ansible && ansible-playbook site.yml --tags xalapa` | *Por medir* |
| **Disco de arreglo RAID (Coatepec)** | Alerta de degradación `mdadm` en Zabbix | Procedimiento documentado por Integrante B (`coatepec_srv`) | *Por medir* |
