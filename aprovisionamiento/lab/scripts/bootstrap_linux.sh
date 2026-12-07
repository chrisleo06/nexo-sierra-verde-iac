#!/usr/bin/env bash
# Bootstrap idempotente para nodos Debian 13 antes de ejecutar Ansible
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

if ! command -v python3 >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y python3 python3-apt sudo curl
fi

# Asegurar que /etc/hosts tenga resolución básica de respaldo si Bind9 aún no arranca
if ! grep -q "sierraverde.test" /etc/hosts; then
  cat <<'EOF' >> /etc/hosts
10.10.10.10 xal-corp01.sierraverde.test xal-corp01
10.10.20.10 coa-srv01.sierraverde.test coa-srv01
10.10.30.10 cor-win01.sierraverde.test cor-win01
10.10.30.20 cor-mon01.sierraverde.test cor-mon01
10.10.40.10 nube-traza.sierraverde.test nube-traza
EOF
fi
