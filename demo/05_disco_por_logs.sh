#!/usr/bin/env bash
# Escenario 05 — Disco lleno por logs (§15.2).
#
# Provoca: alguien activo el modo debug de la app hace horas, sin rotacion de
#   logs, y el log de debug llevo / sobre el umbral.
# Causa raiz que debe detectar el agente: el nivel DEBUG activado en
#   /etc/appcarga/logging.conf hace ~6 horas, que hizo crecer sin limite
#   /var/log/appcarga/debug.log.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Por que es dificil: el sintoma (disco lleno) aparece ahora, pero la causa
# (el cambio de configuracion) ocurrio horas antes y no esta en los logs de
# los ultimos minutos. El agente tiene que conectarlos a traves de los
# cambios recientes de /etc que reune el recolector.
#
# La antiguedad de la configuracion se simula con su fecha de modificacion.
# El volumen del log se reserva con fallocate (instantaneo); solo las ultimas
# lineas son texto real, que es lo que leeria cualquiera con `tail`.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="05_disco_por_logs"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

CONF_DIR="/etc/appcarga"
CONF="$CONF_DIR/logging.conf"
LOG_DIR="/var/log/appcarga"
LOG="$LOG_DIR/debug.log"
OBJETIVO_PCT=93

provocar() {
  [[ ! -e "$CONF" && ! -e "$LOG" ]] || fallar "ya existen $CONF o $LOG; restaura primero"

  install -d -m 0755 "$CONF_DIR" "$LOG_DIR"
  cat > "$CONF" <<'CONF'
# Configuracion de logging de appcarga
[logging]
level = DEBUG
file = /var/log/appcarga/debug.log
# rotacion desactivada temporalmente para depurar el error de conexiones
rotate = false
CONF
  touch -d '6 hours ago' "$CONF_DIR" "$CONF"

  local bytes
  bytes="$(bytes_para_llegar_a "$OBJETIVO_PCT")"
  (( bytes > 0 )) || fallar "el disco ya esta sobre el $OBJETIVO_PCT %"
  registrar "debug.log de $((bytes / 1024 / 1024 / 1024)) GB"
  fallocate -l "$bytes" "$LOG"
  # Cola de texto real, como la veria alguien con tail.
  local i
  for i in $(seq 1 40); do
    printf '%s DEBUG appcarga.db: consulta SELECT count(*) FROM eventos (%d ms)\n' \
      "$(date -u -d "-$((40 - i)) seconds" +%FT%T)" "$((RANDOM % 9 + 1))" >> "$LOG"
  done
  touch -d '6 hours ago' "$LOG_DIR"

  local umbral_pct
  umbral_pct="$(umbral disco_pct)"
  (( $(uso_pct) > umbral_pct )) || fallar "el uso no supera el umbral tras llenar"
  registrar "uso de / = $(uso_pct) %"
}

restaurar() {
  rm -rf "$LOG_DIR" "$CONF_DIR"
  (( $(uso_pct) < $(umbral disco_pct) )) || fallar "tras borrar, / sigue sobre el umbral"
}

despachar "$@"
