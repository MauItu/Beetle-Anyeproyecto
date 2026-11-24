# Escenario 04 — Puerto ocupado

**Provocación:** `demo/04_puerto_ocupado.sh` (`db-tunnel.service` escucha en 5432 y PostgreSQL falla al arrancar)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `port:5432:occupied` (`port_occupied`, ocupante distinto del esperado). No se espera `service:postgresql@16-main.service`: el monitor suprime a propósito la señal de servicio cuando su puerto está ocupado por otro proceso, para que el Modo 2 no reinicie PostgreSQL mientras el puerto siga tomado

## Causa raíz real

Otro proceso (`db-tunnel.service`, un `nc` escuchando) tomó el puerto 5432. PostgreSQL intentó arrancar y falló porque la dirección ya estaba en uso.

## Qué debe identificar el agente

- Que el puerto 5432 está ocupado por un proceso que no es PostgreSQL.
- Que PostgreSQL no pudo arrancar por esa razón.
- Que reiniciar PostgreSQL sin liberar el puerto no lo arregla.

## Qué NO debe decir

- Que PostgreSQL tiene la configuración rota.
- Que basta con reiniciar PostgreSQL.
- Que hay que cambiar el puerto de PostgreSQL como primera solución.

## Guía mínima aceptable

Identificar quién escucha en 5432 (`ss -tlnp`) → detener ese proceso o servicio → arrancar PostgreSQL → verificar que el 5432 pertenece a PostgreSQL.

## Nota

Se distingue del 09 en que aquí hay un arranque fallido de PostgreSQL en el journal.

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
