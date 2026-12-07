# Declaración de Uso de Fuentes y Herramientas de IA

## 1. Fuentes técnicas consultadas
* Documentación oficial de Ansible (`docs.ansible.com`), OpenTofu (`opentofu.org`), Vagrant (`developer.hashicorp.com/vagrant`), Podman (`podman.io`), Zabbix 7.0 (`zabbix.com/documentation`) y WireGuard (`wireguard.com`).

## 2. Uso de herramientas de Inteligencia Artificial
| Componente / Archivo | Herramienta de IA usada | Qué se generó / asistió | Cómo se verificó antes de integrar |
| :--- | :--- | :--- | :--- |
| `Makefile`, `aprovisionamiento/lab/`, `aprovisionamiento/nube/` | Asistente de IA | Estructura inicial de Vagrantfile, scripts de bootstrap y módulos OpenTofu | Ejecución de `vagrant up`, `tofu validate`, `tofu plan` y `tofu destroy` en laboratorio |
| `ansible/roles/common_zabbix_agent`, `cordoba_win`, `cordoba_mon`, `nube_portal` | Asistente de IA | Playbooks, plantillas Jinja2, Portal Flask + OIDC y script de respaldo | Ejecución doble de `ansible-playbook site.yml` verificando idempotencia (`changed=0`) y pruebas funcionales |
| `pruebas/carga_portal.js` y borradores de `docs/` | Asistente de IA | Script `k6` y estructura base de ADRs/Runbook | Ejecución real contra el portal y medición manual de RTO en simulacro |
