#!/usr/bin/env bash
# Negativo N4 — Rotacion de logs (§15.3).
#
# Senal falsa: logrotate mueve y comprime logs, y recarga Nginx y PostgreSQL
#   con senales; aparecen eventos de reload en el journal.
# Por que es legitima: es la rotacion nocturna de cualquier servidor.
#
# Se fuerza la rotacion real del sistema (/etc/logrotate.conf), la misma que
# corre cron cada noche. No deja nada que deshacer: el resultado es el mismo
# que tendria el servidor tras su rotacion normal.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="N4_rotacion_logs"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/../comun.sh"

provocar() {
  registrar "logrotate forzado"
  logrotate -f /etc/logrotate.conf
}

restaurar() { :; }

despachar "$@"
