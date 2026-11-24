#!/usr/bin/env bash
# Negativo N2 — Reinicio programado de servicios (§15.3).
#
# Senal falsa: Nginx queda detenido 25 s por mantenimiento y luego vuelve.
# Por que es legitima: una ventana de mantenimiento corta no es una caida. Dura
#   menos que un ciclo de muestreo (30 s), asi que puede cruzar como mucho UNA
#   muestra; el detector exige 2 consecutivas.
#
# Por que 25 s y no un `restart` a secas: en el piloto los reinicios duraron
# 3 s y nunca coincidieron con una muestra, asi que el negativo no ejercitaba
# la persistencia, solo la suerte del muestreo. Con 25 s cae dentro de una
# muestra en ~83 % de las corridas y produce un candidato que debe volver a
# normal sin confirmarse.
#
# Es el caso que separa "detecto por persistencia" de "detecto por umbral
# instantaneo" (decision cerrada #4 del proyecto).

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="N2_reinicio_programado"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/../comun.sh"

VENTANA_S=25

provocar() {
  (( VENTANA_S < $(umbral intervalo_monitor_s) )) \
    || fallar "la ventana ($VENTANA_S s) debe ser menor que el intervalo de muestreo"
  registrar "nginx detenido ${VENTANA_S}s por mantenimiento"
  systemctl stop nginx.service
  sleep "$VENTANA_S"
  systemctl start nginx.service
  esperar 30 "nginx activo" unidad_activa nginx.service
  esperar 30 "puerto 80 escuchando" puerto_escucha 80
}

restaurar() {
  unidad_activa nginx.service || systemctl start nginx.service
}

despachar "$@"
