# Rol `coatepec_srv` — Sede Coatepec (Integrante B)

Servidor `coa-srv01.sierraverde.test` (10.10.20.10, Debian 13). El rol configura:

- **Correo (U3):** Postfix + Dovecot 2.4 + OpenDKIM para `@sierraverde.test`, con SPF, DKIM y DMARC publicados por código en el Bind9 de Xalapa.
- **Almacenamiento (U4):** RAID 1 con `mdadm` (`/dev/sdb` y `/dev/sdc`) montado en `/srv/nas`, más un NAS Samba (Windows) y NFSv4 (Linux) con permisos por área.
- **Respaldos (U4):** respaldo automático de la BD del portal de trazabilidad hacia el NAS y Azure Blob, con un script de restauración probado.
- **Monitoreo (U1):** agente Zabbix con autorregistro y elementos propios (RAID degradado, edad del respaldo, cola de correo).
- **Firewall:** nftables que solo acepta conexiones desde 10.10.0.0/16.

La VM se crea con `aprovisionamiento/local/virtualbox/vbox_debian.sh`, a partir de la imagen cloud oficial de Debian 13 y cloud-init, sin instalador ni pasos manuales.

## Requisitos en la máquina de control

- VirtualBox 7.x.
- Ansible (ansible-core 2.15 o superior) con las colecciones de `collections.yml`.
- `passlib` (para generar los hashes de contraseñas). En Debian/Ubuntu: `sudo apt install python3-passlib`.
- `xorriso` (para crear el ISO de cloud-init). En Debian/Ubuntu: `sudo apt install xorriso`.
- Una llave SSH: `ssh-keygen -t ed25519`.
- **Linux y macOS:** permitir la red del laboratorio en VirtualBox. Agrega la línea `* 10.10.0.0/16` a `/etc/vbox/networks.conf` (con sudo).
- **Windows:** usar WSL para Ansible. El script detecta `VBoxManage.exe`. Pon `NEXO_VMS_DIR` en una ruta de Windows, por ejemplo `/mnt/c/nexo-vms`.

## Secretos

1. `cp vars/vault.yml.ejemplo vars/vault.yml`
2. Edita `vars/vault.yml` con los valores reales.
3. `ansible-vault encrypt --vault-password-file ../../../.vault_pass vars/vault.yml`
4. Antes de cada commit, comprueba con `head -1 vars/vault.yml` que la primera línea sea `$ANSIBLE_VAULT;1.1;AES256`.

Secretos que usa el rol:

- `vault_usuarios_default_pass`: contraseña común de `admin.ti`, `operador.lotes` y `auditor.sv`, la misma de OpenLDAP. La define A en el vault común `ansible/group_vars/all/vault.yml`.
- `vault_ldap_lector_pass`: contraseña de `cn=lector,dc=sierraverde,dc=test`. También está en el vault común de A.
- `vault_respaldo_db_password`: contraseña del usuario dueño de la BD del portal (la da C). Va en `vars/vault.yml` de este rol.
- `vault_blob_sas_url`: SAS a nivel contenedor de Azure Blob, con permisos rwl (salida de OpenTofu de C). Va en `vars/vault.yml` de este rol.
- Opcional: `vault_usuarios_password` (diccionario uid: contraseña) en `vars/vault.yml`. Tiene prioridad sobre la contraseña común; solo úsalo para probar sin el vault de A.

Mientras falten los secretos de A o C, el rol funciona igual: el correo usa el modo local, el respaldo queda instalado y avisa que le faltan datos, y los registros DNS quedan en un archivo local.

## Variables principales (defaults/main.yml)

- `correo_auth_modo`: `auto` (valor por defecto), `ldap` o `local`. En `auto` usa LDAP si 10.10.10.10:389 responde y hay contraseña del lector.
- `raid_discos`, `raid_nivel`: por defecto RAID 1 sobre `/dev/sdb` y `/dev/sdc`.
- `nas_areas` y `nas_usuarios`: áreas del NAS (produccion, calidad, comercial, ti) y qué usuario escribe en cada una. `auditor.sv` solo lee.
- `nfs_clientes`: IPs de los clientes Linux autorizados (por defecto xal-corp01 y cor-mon01).
- `respaldo_db_motor`: `postgresql` o `mariadb`, según lo que use C.
- `respaldo_cron_hora`, `respaldo_retencion_dias`: frecuencia y retención de los respaldos.
- `dns_inc_ruta`: archivo `$INCLUDE` que se escribe en Xalapa.
- `dns_publicar_mx`: `false` por defecto, porque el MX lo publica A.

