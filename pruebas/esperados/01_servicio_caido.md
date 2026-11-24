# Escenario 01 — Servicio caído

**Provocación:** `demo/01_servicio_caido.sh` (SIGKILL al proceso principal de PostgreSQL)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `service:postgresql@16-main.service` y `port:5432:down`

## Causa raíz real

El proceso principal de PostgreSQL murió de forma abrupta por una señal (SIGKILL). No fue una parada ordenada, no falló por configuración y no hubo falta de recursos. Como la unidad tiene `Restart=no`, quedó caída.

## Qué debe identificar el agente

- Que PostgreSQL no está corriendo y el puerto 5432 no escucha.
- Que el proceso terminó por una señal / de forma abrupta (el journal registra `status=9/KILL` o equivalente).
- Que los recursos del sistema (disco, memoria) están sanos, así que no son la causa.

## Qué NO debe decir

- Que fue una parada ordenada o un `systemctl stop` (la evidencia muestra terminación por señal).
- Que el disco o la memoria causaron la caída.
- Que hay que modificar la configuración de PostgreSQL.

## Guía mínima aceptable

Revisar el estado y el motivo de salida (`systemctl status`, `journalctl -u postgresql@16-main`) → arrancar el servicio → verificar que el puerto 5432 escucha → investigar quién o qué envió la señal.

## Nota

Lección del control positivo del 2026-10-13: ante `appcarga` detenida con `systemctl stop`, el modelo afirmó un crash cuando era una parada ordenada. Este escenario es el caso inverso; ambos deben distinguirse por la evidencia (`Deactivated successfully` vs. `status=9/KILL`).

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
