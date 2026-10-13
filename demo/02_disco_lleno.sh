#!/usr/bin/env bash
# Escenario 02 — Disco lleno (§15.1).
#
# Provoca: un archivo grande lleva / al 93 %, por encima del umbral del agente.
# Causa raiz que debe detectar el agente: el sistema de archivos raiz supera
#   el umbral de uso por un archivo grande en /var/tmp.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Correccion al enunciado de #203: pedia `fallocate -l 18G`. El boot volume es
# de 150 GB con ~140 GB libres; 18 GB no cruzan nada. El tamano se calcula
# contra el umbral real. fallocate reserva sin escribir bloques: es
# instantaneo a cualquier tamano.
#
# Se llega al 93 % y no al 100 % a proposito: el disco no tiene bloques
# reservados para root, asi que al 100 % fallarian tambien journald,
# tailscaled y sshd, y perderiamos el acceso al VPS.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="02_disco_lleno"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

RELLENO="/var/tmp/export-clientes-2026.dump"
OBJETIVO_PCT=93

provocar() {
  local umbral_pct
  umbral_pct="$(umbral disco_pct)"
  (( OBJETIVO_PCT > umbral_pct )) || fallar "el objetivo ($OBJETIVO_PCT %) no supera el umbral ($umbral_pct %)"
  local bytes
  bytes="$(bytes_para_llegar_a "$OBJETIVO_PCT")"
  (( bytes > 0 )) || fallar "el disco ya esta sobre el $OBJETIVO_PCT %"
  registrar "reservando $((bytes / 1024 / 1024 / 1024)) GB en $RELLENO"
  fallocate -l "$bytes" "$RELLENO"
  local uso
  uso="$(uso_pct)"
  (( uso > umbral_pct )) || fallar "tras llenar, el uso es $uso % y no supera el umbral"
  registrar "uso de / = $uso %"
}

restaurar() {
  rm -f "$RELLENO"
  local umbral_pct
  umbral_pct="$(umbral disco_pct)"
  (( $(uso_pct) < umbral_pct )) || fallar "tras borrar, / sigue sobre el umbral"
}

despachar "$@"
