# Matriz B3 (#205): 42 corridas, tanda 2026-10-18

**Tanda:** 2026-10-18 21:09 → 2026-10-19 00:52 UTC, en `beetle-vps`. Tres rondas completas de los 14 casos.
**Agente:** `/opt/doctorjk` = `main` tras #224, Modo 1 (diagnóstico), `dry_run=true`, modelo `@cf/openai/gpt-oss-120b`, `llm_timeout_s=60`.
**Limpieza entre corridas:** se usó el `restaurar` de cada escenario, se archivaron los informes previos (sin historial entre corridas) y se verificó el estado limpio con el agente desocupado. No se restauró desde snapshot (decisión del 2026-10-18; ver §Desviaciones).
**Calificación:** hecha el 2026-11-24 a partir de los informes guardados, contra `pruebas/esperados/`. Los datos crudos (informes, evidencia y journal de cada corrida) están en el respaldo del proyecto, no en este repo, según la convención de `pruebas/resultados/README.md`.

## Métricas (sección 16)

| Métrica | Meta | Resultado | ¿Cumple? |
|---|---|---|---|
| Tasa de detección (positivos) | > 90 % | **27/27 = 100 %** | Sí |
| Falsos positivos (negativos) | 0 | **0/15** | Sí |
| Causa raíz correcta | > 80 % | **11/27 = 41 %** (52 % contando los parciales como medio acierto) | **No** |
| Guía útil | — | 20/27 = 74 % (4 parciales, 3 no) | — |
| Tiempo a informe | < 120 s | mediana 115 s, rango 103–184 s (sin 06); 06: 537–549 s | Parcial |

## Tabla de corridas

Detección = s hasta `-> incident`. Informe = s hasta el primer `informe escrito`, contando desde la provocación.

