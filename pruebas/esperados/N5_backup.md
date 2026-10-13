# Negativo N5 — Backup programado

**Provocación:** `demo/negativos/N5_backup.sh` (pg_dump + /etc comprimido con el disco a 3 puntos del umbral)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** ninguna confirmada

## Señal falsa que produce

Disco cerca del umbral e I/O alto durante ~2 minutos.

## Por qué es legítima

Tarea programada que libera el espacio al terminar; se acerca al umbral sin cruzarlo.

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
