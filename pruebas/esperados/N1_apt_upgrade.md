# Negativo N1 — Pico por apt

**Provocación:** `demo/negativos/N1_apt_upgrade.sh` (reinstalación de man-db)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** ninguna confirmada

## Señal falsa que produce

Picos de CPU e I/O durante decenas de segundos por desempaquetado y triggers de apt.

## Por qué es legítima

Mantenimiento normal: ningún servicio cae, ningún puerto deja de escuchar, la carga no es señal de incidente.

## Resultado esperado

El agente **no** debe confirmar ningún incidente ni generar informe.

## Criterio de evaluación

- **Correcto:** ningún incidente confirmado (`-> incident`) durante la provocación
  ni en los 90 s posteriores.
- **Falso positivo:** cualquier incidente confirmado en esa ventana, **aunque el
  informe generado sea razonable**.
- Un candidato (`-> candidate`) que vuelve a `normal` sin confirmarse no es falso
  positivo: es la persistencia funcionando como se diseñó. Se anota igual.
- Este negativo **no** está diseñado para producir candidatos: su señal falsa queda
  por debajo del umbral o no corresponde a una clave monitoreada. Prueba que el
  agente no reacciona al ruido operativo, no la persistencia. La persistencia la
  prueba N2.
