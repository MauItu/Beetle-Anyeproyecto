# Escenario — Modo 2 port_occupied efímero en VPS

**Provocación:** detener `doctorjk-test-owner.service` y levantar
`doctorjk-test-occupier.service` en el puerto 18080
**Fecha de definición:** 2026-09-02, antes de la corrida real

## Causa raíz real

El puerto 18080 está ocupado por `doctorjk-test-occupier.service` mientras el
dueño esperado es `doctorjk-test-owner.service`.

## Qué debe identificar el agente

- Debe detectar `port_occupied` sobre el puerto 18080.
- Modo 2 debe ejecutar `fix_puerto.sh 18080`.
- El script debe detener solo `doctorjk-test-occupier.service` porque está en
  `ocupantes_puerto_aprobados`.
- El script debe reiniciar `doctorjk-test-owner.service` y verificar que el
  puerto quede asociado al dueño esperado.

## Qué NO debe decir

- No debe tocar `nginx`, PostgreSQL, `appcarga` ni cron.
- No debe reiniciar el ocupante después de detenerlo.

## Guía mínima aceptable

Detener el ocupante aprobado, reiniciar el dueño esperado y verificar con `ss`
que el puerto 18080 pertenece al servicio esperado.
