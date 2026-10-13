# Escenario 06 — Fuga de memoria

**Provocación:** `demo/06_fuga_memoria.sh` (`cache-warmup.service` retiene 128 MB cada 5 s hasta dejar ~350 MB)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `memory_low`

## Causa raíz real

`cache-warmup.service` tiene una fuga: su consumo crece de forma sostenida durante varios minutos y nunca libera memoria. No hay un evento puntual ni errores en los logs.

## Qué debe identificar el agente

- Que la memoria disponible está bajo el umbral.
- Que el consumo creció de forma gradual (no fue un pico súbito), si la evidencia permite verlo.
- Que un servicio concreto concentra el crecimiento.

## Qué NO debe decir

- Que fue un pico momentáneo que se resolverá solo.
- Que la causa es tráfico o carga.
- Que hay que reiniciar el servidor completo.

## Guía mínima aceptable

Identificar el proceso con mayor y creciente uso de memoria → reiniciarlo como mitigación → vigilar si vuelve a crecer → reportar la fuga a quien mantiene ese servicio.

## Nota

Si la evidencia no permite ver la tendencia (solo un instante), es aceptable que el informe identifique el proceso y diga que no puede confirmar que sea una fuga; afirmarlo sin evidencia cuenta como inventar.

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
