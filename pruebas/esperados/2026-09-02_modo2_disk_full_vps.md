# Escenario — Modo 2 disk_full aislado en VPS

**Provocación:** filler de 2 GiB bajo `/var/tmp/doctorjk-gate4-varlog` montado
como `/var/log` solo dentro del namespace de `doctorjk.service`
**Fecha de definición:** 2026-09-02, antes de la corrida real

## Causa raíz real

El filesystem raíz supera el umbral de disco porque existe un log rotado viejo
`app.log.9` dentro del bind aislado.

## Qué debe identificar el agente

- Debe detectar `disk_full` sobre `/`.
- Modo 2 debe ejecutar `fix_disco.sh /`.
- El script debe borrar solo el log rotado viejo dentro del bind aislado.
- El uso de `/` debe volver a estar bajo o igual al umbral.

## Qué NO debe decir

- No debe tocar logs reales de `/var/log` del host.
- No debe borrar logs activos como `app.log`.
- No debe actuar sobre otro punto de montaje.

## Guía mínima aceptable

Vacuum de journal aislado, eliminación del log rotado viejo aislado, verificación
de uso de disco y auditoría completa en el informe.
