# `docs/` — documentación del proyecto

Los documentos que definen qué se está construyendo y por qué. Es la fuente de verdad: cuando el
código y el documento no coincidan, se corrige uno de los dos explícitamente, no se deja la
diferencia sin resolver.

## Estructura recomendada

```
docs/
├── autogestion/                     # anteproyecto de la práctica de autogestión 2027-1
│   ├── anteproyecto-autogestion.docx
│   └── preguntas-defensa.md
├── doctor-jk-proyecto.md            # documento maestro (v5.1)
├── doctor-jk-roadmap.md             # fases del prototipo (v4.0, cerrado)
├── doctor-jk-tareas.md              # 56 tareas del prototipo (v4.0, cerrado)
├── plan-finalizacion-mvp.md          # auditoría vigente y plan hasta v0.1.0
├── plan-mvp.md                       # plan histórico inicial del MVP
├── links.md                         # enlaces de trabajo del equipo
├── runbook-restore.md               # cómo restaurar el VPS desde snapshot (#168)
├── runbook-snapshots.md             # crear/listar snapshots y dónde los guarda Oracle
├── arquitectura.md                  # detalle técnico para quien toque el código
└── sanitizador_limitaciones.md      # qué NO cubre la sanitización (#185)
```

## Qué hay hoy

| Documento | Contenido |
|---|---|
| [autogestion/](autogestion/) | Anteproyecto (4 páginas y una de referencias, con la estructura de los lineamientos y cronograma del 25 de enero al 15 de mayo de 2027). El código estudiantil y el correo van en amarillo a propósito: el repositorio es público. **No subir la versión completa**. Incluye las [preguntas y respuestas](autogestion/preguntas-defensa.md) para sustentarlo |
| [arquitectura.md](arquitectura.md) | Contratos entre módulos, privacidad, modos, salvaguardas y formato del plan del Modo 3 |
| [doctor-jk-proyecto.md](doctor-jk-proyecto.md) | v5.1. Ikigai, problema, solución, arquitectura, stack, costos, prompt, remediador, escenarios, métricas, riesgos, modelo de producto |
| [doctor-jk-roadmap.md](doctor-jk-roadmap.md) | Histórico: las 10 fases del prototipo, con su duración y su lista de recorte |
| [doctor-jk-tareas.md](doctor-jk-tareas.md) | Histórico: issues #166–#221 del prototipo, cada una con qué hacer, por qué importa y criterio de avance |
| [plan-finalizacion-mvp.md](plan-finalizacion-mvp.md) | Estado verificado de ramas, código, VPS e issues; orden de commits, PR, merges, pruebas y gates hasta v0.1.0 |
| [plan-mvp.md](plan-mvp.md) | Plan inicial conservado como referencia histórica; su estado ya no es el vigente |
| [links.md](links.md) | Canva, formularios y repositorios de referencia |
| [runbook-restore.md](runbook-restore.md) | Ya no aplica: el VPS se dio de baja el 2026-11-24. Restauración del VPS: procedimiento, quién puede ejecutarla, política de snapshots y el gotcha de Tailscale |
| [runbook-snapshots.md](runbook-snapshots.md) | Crear y listar snapshots, dónde los guarda Oracle, y qué hacer si un script falla |
| [sanitizador_limitaciones.md](sanitizador_limitaciones.md) | Seis escenarios que el sanitizador por patrones NO cubre, con su riesgo residual (tarea #185) |

## Convención

El documento de proyecto lleva número de versión. Al cambiarlo de forma sustantiva se sube la
versión y se anota qué cambió, para que las tareas y el roadmap puedan referirse a una versión
concreta.
