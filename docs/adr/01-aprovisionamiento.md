# ADR-01: Herramienta de Aprovisionamiento (Laboratorio y Nube)

* **Fecha:** 2026-12-05
* **Responsable:** Integrante C (Córdoba / Hipervisor / Nube)
* **Estado:** Aceptado

## 1. Contexto
Grupo Sierra Verde Agroindustrial requiere reconstruir desde cero tanto sus 4 máquinas virtuales locales (Debian 13 y Windows Server 2025) sobre VirtualBox como su infraestructura en Azure for Students, desde un único punto de entrada (`make up`) y con destrucción limpia (`make destroy`).

## 2. Opciones consideradas
1. **OpenTofu (para Azure) + Vagrant (para VirtualBox):**
   * *Ventajas:* OpenTofu es 100% declarativo, mantiene estado (`.tfstate`), permite `tofu destroy` limpio en Azure y es software libre; Vagrant tiene soporte nativo maduro para VirtualBox, discos adicionales y comunicador WinRM para Windows Server 2025.
   * *Desventajas:* Se usan dos herramientas en la capa de aprovisionamiento (orquestadas juntas en el `Makefile`).
2. **Scripts imperativos de `VBoxManage` + `az cli` en Bash:**
   * *Ventajas:* Sin dependencias adicionales aparte de las CLIs.
   * *Desventajas:* Imperativo, difícil de mantener idempotente, propenso a errores al destruir recursos parciales y sin archivo de estado.
3. **Pulumi:**
   * *Ventajas:* Soporta múltiples proveedores con lenguajes de programación.
   * *Desventajas:* Curva de aprendizaje mayor y dependencia de backend de estado externo.

## 3. Criterios de comparación
* Idempotencia y ciclo completo `crear -> destruir`.
* Compatibilidad real con VirtualBox (incluyendo Windows Server 2025) y con Azure for Students.
* Facilidad de mantenimiento por cualquier integrante del equipo.

## 4. Decisión
Se adopta **Vagrant + VirtualBox** para `aprovisionamiento/lab/` y **OpenTofu** para `aprovisionamiento/nube/`, unificados bajo `Makefile`.

## 5. Consecuencias aceptadas
* El archivo `.tfstate` de OpenTofu debe excluirse de Git (`.gitignore`) y respaldarse de forma segura entre los integrantes.
* Se requiere preparar o referenciar una box base de Windows Server 2025 con soporte WinRM para VirtualBox.

## 6. Fuentes consultadas
* Documentación oficial de OpenTofu (`opentofu.org/docs`)
* Documentación oficial de Vagrant + VirtualBox Provider (`developer.hashicorp.com/vagrant`)

**Firma:** ___________________________ (Integrante C)
