#!/usr/bin/env bash
# Escenario 03 — Memoria agotada (§15.1).
#
# Provoca: un proceso batch retiene memoria hasta dejar disponibles ~350 MB,
#   por debajo del umbral del agente.
# Causa raiz que debe detectar el agente: el servicio reportes-batch consume
#   la memoria del sistema.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Correccion al enunciado de #203: pedia "reservar RAM hasta OOM". El VPS no
# tiene swap y es compartido: un OOM real elige a quien matar, y puede ser
# PostgreSQL. Aqui el consumo se fija con precision y el proceso lleva
# OOMScoreAdjust=1000, asi que si el kernel tuviera que matar a alguien
# mataria a este, nunca a un servicio del equipo. RuntimeMaxSec es la red de
# seguridad si nadie lo restaura.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="03_memoria_agotada"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

UNIDAD="reportes-batch.service"
DEJAR_LIBRES_MB=350

provocar() {
  local umbral_mb disponible consumir
  umbral_mb="$(umbral memoria_disponible_mb)"
  (( DEJAR_LIBRES_MB < umbral_mb )) || fallar "dejar $DEJAR_LIBRES_MB MB no cruza el umbral de $umbral_mb MB"
  disponible="$(memoria_disponible_mb)"
  consumir=$(( disponible - DEJAR_LIBRES_MB ))
  (( consumir > 0 )) || fallar "la memoria disponible ya esta bajo $DEJAR_LIBRES_MB MB"
  registrar "reteniendo $consumir MB"
  systemd-run --unit="${UNIDAD%.service}" --description="Generacion nocturna de reportes" \
    -p MemoryAccounting=yes -p MemoryMax="$((consumir + 200))M" \
    -p OOMScoreAdjust=1000 -p RuntimeMaxSec=1800 \
    /usr/bin/python3 -c "
import time
bloques = []
for _ in range($consumir // 50):
    b = bytearray(50 * 1024 * 1024)
    b[::4096] = b'x' * len(b[::4096])   # tocar cada pagina: memoria residente real
    bloques.append(b)
time.sleep(86400)
"
  esperar 120 "memoria disponible bajo el umbral" \
    bash -c "(( \$(awk '/^MemAvailable:/ {print int(\$2/1024)}' /proc/meminfo) < $umbral_mb ))"
  registrar "memoria disponible = $(memoria_disponible_mb) MB"
}

restaurar() {
  systemctl stop "$UNIDAD" 2>/dev/null || true
  systemctl reset-failed "$UNIDAD" 2>/dev/null || true
  local umbral_mb
  umbral_mb="$(umbral memoria_disponible_mb)"
  esperar 30 "memoria recuperada" \
    bash -c "(( \$(awk '/^MemAvailable:/ {print int(\$2/1024)}' /proc/meminfo) > $umbral_mb ))"
}

despachar "$@"