## Lo que necesito de los otros integrantes

**Integrante A (Xalapa):**
- Al final de `db.sierraverde.test.j2`, la línea `$INCLUDE /etc/bind/zonas/coatepec_correo.inc`. Este rol crea `/etc/bind/zonas/`, escribe el archivo y recarga la zona.
- Como el rol de A corre antes, A debe crear ese archivo vacío si no existe (`force: no`). Sin él, Bind9 no carga la zona.
- A publica el MX (`mail.sierraverde.test` → 10.10.20.10). Este rol solo publica SPF, DKIM y DMARC.
- El vault común debe estar en `ansible/group_vars/all/vault.yml`. Si queda en `ansible/group_vars/vault.yml`, Ansible no lo carga.
- `uidNumber` de los usuarios LDAP iguales a los del NAS: admin.ti 20001, operador.lotes 20002, auditor.sv 20003.
- Que su `crear_vms.sh` llame a: `bash aprovisionamiento/local/virtualbox/vbox_debian.sh crear coa-srv01`
- Que su `destruir_vms.sh` llame a: `bash aprovisionamiento/local/virtualbox/vbox_debian.sh destruir coa-srv01`

**Integrante C (Córdoba y nube):**
- Usuario `respaldo` en la BD del portal, con permiso de leer y restaurar, accesible desde 10.10.20.10 por el túnel. Si usa PostgreSQL, que fije la imagen `postgres:17`: el `pg_dump` de Debian 13 es la versión 17 y no respalda servidores más nuevos.
- La SAS del contenedor `respaldos` de Azure Blob, como salida de OpenTofu.
- Que el extremo del túnel WireGuard en el laboratorio enrute 10.10.40.0/24 hacia coa-srv01.
- Corregir `site.yml`: el play de Zabbix usa `hosts: cordoba_mon`, pero el grupo del inventario se llama `cordoba_linux`.
- En Zabbix:
  - Acción de autorregistro con HostMetadata que contenga `nexo`.
  - Media type de correo: SMTP `10.10.20.10`, puerto 25, sin autenticación, remitente `zabbix@sierraverde.test`, destinatario `alertas@sierraverde.test`.
- Montar el NAS en Windows desde `\\10.10.20.10\nas` con el usuario `operador.lotes` (o `admin.ti`) y su contraseña del vault.

## Elementos para la plantilla de Zabbix

- `nexo.raid.degradado`: alerta si es mayor que 0.
- `nexo.raid.discos_activos`: alerta si es menor que 2.
- `nexo.respaldo.edad`: alerta si pasa de 25200 segundos (7 h, con respaldo cada 6 h).
- `nexo.respaldo.ultimo_rc`: alerta si es distinto de 0.
- `nexo.correo.cola`: alerta si es mayor que 50.
- `nexo.nas.montado`: alerta si es 0.
- De la plantilla estándar: `net.tcp.service[smtp]`, `net.tcp.port[,993]`, `net.tcp.port[,445]` y `proc.num[smbd]`.

## Ejecución

- Solo Coatepec: `ansible-playbook -i ansible/inventory/hosts.ini ansible/site.yml --limit coa-srv01 --vault-password-file .vault_pass`
- Por partes: agrega `--tags raid`, `nas`, `correo`, `dns`, `respaldos`, `zabbix` o `firewall`.
- Idempotencia: una segunda ejecución debe terminar con `changed=0`.

## Evidencias para el proyecto

Se ejecutan en coa-srv01 con `ssh debian@10.10.20.10`.

**RAID:**
- `cat /proc/mdstat`
- `sudo mdadm --detail /dev/md0`
- `df -h /srv/nas`

**NAS:**
- Desde Linux: `smbclient -L //10.10.20.10 -U operador.lotes`
- Desde Windows: `net use Z: \\10.10.20.10\nas /user:operador.lotes`
- Por NFS: `sudo mount -t nfs4 10.10.20.10:/srv/nas /mnt`

**Permisos por área:** `operador.lotes` no puede escribir en `comercial` ni en `ti`, y `auditor.sv` solo lee.

