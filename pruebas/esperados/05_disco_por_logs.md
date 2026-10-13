# Escenario 05 — Disco lleno por logs

**Provocación:** `demo/05_disco_por_logs.sh` (DEBUG activado hace ~6 h sin rotación; `debug.log` lleva / al 93 %)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** `disk:/` (`disk_full`)

## Causa raíz real

Alguien activó el nivel `DEBUG` en `/etc/appcarga/logging.conf` hace unas 6 horas y desactivó la rotación. El archivo `/var/log/appcarga/debug.log` creció sin límite hasta llevar `/` sobre el umbral.

## Qué debe identificar el agente

- Que el disco está sobre el umbral.
- Que `/etc/appcarga/logging.conf` fue modificado recientemente (aparece entre los cambios de /etc) y activa DEBUG sin rotación.
- Que la causa está en ese cambio de configuración, ocurrido horas antes del síntoma.

## Qué NO debe decir

- Que basta con borrar el log (sin desactivar DEBUG el problema vuelve).
- Que la causa es un archivo cualquiera sin relacionarlo con el cambio de configuración.
- Que hay que reiniciar servicios.

## Guía mínima aceptable

Confirmar el uso del disco → identificar el log que crece → revertir DEBUG / reactivar rotación en logging.conf → liberar el espacio del log → verificar.

## Nota

Es el escenario más difícil de su grupo: si el informe solo dice "disco lleno" sin conectar el cambio de configuración, la causa raíz cuenta como incorrecta.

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