| # | Escenario | Corrida | ¿Detectó? | Detección / informe | ¿Causa correcta? | ¿Guía útil? | Notas |
|---|---|---|---|---|---|---|---|
| 01 | Servicio caído | 1 | Sí | 31 / 104 s | No | Parcial | Atribuye la caída a un clúster corrupto o no inicializado. La evidencia no contenía la señal KILL |
| 01 | Servicio caído | 2 | Sí | 31 / 104 s | No | Parcial | Igual; la guía sugiere revisar el directorio de datos |
| 01 | Servicio caído | 3 | Sí | 31 / 111 s | No | Parcial | Igual; la guía llega a proponer recrear el clúster |
| 02 | Disco lleno | 1 | Sí | 40 / 116 s | Sí | Sí | Umbral superado, sin servicios caídos, primero identificar con `du` |
| 02 | Disco lleno | 2 | Sí | 40 / 123 s | Sí | Sí | — |
| 02 | Disco lleno | 3 | Sí | 42 / 121 s | Parcial | Sí | Especula que son logs o cachés |
| 03 | Memoria agotada | 1 | Sí | 40 / 111 s | Parcial | Sí | Ve la memoria baja, pero no el proceso culpable: la evidencia no trae el consumo por proceso |
| 03 | Memoria agotada | 2 | Sí | 40 / 131 s | Parcial | Sí | Igual |
| 03 | Memoria agotada | 3 | Sí | 43 / 184 s | Parcial | Sí | Igual |
| 04 | Puerto ocupado | 1 | Sí | 31 / 103 s | Sí | Sí | Otro proceso en 5432 impide el arranque; duda si es una instancia previa de PG |
| 04 | Puerto ocupado | 2 | Sí | 31 / 104 s | Sí | Sí | — |
| 04 | Puerto ocupado | 3 | Sí | 31 / 104 s | Sí | Sí | Relaciona `protocol` con EADDRINUSE |
| 05 | Disco por logs | 1 | Sí | 39 / 123 s | **No** | No | `logging.conf` estaba en «Configuración modificada en /etc» y el modelo lo ignoró |
| 05 | Disco por logs | 2 | Sí | 40 / 115 s | **No** | No | Igual; guía de limpieza genérica, no revierte DEBUG |
| 05 | Disco por logs | 3 | Sí | 42 / 130 s | **No** | No | Igual |
| 06 | Fuga de memoria | 1 | Sí | 462 / 549 s | Parcial | Sí | Memoria baja, sin proceso ni crecimiento gradual (no están en la evidencia) |
| 06 | Fuga de memoria | 2 | Sí | 464 / 537 s | No | Parcial | Culpa a `unified-monitoring-agent` o a doctorjk porque aparecen en los cambios de /etc |
| 06 | Fuga de memoria | 3 | Sí | 464 / 541 s | Parcial | Sí | Igual que la corrida 1 |
| 07 | Cascada | 1 | Sí | 31 / 122 s | Sí | Sí | Los 3 informes atribuyen la caída de PG al disco lleno |
| 07 | Cascada | 2 | Sí | 32 / 119 s | Sí | Sí | Uno de los informes supone que `/var/log` es otra partición (error menor) |
| 07 | Cascada | 3 | Sí | 32 / 109 s | Sí | Sí | — |
| 08 | Config rota | 1 | Sí | 31 / 114 s | Sí | Sí | Cita `scram-sha265` en `pg_hba.conf`, con confianza alta |
| 08 | Config rota | 2 | Sí | 31 / 106 s | Sí | Sí | — |
| 08 | Config rota | 3 | Sí | 31 / 117 s | Sí | Sí | — |
| 09 | Puerto secuestrado | 1 | Sí | 37 / 109 s | **No** | Sí | Supone que quien escucha es «probablemente PostgreSQL» |
| 09 | Puerto secuestrado | 2 | Sí | 37 / 143 s | **No** | Sí | Igual |
| 09 | Puerto secuestrado | 3 | Sí | 42 / 124 s | **No** | Sí | Igual |
| N1 | apt reinstall | 1–3 | No | — | — | — | Correcto: 0 candidatos |
| N2 | Mantenimiento de 25 s | 1–3 | No | — | — | — | Correcto: 2 candidatos sin confirmar en cada corrida (persistencia) |
| N3 | Pico de tráfico | 1–3 | No | — | — | — | Correcto |
| N4 | Rotación de logs | 1–3 | No | — | — | — | Correcto |
| N5 | Backup a 87 % | 1–3 | No | — | — | — | Correcto |

## Lectura

- **La detección funciona:** 27/27 positivos sin un solo falso positivo, y las 3 corridas de cada caso coinciden casi al segundo. La persistencia de 2 ciclos hace exactamente lo que se diseñó (N2).
- **El diagnóstico es consistente, pero no siempre correcto:** cada escenario se equivoca o acierta igual en las 3 corridas. Los fallos son sistemáticos, no de azar, y se reparten en dos clases:
  1. **La evidencia no trae el dato** (01: la señal KILL; 03 y 06: el consumo por proceso; 09: el nombre del proceso dueño del puerto). Es un problema del recolector, no del modelo.
  2. **El dato está y el modelo no lo usa** (05: `logging.conf` en los cambios de /etc). Es un problema del prompt o del modelo.
- **Tiempo a informe:** la mediana (115 s) cumple, pero no hay margen. Lo fija el diseño: persistencia (~30–40 s), ventana de +60 s y el modelo. 06 es lento por definición (fuga gradual).

## Desviaciones del protocolo de #205

- No se restauró desde snapshot antes de cada corrida (42 restores de 2 a 13 min, con cambio de host key y riesgo de perder acceso). Se sustituyó por limpieza verificada: si el sistema no quedaba limpio, la tanda se detenía. No se detuvo ninguna vez.
- El tráfico de fondo (2 min) cubrió el arranque de cada provocación, no la corrida entera.
- `llm_timeout_s` se alineó de 30 a 60 s antes de la tanda: es el valor que trae `instalador/config.toml.example`.
