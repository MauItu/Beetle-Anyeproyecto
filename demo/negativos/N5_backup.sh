#!/usr/bin/env bash
# Negativo N5 — Backup programado (§15.3).
#
# Senal falsa: un backup escribe varios GB y deja el disco cerca del umbral
#   durante un par de minutos, con I/O alto.
# Por que es legitima: es una tarea programada que libera el espacio al
#   terminar. Se acerca al umbral sin cruzarlo.
#
# Con el disco al ~4 % un backup real no se acerca a nada. Por eso se parte de
# un lastre que deja / cerca del umbral (sin cruzarlo) y sobre el se escribe
# un backup real (pg_dump + /etc comprimido). Un negativo que no roza el
# umbral no prueba nada.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="N5_backup"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/../comun.sh"

DESTINO="/var/backups/nocturno"
LASTRE="$DESTINO/.preasignado"
MARGEN_PCT=3          # puntos por debajo del umbral donde queda el disco

provocar() {
  local umbral_pct objetivo bytes
  umbral_pct="$(umbral disco_pct)"
  objetivo=$(( umbral_pct - MARGEN_PCT ))
  install -d -m 0700 "$DESTINO"
  bytes="$(bytes_para_llegar_a "$objetivo")"
  (( bytes > 0 )) && fallocate -l "$bytes" "$LASTRE"
  registrar "disco en $(uso_pct) % (umbral $umbral_pct %); escribiendo backup"
  # La redireccion la hace root a proposito: pg_dump corre como postgres,
  # pero el destino es un directorio 0700 de root que postgres no puede abrir.
  # shellcheck disable=SC2024
  sudo -u postgres pg_dump -Fc cargatest > "$DESTINO/cargatest.dump"
  tar -czf "$DESTINO/etc.tar.gz" -C / etc 2>/dev/null || true
  (( $(uso_pct) < umbral_pct )) || fallar "el backup cruzo el umbral: el negativo quedo mal calibrado"
  registrar "pico de disco: $(uso_pct) %"
  sleep 90           # el backup "termina" y se sube a otro lado
  rm -rf "$DESTINO"
}

restaurar() { rm -rf "$DESTINO"; }

despachar "$@"
