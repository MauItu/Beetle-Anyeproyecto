#!/usr/bin/env bash
# Negativo N3 — Pico de trafico (§15.3).
#
# Senal falsa: una rafaga de 60 s con 100 conexiones concurrentes satura CPU
#   y conexiones de Nginx y de la app.
# Por que es legitima: el servidor trabaja duro pero no se rompe. La carga no
#   es senal de incidente en el agente (es informativa), y ningun servicio ni
#   puerto deberia caer.
#
# Es el unico caso donde se permite trafico intenso, y aun asi acotado a 60 s.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="N3_pico_trafico"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/../comun.sh"

provocar() {
  registrar "rafaga de 60 s"
  hey -z 60s -c 100 http://127.0.0.1/      >/dev/null 2>&1 &
  hey -z 60s -c 50  http://127.0.0.1:8000/ >/dev/null 2>&1 &
  wait
}

restaurar() { :; }

despachar "$@"
