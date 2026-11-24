#!/usr/bin/env bash
# Base comun de los escenarios de demo/ y demo/negativos/. Se hace `source`.
#
# Todo escenario tiene tres subcomandos:
#   provocar   rompe el servidor y deja la falla sostenida
#   restaurar  deshace exactamente lo que hizo provocar, y lo verifica
#   estado     dice si el escenario esta activo, sin tocar nada
#
# Reglas que este archivo impone a todos:
#
# 1. Solo en beetle-vps y como root. Son scripts destructivos; correrlos en el
#    portatil de alguien o en un servidor real seria un accidente grave.
# 2. Un escenario a la vez. Si dos se superponen, la medicion no vale: no se
#    sabria a cual responde el agente.
# 3. NINGUN mensaje descriptivo al journal. El agente lee el journal como
#    evidencia; si un script registra "rompiendo pg_hba.conf", el modelo copia
#    la respuesta y la causa raiz medida deja de significar nada. Todo el
#    registro va a stdout y a un archivo fuera de lo que recolecta el agente.
# 4. Los respaldos y el estado viven fuera de /etc: el recolector busca
#    cambios recientes en /etc, y un .bak al lado de un archivo roto es una
#    pista que un servidor real no tendria.

set -euo pipefail

DEMO_HOST="beetle-vps"
DEMO_STATE_DIR="/var/lib/demo-escenarios"
DEMO_LOCK="/run/demo-escenario.activo"
DEMO_LOG="$DEMO_STATE_DIR/registro.log"

# Las usan los escenarios que hacen source de este archivo.
# shellcheck disable=SC2034
PG_UNIT="postgresql@16-main.service"
# shellcheck disable=SC2034
PG_PORT=5432

# Umbrales reales del agente (/etc/doctorjk/config.toml). Se leen de ahi en
# vez de copiarse, para que un escenario no deje de cruzar en silencio si
# alguien cambia la configuracion.
umbral() {
  awk -F= -v k="$1" '$1 ~ "^"k"[[:space:]]*$" {gsub(/[ "]/, "", $2); print $2; exit}' \
    /etc/doctorjk/config.toml
}

registrar() {
  local linea
  linea="$(date -u +%FT%TZ) [$ESCENARIO] $*"
  printf '%s\n' "$linea"
  printf '%s\n' "$linea" >> "$DEMO_LOG"
}

fallar() {
  printf '\nERROR [%s]: %s\n' "$ESCENARIO" "$*" >&2
  exit 1
}

exigir_entorno() {
  [[ $EUID -eq 0 ]] || fallar "requiere root"
  [[ "$(hostname)" == "$DEMO_HOST" ]] \
    || fallar "solo corre en $DEMO_HOST; este equipo es $(hostname)"
  install -d -m 0700 "$DEMO_STATE_DIR"
}

# El candado guarda que escenario esta activo. Vive en /run (tmpfs): un
# reinicio del VPS lo borra, lo cual es correcto porque tambien deshace la
# mayoria de las fallas en memoria.
tomar_candado() {
  if [[ -f "$DEMO_LOCK" ]]; then
    local activo
    activo="$(cat "$DEMO_LOCK")"
    [[ "$activo" == "$ESCENARIO" ]] \
      && fallar "ya esta activo; corre 'restaurar' antes de provocarlo otra vez"
    fallar "hay otro escenario activo ($activo); restauralo primero"
  fi
  printf '%s\n' "$ESCENARIO" > "$DEMO_LOCK"
}

soltar_candado() {
  if [[ -f "$DEMO_LOCK" && "$(cat "$DEMO_LOCK")" == "$ESCENARIO" ]]; then
    rm -f "$DEMO_LOCK"
  fi
}

escenario_activo() {
  [[ -f "$DEMO_LOCK" && "$(cat "$DEMO_LOCK")" == "$ESCENARIO" ]]
}

# Espera a que una condicion se cumpla, sin dormir de mas.
esperar() {
  local limite="$1" descripcion="$2"
  shift 2
  local i
  for ((i = 0; i < limite; i++)); do
    if "$@"; then return 0; fi
    sleep 1
  done
  fallar "tras ${limite}s no se cumplio: $descripcion"
}

unidad_activa()   { systemctl is-active --quiet "$1"; }
unidad_inactiva() { ! systemctl is-active --quiet "$1"; }
puerto_escucha()  { ss -Htln "sport = :$1" | grep -q .; }
puerto_libre()    { ! puerto_escucha "$1"; }

# Bytes disponibles en / para usuarios sin privilegios: es lo que ven
# PostgreSQL y el agente, que no corren como root.
disponible_bytes() { df --output=avail -B1 / | tail -1 | tr -d ' '; }
uso_pct()          { df --output=pcent / | tail -1 | tr -dc 0-9; }
total_bytes()      { df --output=size -B1 / | tail -1 | tr -d ' '; }

# Bytes que hay que ocupar para llevar / exactamente al porcentaje pedido.
bytes_para_llegar_a() {
  local objetivo="$1"
  local total usado_actual
  total="$(total_bytes)"
  usado_actual=$(( total - $(disponible_bytes) ))
  echo $(( total * objetivo / 100 - usado_actual ))
}

memoria_disponible_mb() { awk '/^MemAvailable:/ {print int($2/1024)}' /proc/meminfo; }

_limpiar_si_fallo() {
  local codigo=$?
  if [[ "${PROVOCADO:-0}" != 1 ]]; then
    registrar "provocar no termino (codigo $codigo); restaurando lo que se alcanzo a hacer"
    # set +e: la limpieza debe intentar todo aunque un paso falle.
    set +e
    restaurar
    soltar_candado
  fi
  exit "$codigo"
}

despachar() {
  local subcomando="${1:-}"
  exigir_entorno
  case "$subcomando" in
    provocar)
      tomar_candado
      # Si provocar no llega al final, se deshace lo que alcanzo a hacer.
      # Es un trap de EXIT y no de ERR a proposito: fallar() sale con
      # `exit 1`, que NO dispara ERR. Con ERR, un escenario que fallara a
      # medias (por ejemplo, la cascada si PostgreSQL no cae) saldria
      # dejando el disco lleno.
      PROVOCADO=0
      trap '_limpiar_si_fallo' EXIT
      provocar
      PROVOCADO=1
      trap - EXIT
      registrar "provocado"
      ;;
    restaurar)
      restaurar
      soltar_candado
      registrar "restaurado y verificado"
      ;;
    estado)
      if escenario_activo; then echo "activo"; else echo "inactivo"; fi
      ;;
    *)
      echo "uso: $0 provocar|restaurar|estado" >&2
      exit 2
      ;;
  esac
}
