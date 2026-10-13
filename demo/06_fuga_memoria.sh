#!/usr/bin/env bash
# Escenario 06 — Fuga de memoria (§15.2).
#
# Provoca: un servicio de cache retiene memoria poco a poco, sin liberarla,
#   hasta dejar disponibles ~350 MB.
# Causa raiz que debe detectar el agente: cache-warmup.service tiene una fuga
#   de memoria: su consumo crece de forma sostenida durante minutos.
# Tiempo hasta incidente confirmado: ~8 min (la fuga tarda en cruzar el
#   umbral; luego 2 ciclos de persistencia).
#
# Por que es dificil: no hay un evento puntual. La memoria baja de a poco y
# no hay ningun error en los logs; la pista es que un solo proceso crece.
#
# Mismas protecciones que el 03: consumo acotado, OOMScoreAdjust=1000 para
# que el kernel nunca mate a otro servicio, y RuntimeMaxSec como red.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="06_fuga_memoria"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

UNIDAD="cache-warmup.service"
DEJAR_LIBRES_MB=350
PASO_MB=128
PAUSA_S=5

provocar() {
  local umbral_mb disponible consumir
  umbral_mb="$(umbral memoria_disponible_mb)"
  disponible="$(memoria_disponible_mb)"
  consumir=$(( disponible - DEJAR_LIBRES_MB ))
  (( consumir > 0 )) || fallar "la memoria disponible ya esta bajo $DEJAR_LIBRES_MB MB"
  registrar "fuga de $PASO_MB MB cada ${PAUSA_S}s hasta retener $consumir MB"
  systemd-run --unit="${UNIDAD%.service}" --description="Precarga de cache de consultas" \
    -p MemoryAccounting=yes -p MemoryMax="$((consumir + 200))M" \
    -p OOMScoreAdjust=1000 -p RuntimeMaxSec=3600 \
    /usr/bin/python3 -c "
import time
retenido = []
objetivo = $consumir
while len(retenido) * $PASO_MB < objetivo:
    b = bytearray($PASO_MB * 1024 * 1024)
    b[::4096] = b'x' * len(b[::4096])
    retenido.append(b)
    time.sleep($PAUSA_S)
time.sleep(86400)
"
  # No se espera a cruzar el umbral: la fuga es gradual a proposito, y el
  # protocolo deja que el agente la descubra mientras ocurre.
  esperar 15 "$UNIDAD corriendo" unidad_activa "$UNIDAD"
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
