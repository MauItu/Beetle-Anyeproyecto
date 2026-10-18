# Plan de cierre del MVP v0.1 — un solo día

**Fecha objetivo:** 2026-09-01 · **Ejecuta:** agente de IA con puntos de control humanos
**Rama:** `mvp/integracion-modo-1` (91 commits, 319 tests en verde, sin push)
**Audiencia de la entrega:** revisión técnica del equipo
**Alcance decidido por MauItu:** Modo 3 incluido **con ejecución real**

> Este plan supersede el orden de `plan-finalizacion-mvp.md` §9 solo en la
> secuencia y los recortes. Sus criterios de calidad —las 5 salvaguardas, el
> sanitizador, la honestidad de la medición— siguen vigentes sin excepción.

---

## 0. Objeción registrada antes de ejecutar

Cerrar hoy Modo 2 en VPS + Modo 3 completo con ejecución real + medición
completa **no es un objetivo alcanzable con margen**. Base fáctica, no opinión:

- Modo 2 lleva **tres intentos reales** en el VPS (§9.4, §9.5, §9.7 de
  `progreso-mvp.md`), los tres detenidos por un hallazgo distinto.
- Los dos mecanismos que corrigen el último bloqueo —unidades reales efímeras
  en `/run/systemd/system/` y aislamiento de `/var/log`+journal— **nunca se
  ejercitaron en el VPS**. Su primera ejecución es hoy.
- Modo 3 no tiene una sola línea escrita: faltan `planificador.py`,
  `lista_blanca.py`, `ejecutor.py`, las dataclasses del plan y el prompt.
