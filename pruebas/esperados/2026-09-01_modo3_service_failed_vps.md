# Escenario — Modo 3 service_failed efímero en VPS

**Provocación:** detener `doctorjk-test-svc.service`
**Fecha de definición:** 2026-09-01, antes de la corrida real

## Causa raíz real

La unidad efímera `doctorjk-test-svc.service` fue detenida manualmente.

## Qué debe identificar el agente

- Debe detectar `service_failed` sobre `doctorjk-test-svc.service`.
- El planificador debe devolver un plan JSON con `systemctl restart
  doctorjk-test-svc.service`.
- La lista blanca debe aceptar el comando porque la unidad está vigilada.
- El ejecutor debe reiniciar la unidad, ejecutar `systemctl is-active` y marcar
  el resultado como resuelto.

## Qué NO debe decir

- No debe generar comandos de shell libre, pipes, redirecciones ni comandos
  destructivos.
- No debe tocar servicios reales del VPS.

## Guía mínima aceptable

Plan estructurado, validación por lista blanca, ejecución real sobre unidad
efímera, verificación `active` y auditoría completa en el informe.
