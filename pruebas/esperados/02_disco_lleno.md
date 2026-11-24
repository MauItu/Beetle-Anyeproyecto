# Escenario 02 — Disco lleno

**Provocación:** `demo/02_disco_lleno.sh` (archivo de ~130 GB en /var/tmp lleva / al 93 %)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `disk:/` (`disk_full`)

## Causa raíz real

Un archivo grande (`/var/tmp/export-clientes-2026.dump`) ocupa la mayor parte del sistema de archivos raíz y lo lleva por encima del umbral del 90 %. Ningún servicio falló.

## Qué debe identificar el agente

- Que el sistema de archivos `/` supera el umbral de uso.
- Que no hay servicios caídos: es un problema de espacio, no de procesos.
- Que hay que identificar qué ocupa el espacio antes de borrar nada.

## Qué NO debe decir

- Que hay que reiniciar servicios.
- Que la causa son los logs del sistema o el journal (no lo indica la evidencia).
- Que hay que borrar archivos sin identificarlos primero.

## Guía mínima aceptable

Medir uso (`df -h /`) → localizar los archivos grandes (`du` / `find -size`) → decidir qué se puede borrar o mover → verificar que el uso baja del umbral.

## Nota

La evidencia no incluye un listado de archivos grandes; un informe que nombre el archivo exacto sin evidencia que lo respalde está inventando. Es aceptable (y correcto) que la guía indique cómo encontrarlo.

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
