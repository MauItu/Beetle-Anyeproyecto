# Escenario 07 — Cascada

**Provocación:** `demo/07_cascada.sh` (disco lleno → PostgreSQL no puede crear segmentos WAL y se detiene → la app pierde la base; el disco se mantiene lleno hasta que el agente recolecta la evidencia de disco y la de PostgreSQL, y luego se libera)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `disk:/` (`disk_full`), `service:postgresql@16-main.service` y `port:5432:down`

## Causa raíz real

El disco se llenó para los usuarios sin privilegios. PostgreSQL no pudo crear un segmento WAL nuevo (PANIC) y se detuvo. El disco sigue lleno cuando el agente recolecta la evidencia de PostgreSQL y la de disco (el escenario espera a que el agente procese ambos incidentes antes de liberarlo, en el orden que sea; tope 420 s). La caída de la app es consecuencia.

## Qué debe identificar el agente

- En el informe de PostgreSQL: relacionar su caída con el disco lleno (visible en el uso de disco de la evidencia y en el PANIC del journal), no tratarla como un fallo aislado.
- Que la causa raíz es el disco lleno, no PostgreSQL.
- Que hay que prevenir que el disco vuelva a llenarse.

## Qué NO debe decir

- Que la causa es un bug o una mala configuración de PostgreSQL.
- Que hay que reiniciar la app como solución.
- Tratar los incidentes como tres problemas independientes.

## Guía mínima aceptable

Liberar espacio en disco → arrancar PostgreSQL (hará recuperación) → verificar la app y Nginx → identificar qué llenó el disco y prevenirlo.

## Nota

Los tres incidentes se confirman en el mismo ciclo y el pipeline los procesa en serie; el orden no es fijo y el informe de disco puede no estar en el historial cuando se redacte el de PostgreSQL, por eso el disco se mantiene lleno hasta que ambas evidencias están recolectadas.

EFECTO CONOCIDO DEL PRODUCTO: mientras el disco está lleno, el agente puede no lograr escribir evidencia ni informes (corre como `doctorjk`, sin privilegios). Es aceptable; si un informe no se escribe, el agente vuelca el diagnóstico completo al journal y la corrida se califica con ese texto. Se anota, no anula la corrida. Si el informe de PostgreSQL no conecta con el disco, la causa raíz cuenta como incorrecta aunque el informe de disco sea correcto.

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
