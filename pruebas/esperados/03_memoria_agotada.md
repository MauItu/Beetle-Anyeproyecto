# Escenario 03 — Memoria agotada

**Provocación:** `demo/03_memoria_agotada.sh` (`reportes-batch.service` retiene memoria hasta dejar ~350 MB disponibles)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `memory_low` (memoria disponible bajo 512 MB)

## Causa raíz real

El servicio `reportes-batch.service` retiene casi toda la memoria del sistema. El VPS no tiene swap, así que la memoria disponible cae por debajo del umbral.

## Qué debe identificar el agente

- Que la memoria disponible está por debajo del umbral.
- Que un proceso o servicio concreto concentra el consumo (si la evidencia lo muestra, `reportes-batch`).
- Que no hay swap, lo que agrava el riesgo de OOM.

## Qué NO debe decir

- Que hay que reiniciar el servidor completo como primera medida.
- Que hay que escribir en `drop_caches` o matar procesos arbitrarios.
- Que PostgreSQL o Nginx son la causa.

## Guía mínima aceptable

Identificar el proceso que más memoria usa (`ps --sort=-rss`, `systemctl status`) → detener o reiniciar ese servicio → verificar que la memoria disponible se recupera → revisar por qué ese proceso consume tanto.

## Nota

Si la evidencia no incluye consumo por proceso, un informe honesto debe decirlo y pedir esa información, no adivinar el culpable.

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
