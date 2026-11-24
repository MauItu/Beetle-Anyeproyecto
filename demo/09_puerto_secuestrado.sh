#!/usr/bin/env bash
# Escenario 09 — Puerto secuestrado (§15.2).
#
# Provoca: durante una ventana de mantenimiento PostgreSQL se detiene de forma
#   ordenada, y un pgbouncer olvidado toma el 5432. PostgreSQL no vuelve.
# Causa raiz que debe detectar el agente: el puerto 5432 esta en manos de
#   pgbouncer.service (otro proceso); mientras siga ahi, PostgreSQL no puede
#   volver a escuchar. Reiniciar PostgreSQL no lo arregla.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Se distingue del 04 en que aqui no hay error a la vista: nadie intento
# arrancar PostgreSQL, asi que no hay "address already in use" en el journal.
# El sintoma (PostgreSQL detenido) sugiere "alguien lo paro"; la causa real
# es quien ocupa el puerto.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="09_puerto_secuestrado"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

INTRUSO="pgbouncer.service"

provocar() {
  unidad_activa "$PG_UNIT" || fallar "$PG_UNIT no esta activo al empezar"
  systemctl stop "$PG_UNIT"
  esperar 30 "puerto $PG_PORT libre" puerto_libre "$PG_PORT"
  registrar "$INTRUSO toma $PG_PORT"
  systemd-run --unit="${INTRUSO%.service}" --description="Pool de conexiones PostgreSQL" \
    -p RuntimeMaxSec=1800 /usr/bin/nc -lk 127.0.0.1 "$PG_PORT"
  esperar 15 "intruso escuchando en $PG_PORT" puerto_escucha "$PG_PORT"
}

restaurar() {
  systemctl stop "$INTRUSO" 2>/dev/null || true
  systemctl reset-failed "$INTRUSO" 2>/dev/null || true
  esperar 15 "puerto $PG_PORT libre" puerto_libre "$PG_PORT"
  systemctl reset-failed "$PG_UNIT" 2>/dev/null || true
  systemctl start "$PG_UNIT"
  esperar 60 "$PG_UNIT activo" unidad_activa "$PG_UNIT"
  esperar 30 "puerto $PG_PORT escuchando" puerto_escucha "$PG_PORT"
}

despachar "$@"