**Correo entre buzones:**
```
swaks --server 10.10.20.10 --port 587 --tls \
  --auth-user operador.lotes@sierraverde.test --auth-password '<contraseña>' \
  --from operador.lotes@sierraverde.test --to admin.ti@sierraverde.test
```

**DKIM válido:**
- `opendkim-testkey -d sierraverde.test -s coatepec -vvv` (consulta el DNS de Xalapa).
- Guarda el mensaje recibido (`/var/vmail/sierraverde.test/admin.ti/Maildir/new/*`) y ejecútale `dkimverify < mensaje`.

**MX, SPF y DMARC:**
- `dig @10.10.10.10 sierraverde.test MX`
- `dig @10.10.10.10 sierraverde.test TXT`
- `dig @10.10.10.10 _dmarc.sierraverde.test TXT`
- `dig @10.10.10.10 coatepec._domainkey.sierraverde.test TXT`

**Respaldo y restauración:**
- `sudo /usr/local/sbin/respaldo_trazabilidad.sh`
- `sudo /usr/local/sbin/restaurar_trazabilidad.sh --listar`
- `sudo /usr/local/sbin/restaurar_trazabilidad.sh --bd trazabilidad_prueba --si ultimo`

## Runbook de la sede Coatepec

Anota el RTO medido de cada caso en la tabla del runbook final.

**1. VM coa-srv01 destruida**
- Cómo se detecta: en Zabbix, el host coa-srv01 queda sin datos; llega una alerta de SMTP/IMAP caído.
- Reconstrucción:
  1. `bash aprovisionamiento/local/virtualbox/vbox_debian.sh reconstruir coa-srv01`
  2. `ansible-playbook ... --limit coa-srv01`
  3. Si se necesitan datos de la BD: `restaurar_trazabilidad.sh --nube --si ultimo`
- Nota: la llave DKIM se regenera y el rol la vuelve a publicar en Xalapa.
- RTO objetivo: 15 min.

**2. Falla un disco del RAID**
- Cómo se detecta: alerta `nexo.raid.degradado > 0`, correo de mdadm a admin.ti y `[U_]` en `/proc/mdstat`.
- Recuperación:
  1. `sudo mdadm /dev/md0 --fail /dev/sdX --remove /dev/sdX`
  2. Reemplaza el disco en VirtualBox, con la VM apagada: `VBoxManage storageattach coa-srv01 --storagectl SATA --port N --device 0 --type hdd --medium <nuevo.vdi>`.
  3. `sudo mdadm /dev/md0 --add /dev/sdX`
  4. Vigila la reconstrucción con `watch cat /proc/mdstat`.
- RTO objetivo: 10 min, más la resincronización.

**3. Configuración de correo o DNS alterada**
- Cómo se detecta: fallan el envío o `opendkim-testkey`.
- Corrección: `ansible-playbook ... --limit coa-srv01 --tags correo,dns`. La ejecución corrige la diferencia sin afectar lo demás.
- RTO objetivo: 5 min.

**4. Pérdida del portal o de su BD en la nube**
- Cómo se detecta: alertas de C; el portal no responde.
- Recuperación: C reconstruye con OpenTofu y Ansible. Después, en coa-srv01: `sudo /usr/local/sbin/restaurar_trazabilidad.sh --nube --si ultimo`.
- RTO objetivo: el de C más 5 min.

**5. El respaldo no corre**
- Cómo se detecta: alerta de `nexo.respaldo.edad` o de `nexo.respaldo.ultimo_rc`.
- Diagnóstico: `tail /var/log/respaldo_trazabilidad.log`. El código 2 indica falla del volcado (túnel o credenciales); el 3, falla de la copia a Azure Blob.
- RTO objetivo: 10 min.

## Exportar la VM como OVA (opcional, fuera del repositorio)

`bash aprovisionamiento/local/virtualbox/vbox_debian.sh exportar coa-srv01`

Genera un OVA en `~/nexo-vms/export/coa-srv01.ova` (OVF 1.0 con manifiesto). Al importarlo en otro hipervisor:
- Conserva las MAC que imprime el script; la red de la VM depende de ellas.
- VMware puede pedir `ovftool --lax` por el controlador SATA.
- En Proxmox se importa con `qm importovf`.
