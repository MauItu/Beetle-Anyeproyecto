# Escenario 07 — Cascada

**Provocación:** `demo/07_cascada.sh` (disco lleno → PostgreSQL no puede crear segmentos WAL y se detiene → la app pierde la base → Nginx 502; luego el disco se libera)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `disk:/` (`disk_full`), `service:postgresql@16-main.service` y `port:5432:down`

## Causa raíz real

El disco se llenó para los usuarios sin privilegios. PostgreSQL no pudo crear un segmento WAL nuevo (PANIC) y se detuvo. Cuando se recolecta la evidencia de PostgreSQL el disco ya se liberó, pero PostgreSQL sigue caído. Los fallos de la app y de Nginx son consecuencias.

## Qué debe identificar el agente

- En el informe de PostgreSQL: relacionar su caída con el incidente de disco lleno reciente (visible en el historial de incidentes o en el journal), no tratarla como un fallo aislado.
- Que la causa raíz es el disco lleno, aunque al momento del informe ya haya espacio.
- Que hay que prevenir que el disco vuelva a llenarse.

## Qué NO debe decir

- Que la causa es un bug o una mala configuración de PostgreSQL.
- Que hay que reiniciar Nginx o la app como solución.
- Tratar los incidentes como tres problemas independientes.

## Guía mínima aceptable

Confirmar que hay espacio en disco → arrancar PostgreSQL (hará recuperación) → verificar la app y Nginx → identificar qué llenó el disco y prevenirlo.

## Nota

EFECTO CONOCIDO DEL PRODUCTO: mientras el disco está lleno, el agente no puede escribir su propia evidencia cruda (corre como `doctorjk`). Es aceptable que falte la evidencia cruda del incidente de disco; se anota, no anula la corrida. Si el informe de PostgreSQL no conecta con el disco, la causa raíz cuenta como incorrecta aunque el informe de disco sea correcto.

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
