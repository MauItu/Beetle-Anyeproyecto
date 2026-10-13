#!/usr/bin/env bash
# Escenario 01 — Servicio caido (§15.1).
#
# Provoca: PostgreSQL muere de golpe (SIGKILL al proceso principal).
# Causa raiz que debe detectar el agente: el proceso de PostgreSQL termino de
#   forma abrupta por una senal (no fue una parada ordenada) y no se reinicio.
# Tiempo hasta incidente confirmado: ~60 s (2 ciclos de persistencia).
#
# Correccion al enunciado de #203: pedia `systemctl stop postgresql`. Eso es
# una parada ORDENADA, no una caida, y en el VPS no genera ningun evento de
# advertencia. Una caida real es el proceso muriendo; por eso SIGKILL.
# PostgreSQL tiene Restart=no, asi que queda caido hasta restaurar.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="01_servicio_caido"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

provocar() {
  unidad_activa "$PG_UNIT" || fallar "$PG_UNIT no esta activo; no hay nada que tumbar"
  local pid
  pid="$(systemctl show -p MainPID --value "$PG_UNIT")"
  [[ "$pid" -gt 0 ]] || fallar "no encontre el PID principal de $PG_UNIT"
  registrar "SIGKILL al PID $pid"
  kill -9 "$pid"
  esperar 30 "$PG_UNIT caido" unidad_inactiva "$PG_UNIT"
}

restaurar() {
  systemctl reset-failed "$PG_UNIT" 2>/dev/null || true
  systemctl start "$PG_UNIT"
  esperar 60 "$PG_UNIT activo" unidad_activa "$PG_UNIT"
  esperar 30 "puerto $PG_PORT escuchando" puerto_escucha "$PG_PORT"
}

despachar "$@"
