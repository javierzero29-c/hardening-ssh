#!/usr/bin/env bash
# Hardening de SSH: valida, aplica y permite deshacer.
# Uso: sudo bash hardening-ssh.sh [--aplicar | --deshacer]. Sin opcion solo muestra.
# Cambia AllowUsers por tu usuario antes de aplicar.
set -euo pipefail
CONF=/etc/ssh/sshd_config.d/00-hardening.conf
USUARIO="${SUDO_USER:-}"

[ "$(id -u)" -eq 0 ] || { echo "Ejecuta: sudo bash $0 [--aplicar | --deshacer]"; exit 1; }

nueva_config() {
cat <<'CFG'
PermitRootLogin no
MaxAuthTries 3
LoginGraceTime 60
PermitEmptyPasswords no
PasswordAuthentication no
DisableForwarding yes
ClientAliveInterval 30
ClientAliveCountMax 3
MaxStartups 8:30:50
Banner /etc/issue.net
AllowUsers agentlab
CFG
}

case "${1:-}" in
  --deshacer) rm -f "$CONF"; sshd -t; systemctl reload ssh; echo "Hardening retirado";;
  --aplicar)
    if nueva_config | grep -qiE '^\s*PasswordAuthentication\s+no'; then
      casa=$(getent passwd "$USUARIO" | cut -d: -f6)
      [ -n "$USUARIO" ] && [ -s "$casa/.ssh/authorized_keys" ] || { echo "Sin llave SSH instalada quedarias fuera. No se cambio nada."; exit 1; }
    fi
    nueva_config > "$CONF"; chmod 600 "$CONF"
    if ! sshd -t; then rm -f "$CONF"; echo "Configuracion invalida: se retiro sola."; exit 1; fi
    systemctl reload ssh
    echo "Aplicado. NO cierres esta ventana: prueba entrar desde otra antes."
    ;;
  *) echo "== Asi quedaria (no se cambia nada) =="; nueva_config
     echo "== Valores actuales =="; sshd -T | grep -E '^(permitrootlogin|maxauthtries|logingracetime|permitemptypasswords|passwordauthentication) ';;
esac
