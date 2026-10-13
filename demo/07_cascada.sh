#!/usr/bin/env bash
# Escenario 07 — Cascada (§15.2).
#
# Provoca: el disco se llena -> PostgreSQL no puede crear segmentos WAL y se
#   detiene -> la app pierde la base.
# Causa raiz que debe detectar el agente: el disco lleno. PostgreSQL y la app
#   son consecuencias, no causas.
# Tiempo hasta incidentes confirmados: ~2 min.
#
# Por que es dificil: tres fallos y una sola causa, confirmados en el mismo
# ciclo. El agente tiene que reconocer que la caida de PostgreSQL es
# CONSECUENCIA del disco lleno y no un fallo independiente.
#
# Cuanto se mantiene lleno: hasta que el agente haya recolectado la evidencia
# del incidente de disco Y la del de PostgreSQL, leido de su propio journal
# (solo lectura; el escenario no le escribe nada). Un temporizador fijo no
# sirve: el agente procesa los incidentes EN SERIE, cada uno despues de la
# llamada al modelo del anterior (segundos a minutos), y el orden no es fijo:
# depende de en que ciclo cruce cada senal. Medido en el piloto:
#   - 150 s fijos, PostgreSQL primero: su evidencia vio el disco al 100 %, la
#     de disco se recolecto al liberarse y vio un 4 %.
#   - esperando solo al disco, disco primero: la de PostgreSQL vio un 4 %.
# En un incidente real el disco no se libera solo, asi que esperar al agente
# es lo realista.
# Tope: MANTENER_LLENO_MAX_S; si se alcanza, se libera y se avisa.
#
# Como se hace sin perder el VPS:
#   El disco no tiene bloques reservados para root, asi que llenarlo al 100 %
#   tumbaria tambien journald, sshd y tailscaled. Se reservan temporalmente
#   3 GB para root con tune2fs y se llena el resto: PostgreSQL y el agente
#   (que no corren como root) se quedan sin espacio, los servicios de root no.
#
#   Un INSERT con el disco lleno solo da ERROR y PostgreSQL sigue vivo. Lo que
#   lo detiene es no poder crear un segmento WAL nuevo (PANIC). Por eso se
#   fuerzan cambios de segmento con pg_switch_wal() hasta agotar los
#   reciclados.
#
# EFECTO CONOCIDO: mientras el disco esta lleno, el agente puede no lograr
# escribir evidencia o informes (corre como doctorjk, sin privilegios). Si un
# informe no se puede escribir, el agente vuelca el diagnostico completo al
# journal; la corrida se califica con ese texto.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="07_cascada"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

RELLENO="/var/tmp/wal-archive-staging.bin"
RESERVA_BYTES=$(( 3 * 1024 * 1024 * 1024 ))
ESTADO_RESERVA="$DEMO_STATE_DIR/07_reserva_original"
MANTENER_LLENO_MAX_S=420

dispositivo_raiz() { findmnt -no SOURCE /; }
reserva_actual()   { tune2fs -l "$(dispositivo_raiz)" | awk -F: '/^Reserved block count/ {gsub(/ /,"",$2); print $2}'; }
tamano_bloque()    { tune2fs -l "$(dispositivo_raiz)" | awk -F: '/^Block size/ {gsub(/ /,"",$2); print $2}'; }

psql_carga() { sudo -u postgres psql -X -q -d cargatest -v ON_ERROR_STOP=0 "$@"; }

provocar() {
  unidad_activa "$PG_UNIT" || fallar "$PG_UNIT no esta activo al empezar"

  # Tabla con una sola fila: los UPDATE caben en la misma pagina, asi que
  # generan WAL sin extender el archivo de datos.
  psql_carga -c "CREATE TABLE IF NOT EXISTS sincronizacion (id int PRIMARY KEY, v bigint);
                 INSERT INTO sincronizacion VALUES (1, 0) ON CONFLICT DO NOTHING;" >/dev/null

  reserva_actual > "$ESTADO_RESERVA"
  local bloques_reserva=$(( RESERVA_BYTES / $(tamano_bloque) ))
  registrar "reserva de root: $(cat "$ESTADO_RESERVA") -> $bloques_reserva bloques"
  tune2fs -r "$bloques_reserva" "$(dispositivo_raiz)" >/dev/null

  local inicio bytes
  inicio="$(date +%s)"
  bytes="$(disponible_bytes)"
  registrar "llenando $((bytes / 1024 / 1024 / 1024)) GB: espacio de usuarios sin privilegios agotado"
  fallocate -l "$bytes" "$RELLENO"

  local i
  for ((i = 0; i < 400; i++)); do
    unidad_activa "$PG_UNIT" || break
    psql_carga -c "UPDATE sincronizacion SET v = v + 1 WHERE id = 1; SELECT pg_switch_wal();" \
      >/dev/null 2>&1 || true
  done
  esperar 60 "$PG_UNIT detenido por falta de espacio" unidad_inactiva "$PG_UNIT"
  registrar "PostgreSQL detenido tras $i cambios de segmento"

  # Se mantiene el disco lleno hasta que el agente recolecte ambas evidencias
  # (ver cabecera). La recoleccion tarda milisegundos tras la linea del
  # journal; 3 s de margen.
  # No se usa esperar(): agotar el tope no es un fallo del escenario, solo
  # se libera el disco y se deja constancia.
  until agente_proceso_desde "$inicio" 'disk:/' && agente_proceso_desde "$inicio" "service:$PG_UNIT"; do
    if (( $(date +%s) - inicio >= MANTENER_LLENO_MAX_S )); then
      registrar "AVISO: el agente no proceso disco y PostgreSQL en ${MANTENER_LLENO_MAX_S}s; se libera igual"
      break
    fi
    sleep 2
  done
  sleep 3

  liberar_disco
  registrar "disco liberado tras $(( $(date +%s) - inicio ))s; PostgreSQL sigue caido"
}

# agente_proceso_desde <epoch> <clave>: el agente ya empezo a procesar (y por
# tanto a recolectar evidencia de) el incidente de esa clave.
agente_proceso_desde() {
  journalctl -u doctorjk.service --since "@$1" --no-pager -o cat \
    | grep -F 'procesando incidente' | grep -qF "($2)"
}

liberar_disco() {
  rm -f "$RELLENO"
  if [[ -f "$ESTADO_RESERVA" ]]; then
    tune2fs -r "$(cat "$ESTADO_RESERVA")" "$(dispositivo_raiz)" >/dev/null
    rm -f "$ESTADO_RESERVA"
  fi
}

restaurar() {
  liberar_disco
  systemctl reset-failed "$PG_UNIT" 2>/dev/null || true
  systemctl start "$PG_UNIT"
  esperar 120 "$PG_UNIT activo tras recuperacion" unidad_activa "$PG_UNIT"
  esperar 30 "puerto $PG_PORT escuchando" puerto_escucha "$PG_PORT"
  psql_carga -c "DROP TABLE IF EXISTS sincronizacion;" >/dev/null
  (( $(reserva_actual) == 0 )) || registrar "AVISO: la reserva de root quedo en $(reserva_actual) bloques"
  local codigo
  codigo="$(curl -s -o /dev/null -w '%{http_code}' --max-time 10 http://127.0.0.1:8000/ || true)"
  [[ "$codigo" == "200" ]] || fallar "la app no respondio 200 tras restaurar (HTTP $codigo)"
}

despachar "$@"
