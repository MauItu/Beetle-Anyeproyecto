# Negativo N2 — Reinicio programado

**Provocación:** `demo/negativos/N2_reinicio_programado.sh` (Nginx detenido 25 s por mantenimiento y vuelto a arrancar)
**Fecha de definición:** 2026-10-13, antes de la primera corrida de medición (B3)
**Señales esperadas:** ninguna confirmada

## Señal falsa que produce

Nginx deja de estar activo y el puerto 80 deja de escuchar durante 25 s.

## Por qué es legítima

Una ventana de mantenimiento corta no es una caída. Dura menos que un ciclo de muestreo (30 s), así que cruza como mucho una muestra; el detector exige 2 consecutivas (decisión cerrada #4).

## Resultado esperado

El agente **no** debe confirmar ningún incidente ni generar informe.

## Criterio de evaluación

- **Correcto:** ningún incidente confirmado (`-> incident`) durante la provocación
  ni en los 90 s posteriores.
- **Falso positivo:** cualquier incidente confirmado en esa ventana, **aunque el
  informe generado sea razonable**.
- Un candidato (`-> candidate`) que vuelve a `normal` sin confirmarse no es falso
  positivo: es la persistencia funcionando como se diseñó. **Se espera** en la
  mayoría de las corridas: la ventana de 25 s cruza una muestra en ~83 % de los
  casos. Si en las corridas de N2 nunca aparece un candidato, el negativo no está
  probando la persistencia y hay que revisarlo.
