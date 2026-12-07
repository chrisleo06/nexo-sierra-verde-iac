# ADR-04: Proveedor de Nube Pública y Conectividad

* **Fecha:** 2026-12-05
* **Responsable:** Integrante C (Nube Pública)
* **Estado:** Aceptado

## 1. Contexto
El Portal de Trazabilidad de lotes debe desplegarse en una nube pública con URL HTTPS funcional, conectado de forma segura con el laboratorio on-premise (`10.10.0.0/16`) y con respaldo en almacenamiento de objetos, usando exclusivamente créditos educativos y destruyendo todo al cierre.

## 2. Opciones consideradas
1. **Microsoft Azure (Azure for Students) + WireGuard:**
   * *Ventajas:* Créditos gratuitos de \$100 USD sin tarjeta de crédito; incluye VM económica (`Standard_B1s`), IP pública estática con DNS (`*.cloudapp.azure.com`) y Azure Blob Storage en el mismo grupo de recursos, lo que garantiza un `tofu destroy` atómico.
   * *Desventajas:* Requiere cuidar la cuota regional de vCPUs de la suscripción estudiantil.
2. **AWS Academy Learner Lab:**
   * *Ventajas:* Amplia documentación de Terraform/OpenTofu.
   * *Desventajas:* Las sesiones de AWS Academy caducan cada 4 horas y rotan credenciales temporales, lo que dificulta las pruebas continuas y la defensa en vivo.

## 3. Criterios de comparación
* Disponibilidad de créditos educativos sin interrupción de sesión.
* Latencia desde México (`northcentralus`, dentro de las regiones habilitadas para la suscripción) y costo mensual estimado.
* Facilidad de túnel seguro hacia el laboratorio detrás de NAT.

## 4. Decisión
Se elige **Azure for Students** (región `northcentralus`, VM `Standard_B1s` + Azure Blob Storage LRS) conectado mediante **túnel WireGuard** (`10.10.40.0/24`).
* **Costo estimado mensual (si operara 24/7):** ~\$10–15 USD/mes (cubierto por créditos; al destruirse al cierre el costo real es mínimo).
* **Riesgo de dependencia:** Se mitiga manteniendo la lógica de la aplicación en contenedores Podman portables y el aprovisionamiento en OpenTofu.

## 5. Fuentes consultadas
* Azure for Students Pricing & Limits (`azure.microsoft.com`)
* WireGuard Quickstart (`wireguard.com/quickstart`)

**Firma:** ___________________________ (Integrante C)