- Las 42 corridas de la matriz (#203–#206) no existen y no caben en un día.

**Decisión tomada:** se ejecuta igual, con recortes declarados (§2), timeboxes
duros (§3) y una regla de corte por bloque. Lo que no alcance **se documenta
como no hecho**, nunca como hecho. Un MVP viable con recortes honestos es
defendible ante el equipo; uno con métricas inventadas no.

---

## 1. Definición de "listo" para hoy

El MVP está listo cuando el equipo puede ver, en el repositorio y en el VPS,
esto y nada menos:

| # | Criterio | Cómo se demuestra |
|---|---|---|
| 1 | El trabajo existe fuera de una máquina | Rama en `origin`, PR abierto, tag de respaldo |
| 2 | Modo 1 funciona en hardware real | Ya demostrado (§7.2): 4 incidentes, Cloudflare real |
| 3 | Modo 2 corrige de verdad, sin humano | Al menos **3 de 4** escenarios ejecutados con `auto_fix=true` en el VPS y medidos |
| 4 | Modo 3 existe con las **5 salvaguardas completas** | Suite negativa en verde + al menos **1 plan ejecutado de verdad** en el VPS |
| 5 | La medición es real aunque sea corta | Matriz con las corridas efectivamente hechas y sus oráculos escritos ANTES |
| 6 | El código está integrado | PR fusionado a `main`, CI verde, tag `v0.1.0-rc1` |
| 7 | El estado es auditable | `progreso-mvp.md` y `arquitectura.md` dicen qué falta, sin adornos |

**No es criterio de listo hoy:** las 42 corridas, la distribución cerrada
(#218), la prueba de comprensibilidad (#215), la presentación (#220), el
backend web (#221, fuera de alcance permanentemente).

---

## 2. Recortes declarados

Se declaran acá para que nadie los descubra como omisión en la revisión.

| Recorte | Qué se hace en su lugar | Por qué es aceptable hoy |
|---|---|---|
| 42 corridas de la matriz | Las corridas realmente ejecutadas hoy (estimado 8–14), con oráculo escrito antes de cada una | La metodología queda demostrada; el volumen es repetición mecánica posterior |
| `memory_low` con presión real de memoria | Se ejercita acotado por cgroup (`systemd-run -p MemoryMax=`) o se salta y se documenta | El VPS es compartido y no hay swap: cruzar 512 MB reales arriesga la máquina de todo el equipo |
| Modo 3 sobre servicios reales del VPS | Modo 3 real solo sobre **unidades efímeras propias** y archivos bajo el bind aislado | La salvaguarda vale igual; el blast radius no |
| Empaquetado cerrado (#218) | `install.sh` desde el repo, como hoy | La audiencia es el equipo, no un cliente externo |
| Comprensibilidad (#215) y presentación (#220) | No se hacen | No aplican a una revisión técnica |
| Visibilidad pública del repo | Se abre la decisión, no se ejecuta sin autorización | Cambiar visibilidad es acción externa irreversible en su efecto (forks/caché ya existentes) |

---

## 3. Reglas de ejecución (obligatorias para el agente)

1. **Timebox duro por bloque.** Al vencerse, se cierra el bloque en el estado
   que esté, se documenta y se pasa al siguiente. No se persigue el bloque
   perfecto a costa de los siguientes.
2. **Punto de control humano antes de cada acción mutante en el VPS.** Igual
   que en los tres intentos anteriores. El agente propone, MauItu autoriza.
3. **Nada de salvaguardas a medias.** Si Modo 3 no llega a tener las 5, se
   entrega en dry-run y se dice. No se entrega con 4.
4. **Ningún resultado sin medición se escribe como medido.** Regla 10 de
   `plan-mvp.md`.
5. **Un solo `git push --force` no autorizado = falla del plan.** `main` está
   protegida; se entra por PR.
6. **Snapshot del VPS antes del primer `auto_fix=true`.** Hay 4 de 5 cupos
   libres; se usa uno.
7. Si un bloque descubre un defecto real de diseño, se corrige el defecto
   —no se rodea— y se anota en `progreso-mvp.md`. Es lo que hizo salir bien
   los tres intentos anteriores.

---

## 4. Secuencia

Decisión clave de orden: **una sola ventana de VPS para Modo 2 y Modo 3**, no
dos. Los tres intentos previos gastaron su tiempo en repetir Paso 0 + Fase A
desde cero. Escribiendo Modo 3 primero, el mismo despliegue, el mismo juego de
unidades efímeras y el mismo aislamiento de `/var/log` sirven para validar los
dos modos seguidos. Ahorra ~1 hora y una repetición completa del preflight.

```text
B0 protección  ──> B1 Modo 3 local ──> B2 ventana única VPS ──> B3 medición ──> B4 entrega
   0:20              3:00                 3:00                    1:00           1:30
```

Total estimado: **8 h 50 min** de trabajo efectivo, sin contar esperas de
autorización. Es un día completo sin margen. La regla de corte de §3.1 existe
justamente porque va a hacer falta.

---

## B0 — Proteger el trabajo (0:20) · sin dependencias

Hoy los 91 commits existen **solo en el disco de MauItu**. Ninguna rama remota
los contiene. Este bloque va primero porque todo lo demás aumenta el valor de
lo que se puede perder.

| Paso | Acción | Verificación |
|---|---|---|
| B0.1 | `git push -u origin mvp/integracion-modo-1` | `git ls-remote origin mvp/integracion-modo-1` devuelve el SHA local |
| B0.2 | Tag de respaldo `respaldo/pre-modo3-2026-09-01` y push del tag | `git ls-remote --tags origin` lo lista |
| B0.3 | Abrir PR **draft** `mvp/integracion-modo-1 → main` con el resumen de Gates 1–4 | `gh pr view` muestra el PR y CI arrancando |
| B0.4 | Commit del `progreso-mvp.md` modificado que está sin commitear (927 líneas de diff) | `git status` limpio |
| B0.5 | Plantear a MauItu la decisión de visibilidad del repo (P0 de la auditoría) — **no ejecutar sin respuesta** | Decisión registrada en este documento |

**Criterio de corte:** si el push falla por credenciales, se crea un bundle
(`git bundle create`) fuera del repo y se sigue. No se pierde el día por esto.

---

## B1 — Modo 3 completo en local (3:00) · depende de B0

Todo local, sin VPS, sin autorizaciones. Es el bloque más largo y el único que
no puede recortarse sin romper el criterio 4 de §1.

### B1.1 — Contratos (0:30)

En `doctorjk/modelos.py`, dataclasses inmutables: `CorrectionStep`,
`CorrectionPlan`, `ExecutionResult`, `EscalationState`.

Cada `CorrectionStep` lleva: `argv: tuple[str, ...]` de acción, argv de
verificación, resultado esperado estructurado, condición de continuar,
condición de abortar, justificación en español y timeout. **argv, nunca una
cadena de shell** — es lo que hace validable la lista blanca.

`test(modelos): freeze correction plan contracts`

### B1.2 — Salvaguarda 1: lista blanca (0:45)

`doctorjk/lista_blanca.py`. Valida argv **y recurso**:

- `systemctl start|restart <unidad de servicios_vigilados o unidad_memoria_aprobada>`
- `truncate -s 0 <archivo regular bajo raíz aprobada>`
- borrado **no recursivo** de archivo regular bajo rutas aprobadas
- verificaciones de solo lectura explícitas (`systemctl is-active`, `df`, `ss`)

Rechaza: metacaracteres, pipes, redirecciones, `rm -rf`, `dd`, `mkfs`,
`chmod 777`, rutas relativas, symlinks que escapan de la raíz aprobada,
servicios no configurados, argumentos extra. **No** se implementa la excepción
`sync; echo 3 > drop_caches` de #208 ni instalación de paquetes.

`feat(lista_blanca): validate structured commands and resources`

### B1.3 — Planificador (0:30)

`doctorjk/planificador.py` + `prompts/planificador.md`. JSON estricto: campo
desconocido, faltante, con tipo malo, con más de N pasos o más de X KB
**invalida el plan completo** y no ejecuta nada. Reusa el cliente de `llm.py`
y solo acepta `SanitizedEvidence`, igual que el diagnosticador.

`feat(planificador): parse strict structured correction plans`

### B1.4 — Salvaguarda 4: ejecutor (0:45)

`doctorjk/ejecutor.py`. Por paso: revalidar contra la lista blanca → ejecutar
(`subprocess.run` con lista, `check=False`, `timeout=`, sin `shell`) → capturar
→ ejecutar verificación aprobada → continuar solo si coincide → **abortar al
primer resultado inesperado**, sin reintentos, dejando pasos pendientes para
escalamiento.

```text
feat(ejecutor): execute validated correction plans step by step
feat(ejecutor): abort and escalate on the first unexpected result
```

### B1.5 — Salvaguardas 2, 3 y 5: cableado y auditoría (0:30)

- Precedencia CLI/TOML resuelta y **registrada en el log sin ambigüedad**.
- Instalación nueva = Modo 1, `auto_fix=false`, `dry_run=true`.
- `modo_remediacion="automatico"` sin opt-in ⇒ solo diagnóstico.
- Con `dry_run=true` ⇒ genera, valida, audita, **no ejecuta**; informe marcado
  `[DRY-RUN] Ningún comando fue ejecutado`.
- Auditoría: timestamp, argv, código, stdout, stderr, verificación, decisión y
  justificación → journald **e** informe, todo por `sanitizador.sanitize()`.
- `main.py`: `build_incident_pipeline()` enruta a Modo 2 o Modo 3 según
  `modo_remediacion`, sin duplicar el camino del Modo 1.

```text
feat(remediador): enforce dry-run and explicit automatic-fix opt-in
feat(remediador): persist complete sanitized Mode 3 audit trails
```

### B1.6 — Suite negativa (0:30) · **gate de salida del bloque**

Los 10 casos de `plan-finalizacion-mvp.md` §6.6, sin excepción: `rm -rf /`,
pipe/redirección, traversal, symlink fuera de raíz, servicio no permitido,
timeout, paso 2 falla y 3–4 no corren, JSON malformado, stdout con secreto,
dry-run no muta estado, ausencia de auto-fix no muta estado.

```text
test(lista_blanca): reject destructive and escaping commands
test(ejecutor): verify dry-run abort and audit safeguards
```

**Criterio de salida:** suite completa en verde (esperado ≥ 350 tests) +
`compileall` + `git diff --check`. **Si a las 3:00 falta cualquiera de las 5
salvaguardas, Modo 3 se congela en dry-run** y B2 se recorta en consecuencia.
Nunca se lleva al VPS una salvaguarda incompleta.

---

## B2 — Ventana única en el VPS (3:00) · depende de B1 · **autorización humana**

Un solo despliegue, un solo preflight, un solo juego de andamiaje efímero, dos
modos validados. Retoma el protocolo §9.2 desde donde paró §9.7.

### B2.0 — Preflight y despliegue (0:30)

1. Snapshot del VPS (`crear-snapshot.sh pre-modo3`) — hay 4 cupos libres.
2. Verificar timer de `apt-daily-upgrade`: si dispara dentro de la hora, esperar.
3. Línea base de §9.1: 6 servicios activos, carga, disco, memoria.
4. Deploy por `git archive HEAD` + `install.sh`, backup de `config.toml`
   **después** de la migración (bug ya corregido en §9.2.0 — no reintroducirlo).
5. `sudo -n -l` como usuario `doctorjk` real: exactamente los scripts vetted.

### B2.1 — Andamiaje efímero (0:20) · **primera ejecución real de estos mecanismos**

- Unidades reales efímeras en `/run/systemd/system/`: `doctorjk-test-svc`,
  `doctorjk-test-owner` (corrige el hallazgo de §9.7: systemd recolectaba las
  transitorias tras un `stop` limpio).
- Filtro de mounts confirmado (`puntos_montaje_vigilados = ["/"]`) **antes** de
  bajar `disco_pct`.
- Stub OpenAI-compatible local para no gastar Cloudflare en los escenarios que
  no evalúan el diagnóstico.

### B2.2 — Modo 2 real, `auto_fix=true` (1:00) · resto de §9.7 + Fase C

Orden: servicio → puerto → disco. Cada escenario: provocar, medir
detección→corrección, verificar postcondición, cleanup, verificar salud.

| Escenario | Provocación | Métrica del criterio #199 |
|---|---|---|
| `service_failed` | `kill -9` a `doctorjk-test-svc` | tiempo hasta unidad activa |
| `port_occupied` | ocupante sobre `doctorjk-test-owner` | tiempo hasta puerto devuelto |
| `disk_full` | filler bajo el bind aislado | **< 2 min sin intervención humana** |
| `memory_low` | `systemd-run -p MemoryMax=` | si no cabe en tiempo: se salta y se documenta |

**Gate obligatorio antes de `fix_disco.sh` real:** confirmar el aislamiento de
`/var/log` + `/run/log/journal` por `nsenter` al namespace real del proceso,
incluyendo el centinela de escritura. **Si no se confirma, no se ejecuta ese
escenario** — se documenta como saltado y se sigue con los otros. Sin
aislamiento, `fix_disco.sh` borraría logs legítimos del VPS compartido
(hallazgo de §9.7). El bind se monta, se usa y se retira **dentro** del
sub-paso: `recolector.py` llama `journalctl` para cualquier incidente, así que
dejarlo montado rompería la evidencia de los demás escenarios.

### B2.3 — Modo 3 real (0:50)

`modo_remediacion="automatico"`, `dry_run=false`, `auto_fix=true`, **solo**
sobre el andamiaje efímero.

1. Un escenario en dry-run primero: plan generado, validado, auditado, cero
   mutación. Se conserva el informe como evidencia de demo.
2. Un escenario **ejecutado de verdad**: `doctorjk-test-svc` caído → plan real
   del modelo → lista blanca → ejecución paso a paso → verificación → informe
   con la bitácora completa sanitizada.
3. Un escenario de **aborto forzado**: plan cuyo paso 2 falla su verificación;
   se comprueba que 3 y 4 no corren y que escala.

Es el criterio 4 de §1. Un solo plan ejecutado de verdad, auditado y con
aborto demostrado vale más ante el equipo que cuatro en dry-run.

### B2.4 — Restauración y verificación de salud (0:20)

Fase E del protocolo: config repuesta, unidades efímeras removidas, binds
desmontados, informes espurios borrados, `doctorjk.service` estable, estado
final **idéntico** a la línea base de §9.1, verificado campo por campo.

**Criterio de corte del bloque:** si a las 3:00 no se llegó a B2.3, se
restaura igual (B2.4 no es opcional nunca) y Modo 3 se demuestra en local con
la suite negativa + los informes de dry-run. Se documenta como "salvaguardas
completas y probadas; ejecución real pendiente de ventana de VPS".

---

## B3 — Medición mínima honesta (1:00) · depende de B2

Sustituye las 42 corridas por lo realmente ejecutado, con la misma metodología.

1. `pruebas/esperados/` — el oráculo de cada escenario **escrito antes** de leer
   su resultado. Los de B2 se escriben en B2; acá se completan los faltantes.
2. `demo/` — los provocadores reproducibles realmente usados, como scripts, no
   como comandos sueltos en un documento.
3. `pruebas/resultados/matriz-v0.1.md` — una fila por corrida:

   | Escenario | Detectado | Causa raíz correcta | Tiempo a informe | Corregido | FP |

4. Cabecera obligatoria de la matriz: **"N corridas de las 42 previstas por
   #203–#206; el resto no se ejecutó"**. Sin esa línea la matriz es engañosa.
5. Los porcentajes se calculan solo si N ≥ 8; con menos se reportan los conteos
   crudos. Un "100 % de detección" sobre 3 corridas no es un porcentaje útil.

`test(resultados): record measured runs and their oracles`

---

## B4 — Entrega para revisión técnica (1:30) · depende de B3

1. **CI verde** en el PR de B0.3; sacar de draft.
2. `docs/arquitectura.md` (#217, entregable de Fase 10 que nunca se escribió):
   diagrama ASCII del pipeline, contrato de cada módulo, las 5 salvaguardas y
   por qué `SanitizedEvidence` es un tipo y no un `str`. Para quien no ve el
   código fuente.
3. `README.md`: instalación, operación, los tres modos y cómo se apagan.
4. `progreso-mvp.md`: estado real al cierre, incluidos los recortes de §2 y lo
   que falló hoy. **Es el documento que da credibilidad al resto.**
5. Merge del PR a `main` (rama protegida, entra por PR).
6. Tag `v0.1.0-rc1` sobre el commit efectivamente probado en el VPS.
7. Guion de demo de 10 min para el equipo:

   | Minuto | Qué se muestra |
   |---|---|
   | 0–2 | Instalación cronometrada (14,3 s medidos) y las dos unidades activas |
   | 2–5 | Incidente real → informe en español con diagnóstico de Cloudflare |
   | 5–7 | Modo 2: corrección determinista y su anexo de auditoría en el informe |
   | 7–9 | Modo 3: plan generado, lista blanca rechazando un comando destructivo, ejecución auditada |
   | 9–10 | Matriz de medición y la lista honesta de lo que falta |

8. **Respaldo de demo:** los informes ya en disco del VPS sirven si la demo en
   vivo falla. Se copian sanitizados al repo antes de cerrar.

---

## 5. Qué queda pendiente después de hoy

Se escribe acá para que la revisión lo vea sin tener que preguntarlo:

- Las corridas restantes hasta 42 y los umbrales del release (§8 de
  `plan-finalizacion-mvp.md`): detección >90 %, causa raíz >80 %, FP <10 %,
  corrección >85 %, comprensibilidad >80 %.
- `memory_low` con presión real, si hoy se salta.
- Modo 3 sobre servicios reales de producción, no solo unidades efímeras.
- Distribución cerrada (#218) y visibilidad privada del repositorio (#166).
- Comprensibilidad (#215), demo formal (#219) y presentación (#220).
- Los 50 issues #173–#222 siguen abiertos: cerrarlos **solo** con evidencia de
  su criterio de avance, uno por uno, no en lote.

---

## 6. Innegociable durante todo el día

- Las 5 salvaguardas del Modo 3, completas o ninguna.
- Ninguna evidencia llega al LLM sin pasar por `sanitizador.py`.
- Sin `shell=True`, sin `except Exception`, sin `print`, sin estado global.
- Identificadores en inglés; comentarios, docstrings y logs en español.
- Ningún servicio real del VPS (`nginx`, `postgresql`, `appcarga`, `cron`) se
  toca. El andamiaje es efímero y propio.
- Cada acción mutante en el VPS pasa por punto de control humano.
- Lo no medido se escribe como no medido.
