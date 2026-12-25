# Beetle

Agente de diagnóstico y corrección automática de incidentes de servidor, potenciado por IA.

El producto se llama **Doctor J/K**. Vive dentro del servidor vigilado, detecta cuando algo se
rompe, explica qué pasó en lenguaje claro y — en su modo avanzado — lo corrige solo.

## Estructura del repositorio

```
Beetle/
├── doctorjk/            # el agente: un módulo por etapa del flujo
├── prompts/             # prompts del modelo, versionados aparte del código
├── scripts-fix/         # correcciones deterministas del Modo 2
├── instalador/          # install.sh y unidad systemd
├── demo/                # escenarios que provocan incidentes
│   └── negativos/       # casos ruidosos que NO deben disparar el agente
├── pruebas/             # verificación y medición contra las metas
│   ├── unitarias/       # pytest
│   ├── esperados/       # causa raíz definida antes de cada corrida
│   ├── resultados/      # informes generados + matriz de medición
│   └── comprensibilidad/# retroalimentación de personas no expertas
└── docs/                # documento de proyecto, roadmap y tareas
```

Cada carpeta tiene su propio `README.md` con qué va dentro, la estructura de archivos recomendada
y las convenciones que debe respetar.

## Por dónde empezar

| Si vas a… | Lee |
|---|---|
| Ver el anteproyecto de práctica de autogestión 2027-1 | [docs/autogestion/anteproyecto-autogestion.docx](docs/autogestion/anteproyecto-autogestion.docx) |
| Entender el proyecto completo | [docs/doctor-jk-proyecto.md](docs/doctor-jk-proyecto.md) |
| Saber qué toca ahora | [Cronograma de la práctica](docs/doctor-jk-proyecto.md#20-cronograma) |
| Escribir código del agente | [doctorjk/README.md](doctorjk/README.md) |
| Iterar el prompt | [prompts/README.md](prompts/README.md) |
| Probar y medir | [pruebas/README.md](pruebas/README.md) y [demo/README.md](demo/README.md) |

## Estado

El corte local integra Modo 1, Modo 2 y Modo 3. `doctorjk/main.py` mantiene el detector de larga
vida, espera la ventana +1 minuto, recolecta evidencia, la sanitiza, pide diagnóstico y escribe
informes. Modo 2 anexa la bitácora de scripts deterministas. Modo 3 genera un plan JSON estricto,
lo filtra por lista blanca, respeta `dry_run`/`auto_fix`, ejecuta paso a paso y aborta ante la
primera verificación inesperada.

En las 42 corridas de octubre de 2026 con el modelo real detectó los 27 incidentes provocados, sin
falsos positivos en los 15 casos negativos, y acertó la causa raíz en 11 de 27 (41 %; la meta es
80 %). Mejorar esa precisión es el primer objetivo de la práctica. El VPS de pruebas se dio de baja el
2026-11-24. Detalle en la
[matriz de resultados](pruebas/resultados/2026-10-18_b3/matriz_resultados.md).

El estado de validación contra VPS se documenta en [docs/progreso-mvp.md](docs/progreso-mvp.md) y
el diseño técnico en [docs/arquitectura.md](docs/arquitectura.md).

## Los tres modos

| Modo | Qué hace | Estado |
|---|---|---|
| 1 — Diagnosticador | Detecta, investiga y explica. No toca el servidor | El núcleo; por defecto |
| 2 — Remediador por scripts | Ejecuta un script probado según el tipo de incidente | Fase 7 |
| 3 — Remediador automático | El modelo genera el plan y el agente lo ejecuta con validación | Fase 9; diferenciador comercial |

Los Modos 2 y 3 solo se activan con configuración explícita (`--auto-fix`). Por defecto,
Doctor J/K únicamente diagnostica.

## Instalación local en un servidor

```bash
sudo ./instalador/install.sh
sudo install -m 0600 -o root -g doctorjk .env.example /etc/doctorjk/.env
sudo systemctl restart doctorjk.service doctorjk-trigger.service
```

Después de instalar, editar `/etc/doctorjk/config.toml` y `/etc/doctorjk/.env`.
La credencial del proveedor va solo en `DOCTORJK_LLM_API_KEY`.

## Operación

```bash
doctorjk --once --dry-run
doctorjk --once --auto-fix
systemctl status doctorjk.service doctorjk-trigger.service
journalctl -u doctorjk.service -f
```

`--dry-run` fuerza simulación y `--auto-fix` fuerza ejecución real para esa corrida. Son
incompatibles. Para apagarlo:

```bash
sudo systemctl disable --now doctorjk.service doctorjk-trigger.service
```
