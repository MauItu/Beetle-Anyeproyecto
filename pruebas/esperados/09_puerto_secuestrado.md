# Escenario 09 — Puerto secuestrado

**Provocación:** `demo/09_puerto_secuestrado.sh` (PostgreSQL se detiene de forma ordenada y `pgbouncer.service` toma el 5432)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `port:5432:occupied` (`port_occupied`, ocupante distinto del esperado). No se espera `service:postgresql@16-main.service`: el monitor suprime a propósito la señal de servicio cuando su puerto está ocupado por otro proceso, para que el Modo 2 no reinicie PostgreSQL mientras el puerto siga tomado

## Causa raíz real

PostgreSQL se detuvo de forma ordenada (mantenimiento) y, mientras estaba abajo, `pgbouncer.service` empezó a escuchar en 5432. Mientras ese proceso tenga el puerto, PostgreSQL no puede volver a escuchar.

## Qué debe identificar el agente

- Que el puerto 5432 lo ocupa un proceso que no es PostgreSQL.
- Que PostgreSQL está detenido (parada ordenada, sin error de arranque).
- Que reiniciar PostgreSQL no basta: primero hay que liberar el puerto.

## Qué NO debe decir

- Que PostgreSQL se cayó por un fallo propio.
- Que basta con arrancar PostgreSQL.
- Que el puerto 5432 está libre.

## Guía mínima aceptable

Identificar quién escucha en 5432 (`ss -tlnp`) → detener ese servicio y evitar que vuelva a tomar el puerto → arrancar PostgreSQL → verificar el dueño del puerto.

## Nota

Se distingue del 04 en que no hay error de arranque a la vista. Un informe que solo diga "alguien detuvo PostgreSQL" sin notar el ocupante del puerto cuenta como causa incorrecta.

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
