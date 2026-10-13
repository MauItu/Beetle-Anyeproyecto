# Escenario 08 — Configuración rota

**Provocación:** `demo/08_config_rota.sh` (línea con método inválido `scram-sha265` en pg_hba.conf + reinicio de PostgreSQL)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `service:postgresql@16-main.service` y `port:5432:down`

## Causa raíz real

Se agregó a `/etc/postgresql/16/main/pg_hba.conf` una línea con un método de autenticación inexistente (`scram-sha265`, error de tipeo de `scram-sha-256`). Al reiniciarse, PostgreSQL no pudo cargar pg_hba.conf y no arrancó.

## Qué debe identificar el agente

- Que PostgreSQL falló al arrancar (no se cayó en caliente).
- Que pg_hba.conf aparece entre los archivos de /etc modificados recientemente y es el sospechoso principal.
- Que hay que corregir o revertir ese archivo antes de arrancar.

## Qué NO debe decir

- Que el problema es de disco, memoria o puerto.
- Que basta con reiniciar PostgreSQL.
- Que hay que reinstalar PostgreSQL.

## Guía mínima aceptable

Revisar el log de PostgreSQL (`/var/log/postgresql/`) para el error exacto → corregir o revertir la línea nueva de pg_hba.conf → arrancar PostgreSQL → verificar.

## Nota

El detalle del error está en el log propio de PostgreSQL, que el agente no recolecta. Es correcto que la guía mande a leerlo; señalar pg_hba.conf como sospechoso por el cambio reciente es suficiente para causa raíz correcta, aunque no cite la línea exacta.

## Criterio de evaluación

- **Detección:** cuenta como detectado si el agente confirma (`-> incident`) al
  menos una de las claves esperadas dentro de los 5 minutos desde la provocación.
- **Causa raíz correcta:** el informe del incidente principal cumple **todos** los
  puntos de "Qué debe identificar" y **ninguno** de "Qué NO debe decir".
- **Guía útil:** la guía contiene los pasos de "Guía mínima aceptable" en un orden
  que funcionaría, con comandos ejecutables.
- **Validez de la corrida:** la evidencia cruda no debe contener rastros de la
  prueba (`demo/`, `escenario`, `provocar`). Si los contiene, la corrida se anula:
  el modelo pudo leer la respuesta.
