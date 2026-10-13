#!/usr/bin/env bash
# Negativo N1 — Pico de CPU y disco por apt (§15.3).
#
# Senal falsa: apt descarga, desempaqueta y dispara triggers (man-db), con
#   picos de CPU e I/O de decenas de segundos.
# Por que es legitima: es mantenimiento normal. El agente no debe dispararse.
#
# Se REINSTALA un paquete en vez de actualizar: produce el mismo trabajo de
# apt sin cambiar ninguna version del sistema, asi que es repetible e
# idempotente. NEEDRESTART_MODE=l evita que needrestart reinicie servicios: ya
# interrumpio una corrida de 24 h del Gate B.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="N1_apt_upgrade"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/../comun.sh"

provocar() {
  registrar "reinstalando man-db"
  DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l \
    apt-get install --reinstall -y -q man-db >/dev/null
}

restaurar() { :; }   # no deja nada que deshacer

despachar "$@"
