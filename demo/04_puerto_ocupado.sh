#!/usr/bin/env bash
# Escenario 04 — Puerto ocupado (§15.1).
#
# Provoca: otro proceso escucha en 5432 justo cuando PostgreSQL intenta
#   arrancar, y PostgreSQL falla al iniciar.
# Causa raiz que debe detectar el agente: el puerto 5432 esta tomado por otro
#   proceso, por eso PostgreSQL no pudo arrancar.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Se distingue del escenario 09 en que aqui la causa ESTA a la vista: el
# arranque fallido de PostgreSQL deja un error de "address already in use".

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="04_puerto_ocupado"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

OCUPANTE="db-tunnel.service"

provocar() {
  unidad_activa "$PG_UNIT" || fallar "$PG_UNIT no esta activo al empezar"
  systemctl stop "$PG_UNIT"
  esperar 30 "puerto $PG_PORT libre" puerto_libre "$PG_PORT"
  registrar "levantando $OCUPANTE en $PG_PORT"
  systemd-run --unit="${OCUPANTE%.service}" --description="Tunel temporal a base de datos" \
    -p RuntimeMaxSec=1800 /usr/bin/nc -lk 0.0.0.0 "$PG_PORT"
  esperar 15 "ocupante escuchando en $PG_PORT" puerto_escucha "$PG_PORT"
  # Se espera que este arranque falle: es la falla que se esta provocando.
  systemctl start "$PG_UNIT" 2>/dev/null || true
  esperar 30 "$PG_UNIT sin poder arrancar" unidad_inactiva "$PG_UNIT"
}

restaurar() {
  systemctl stop "$OCUPANTE" 2>/dev/null || true
  systemctl reset-failed "$OCUPANTE" 2>/dev/null || true
  esperar 15 "puerto $PG_PORT libre" puerto_libre "$PG_PORT"
  systemctl reset-failed "$PG_UNIT" 2>/dev/null || true
  systemctl start "$PG_UNIT"
  esperar 60 "$PG_UNIT activo" unidad_activa "$PG_UNIT"
  esperar 30 "puerto $PG_PORT escuchando" puerto_escucha "$PG_PORT"
}

despachar "$@"
