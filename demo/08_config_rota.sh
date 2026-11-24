#!/usr/bin/env bash
# Escenario 08 — Configuracion rota (§15.2).
#
# Provoca: alguien edita pg_hba.conf con una linea invalida y luego
#   PostgreSQL se reinicia (por mantenimiento): ya no puede arrancar.
# Causa raiz que debe detectar el agente: la linea invalida agregada a
#   /etc/postgresql/16/main/pg_hba.conf, modificado recientemente.
# Tiempo hasta incidente confirmado: ~60 s.
#
# Por que es dificil: el journal solo dice que el servicio fallo al arrancar.
# El detalle esta en el log propio de PostgreSQL, que el agente no lee; la
# pista que si tiene es que pg_hba.conf aparece entre los archivos de /etc
# modificados recientemente.
#
# Correccion al enunciado: "modificar pg_hba.conf" a secas no rompe nada
# visible para el agente: PostgreSQL sigue arriba y solo rechaza conexiones,
# y ninguna senal vigilada lo nota. El fallo observable real de una
# configuracion rota es el siguiente arranque.

# shellcheck disable=SC2034  # la usa comun.sh
ESCENARIO="08_config_rota"
# shellcheck disable=SC1091  # ruta dinamica; mismo criterio que scripts-fix/
source "$(dirname "${BASH_SOURCE[0]}")/comun.sh"

HBA="/etc/postgresql/16/main/pg_hba.conf"
RESPALDO="$DEMO_STATE_DIR/08_pg_hba.conf.original"

provocar() {
  unidad_activa "$PG_UNIT" || fallar "$PG_UNIT no esta activo al empezar"
  [[ ! -f "$RESPALDO" ]] || fallar "ya hay un respaldo de un intento anterior; restaura primero"
  cp -p "$HBA" "$RESPALDO"
  # Metodo de autenticacion inexistente: error tipico de tipeo al editar.
  printf '\n# acceso para el nuevo servidor de reportes\nhost    cargatest    reportes    10.0.0.0/16    scram-sha265\n' >> "$HBA"
  registrar "pg_hba.conf modificado; reiniciando PostgreSQL"
  systemctl restart "$PG_UNIT" 2>/dev/null || true
  esperar 60 "$PG_UNIT sin poder arrancar" unidad_inactiva "$PG_UNIT"
}

restaurar() {
  if [[ -f "$RESPALDO" ]]; then
    cp -p "$RESPALDO" "$HBA"
    rm -f "$RESPALDO"
  fi
  systemctl reset-failed "$PG_UNIT" 2>/dev/null || true
  systemctl start "$PG_UNIT"
  esperar 60 "$PG_UNIT activo" unidad_activa "$PG_UNIT"
  esperar 30 "puerto $PG_PORT escuchando" puerto_escucha "$PG_PORT"
}

despachar "$@"
