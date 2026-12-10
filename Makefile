.PHONY: up destroy test

up:
	@echo "=== 1. Aprovisionando maquinas virtuales locales y nube ==="
	bash aprovisionamiento/local/crear_vms.sh
	export ARM_SUBSCRIPTION_ID=$$(az account show --query id -o tsv) && tofu -chdir=aprovisionamiento/nube init && tofu -chdir=aprovisionamiento/nube apply -auto-approve
	@echo "=== 2. Aplicando configuracion idempotente con Ansible ==="
	bash aprovisionamiento/local/correr_ansible.sh
	@echo "=== INFRAESTRUCTURA COMPLETA DESPLEGADA ==="

destroy:
	@echo "=== 1. Destruyendo recursos en la nube ==="
	export ARM_SUBSCRIPTION_ID=$$(az account show --query id -o tsv) && tofu -chdir=aprovisionamiento/nube destroy -auto-approve
	@echo "=== 2. Destruyendo maquinas virtuales locales ==="
	bash aprovisionamiento/local/destruir_vms.sh
	rm -f /tmp/nexo_nube_ip.ini
	@echo "=== ENTORNO DESTRUIDO LIMPIAMENTE ==="

test:
	@echo "=== Ejecutando prueba de idempotencia (debe dar changed=0) ==="
	bash aprovisionamiento/local/correr_ansible.sh
