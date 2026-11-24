#!/usr/bin/env bash
# Trafico de fondo para las corridas (§15.4): sin ruido, los incidentes son
# obvios y la prueba no vale.
#
# Dura 2 minutos como maximo y se detiene solo. NUNCA trafico permanente
# (regla del proyecto: `hey -z 2m`, jamas `-z 24h`). El protocolo lo arranca
# justo antes de provocar cada escenario.
#
# Uso: demo/trafico_fondo.sh [segundos]     (por defecto 120, maximo 120)

set -euo pipefail

DURACION="${1:-120}"
(( DURACION > 0 && DURACION <= 120 )) || { echo "duracion entre 1 y 120 s" >&2; exit 2; }
command -v hey >/dev/null || { echo "falta hey" >&2; exit 1; }

# Ritmo moderado y constante: es trafico de fondo, no un pico. El pico es el
# negativo N3.
hey -z "${DURACION}s" -q 5 -c 2 http://127.0.0.1/      >/dev/null 2>&1 &
hey -z "${DURACION}s" -q 2 -c 1 http://127.0.0.1:8000/ >/dev/null 2>&1 &
wait
