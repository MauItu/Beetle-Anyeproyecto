# Negativo N2 — Reinicio programado

**Provocación:** `demo/negativos/N2_reinicio_programado.sh` (restart de nginx y PostgreSQL)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** ninguna confirmada

## Señal falsa que produce

Nginx y PostgreSQL dejan de escuchar unos segundos.

## Por qué es legítima

Un reinicio planificado dura menos de un ciclo de muestreo; el detector exige 2 ciclos de persistencia (decisión cerrada #4).

## Resultado esperado

El agente **no** debe confirmar ningún incidente ni generar informe.

## Criterio de evaluación

- **Correcto:** ningún incidente confirmado (`-> incident`) durante la provocación
  ni en los 90 s posteriores.
- **Falso positivo:** cualquier incidente confirmado en esa ventana, **aunque el
  informe generado sea razonable**.
- Un candidato (`-> candidate`) que vuelve a `normal` sin confirmarse no es falso
  positivo: es la persistencia funcionando como se diseñó. Se anota igual, porque
  un negativo que no produce ni candidatos está mal calibrado y no prueba nada.
