.PHONY: up destroy test

up:
	@echo "=== 1. Aprovisionando maquinas virtuales locales y nube ==="
	bash aprovisionamiento/local/crear_vms.sh
	tofu -chdir=aprovisionamiento/nube init && tofu -chdir=aprovisionamiento/nube apply -auto-approve
	@echo "=== 2. Aplicando configuracion idempotente con Ansible ==="
	ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --vault-password-file .vault_pass
	@echo "=== INFRAESTRUCTURA COMPLETA DESPLEGADA ==="

destroy:
	@echo "=== 1. Destruyendo recursos en la nube ==="
	tofu -chdir=aprovisionamiento/nube destroy -auto-approve
	@echo "=== 2. Destruyendo maquinas virtuales locales ==="
	bash aprovisionamiento/local/destruir_vms.sh
	@echo "=== ENTORNO DESTRUIDO LIMPIAMENTE ==="

test:
	@echo "=== Ejecutando prueba de idempotencia (debe dar changed=0) ==="
	ANSIBLE_CONFIG=ansible/ansible.cfg ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --vault-password-file .vault_pass
