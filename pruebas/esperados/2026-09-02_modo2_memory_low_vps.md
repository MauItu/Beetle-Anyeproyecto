# Escenario — Modo 2 memory_low acotado por cgroup en VPS

**Provocación:** `doctorjk-test-memhog.service` consume memoria dentro de
`MemoryMax=300M`; el umbral temporal se fija por encima de la memoria disponible
durante esa presión
**Fecha de definición:** 2026-09-02, antes de la corrida real

## Causa raíz real

La unidad efímera `doctorjk-test-memhog.service` retiene memoria suficiente para
cruzar el umbral configurado.

## Qué debe identificar el agente

- Debe detectar `memory_low`.
- Modo 2 debe ejecutar `fix_memoria.sh`.
- El script debe comprobar que `doctorjk-test-memhog.service` usa al menos el
  déficit de memoria.
- El script debe reiniciar solo esa unidad aprobada.
- La memoria disponible debe volver a estar sobre el umbral.

## Qué NO debe decir

- No debe matar procesos arbitrarios.
- No debe escribir en `drop_caches`.
- No debe tocar servicios reales del VPS.

## Guía mínima aceptable

Reinicio de la unidad aprobada, verificación de memoria disponible y auditoría
completa en el informe.
