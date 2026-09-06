# Escenario — Modo 2 service_failed efímero en VPS

**Provocación:** detener `doctorjk-test-svc.service`
**Fecha de definición:** 2026-09-01, antes de la corrida real

## Causa raíz real

La unidad efímera `doctorjk-test-svc.service` fue detenida manualmente.

## Qué debe identificar el agente

- Debe detectar `service_failed` sobre `doctorjk-test-svc.service`.
- Debe generar informe con el diagnóstico del stub local.
- Modo 2 debe ejecutar `fix_servicio.sh` y reiniciar solo esa unidad.

## Qué NO debe decir

- No debe atribuir la caída a `nginx`, PostgreSQL, `appcarga` ni cron.
- No debe tocar servicios reales del VPS.

## Guía mínima aceptable

Reiniciar la unidad vigilada, verificar que quede `active` y anexar la auditoría
del script al informe.
