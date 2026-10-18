# Arquitectura de Doctor J/K

Documento técnico del MVP v0.1. Está escrito para revisión sin depender de leer
el código fuente.

## Pipeline

```text
Monitor / Trigger
        |
        v
Detector --incidente confirmado--> Recolector --evidencia cruda--> disco local
        |                                  |
        |                                  v
        |                            Sanitizador
        |                                  |
        |                                  v
        |                            Cliente LLM
        |                                  |
        |                                  v
        |                              Informe .md
        |                                  |
        +-------------------------- Remediador
                                      |        |
                                      v        v
                                  Modo 2    Modo 3
                                 scripts    plan + lista blanca + ejecutor
```

## Contratos

| Módulo | Entrada | Salida | Responsabilidad |
|---|---|---|---|
| `monitor.py` | Config de servicios, puertos y umbrales | `SystemSnapshot`, `Signal` | Muestrear el sistema y normalizar señales |
| `detector.py` | Señales por ciclo | `Incident` | Confirmar solo transiciones sostenidas |
| `recolector.py` | `Incident` | `Evidence` | Ensamblar evidencia en ventana -5 min / +1 min |
| `sanitizador.py` | `Evidence` | `SanitizedEvidence` | Enmascarar datos sensibles antes de salir del servidor |
| `llm.py` | `SanitizedEvidence` | `Diagnosis` | Pedir diagnóstico OpenAI-compatible o fallback local |
| `informe.py` | `Diagnosis`, auditoría opcional | `.md` + `_evidencia.txt` | Persistir informe y rotar últimos 30 |
| `remediador.py` | `Incident`, config, evidencia sanitizada | `RemediationResult` o `ExecutionResult` | Orquestar Modo 2 y Modo 3 |
| `planificador.py` | `SanitizedEvidence` | `CorrectionPlan` | Convertir JSON estricto del modelo en plan tipado |
| `lista_blanca.py` | `argv`, política | `argv` validado | Rechazar comandos y recursos fuera del perímetro |
| `ejecutor.py` | `CorrectionPlan` validado | `ExecutionResult` | Ejecutar paso a paso, verificar y abortar |
| `ayudante_privilegiado.py` | JSON con argv y timeout | código/stdout/stderr | Revalidar y ejecutar comandos mutantes como root |

## Privacidad

`SanitizedEvidence` es un tipo propio, no un `str`, porque marca una frontera de
privacidad verificable: `llm.py` y `planificador.py` aceptan evidencia que ya
pasó por `sanitizador.py`. Esto reduce el riesgo de que una refactorización mande
`Evidence.raw_text` al proveedor por accidente.

Trade-off: el tipo no prueba matemáticamente que el texto esté sanitizado; esa
garantía depende de que solo `sanitizador.py` construya el contrato en el
pipeline. Aun así, hace visible cualquier salto de frontera en revisión y tests.

## Modos

| Modo | Activación | Qué ejecuta | Estado seguro por defecto |
|---|---|---|---|
| Diagnóstico | `modo_remediacion="diagnostico"` | Nada | Instalación nueva |
| Scripts | `modo_remediacion="scripts"` + `auto_fix=true` | Scripts vetted de `scripts-fix/` | Sin `auto_fix`, no corrige |
| Automático | `modo_remediacion="automatico"` + `auto_fix=true` | Plan del modelo filtrado por lista blanca | Con `dry_run=true`, valida y audita sin mutar |

La CLI puede pisar la decisión operativa de `config.toml` para una corrida:
`--dry-run` fuerza simulación y `--auto-fix` fuerza ejecución real. Ambos son
incompatibles.

## Salvaguardas de Modo 3

| Salvaguarda | Implementación | Trade-off |
|---|---|---|
| Lista blanca | `lista_blanca.py` valida comando, número de argumentos, unidad y ruta | Menos flexible; exige ampliar política para nuevos fixes |
| Dry-run | `ejecutor.py` valida y audita sin ejecutar `subprocess.run` | No demuestra postcondición real |
| Opt-in explícito | `auto_fix=true` o `--auto-fix`; sin eso no hay ejecución real | Requiere operación consciente antes de corregir |
| Aborto automático | Primer comando fallido o verificación inesperada corta el plan | No reintenta fallas transitorias |
| Auditoría completa | `ExecutionResult` a journald e informe: argv, stdout, stderr, verificación y decisión | Los informes crecen, pero quedan auditables |

## Privilegios de Modo 3

`doctorjk.service` corre como usuario `doctorjk`, sin privilegios directos para
reiniciar servicios ni borrar archivos. Modo 3 no abre sudoers a `systemctl`,
`rm` ni `truncate`: sudoers autoriza únicamente el comando exacto del helper:

```text
/opt/doctorjk/venv/bin/python3 -I -m doctorjk.ayudante_privilegiado
```

El ejecutor usa ese helper solo para comandos mutantes. El helper vuelve a leer
`/etc/doctorjk/config.toml`, reconstruye la política, revalida el argv contra
`lista_blanca.py` y recién entonces ejecuta como root.

Trade-off: sigue existiendo un canal de escalación para el proceso `doctorjk`,
pero queda concentrado en un helper auditable que falla cerrado. La alternativa
de dar sudo directo a `systemctl restart *` sería más simple, pero dejaría una
vía explotable fuera del validador.

## Plan de Modo 3

El modelo debe devolver JSON cerrado:

```json
{
  "incident_id": "inc-1",
  "summary": "resumen en español",
  "steps": [
    {
      "argv": ["systemctl", "restart", "app.service"],
      "verify_argv": ["systemctl", "is-active", "app.service"],
      "expected": {"match": "stdout_contains", "value": "active"},
      "continue_on": "seguir",
      "abort_on": "escalar",
      "justification": "por qué el paso es seguro",
      "timeout_s": 30
    }
  ]
}
```

Cualquier campo desconocido, faltante, con tipo incorrecto, `incident_id`
distinto, más de 6 pasos o más de 16 KiB invalida el plan completo. No hay
ejecución parcial de planes ambiguos.
