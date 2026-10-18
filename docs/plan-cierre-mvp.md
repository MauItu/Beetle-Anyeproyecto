# Plan de cierre del MVP v0.1

**Fecha:** 2026-09-05 · **Rama:** `mvp/integracion-modo-1` · **Estado base:** `ff08e0a` + ~4.600 líneas sin commitear
**Supersede:** la secuencia de `plan-mvp-hoy.md` (cuyo timebox de un día venció). Sus criterios de
calidad —las 5 salvaguardas, el sanitizador, la honestidad de la medición— siguen vigentes.

---

## 0. Regla de honestidad (heredada, no negociable)

Ningún resultado sin medir se escribe como medido. Si un bloque no alcanza su criterio, se cierra
en el estado que esté y **se documenta como no hecho**. Un MVP con recortes declarados es
defendible; uno con métricas inventadas no.

---

## 1. Punto de partida verificado

Verificado por ejecución directa el 2026-09-05, no por lectura del changelog:

| Comprobación | Resultado |
|---|---|
| `pytest pruebas/unitarias` en Linux | 347 pasaron / 0 fallaron |
| Las 5 salvaguardas de Modo 3 | Presentes en código, con suite negativa (23 tests) |
| `bash -n` sobre los 8 scripts | 8/8 OK |
| `shellcheck` como lo corre el CI | **Exit 1** — 5 hallazgos SC1091 |
| Modo 2 en VPS real | 4/4 escenarios con corrección real |
| Modo 3 en VPS real | dry-run + ejecución real + aborto forzado |
| Corridas de la matriz | 8 de 42, **todas con stub local** |
| Visibilidad del repo | PUBLIC |
| Ejecuciones de CI sobre la rama | 0 |

**Lo que está terminado:** el código de los tres modos. **Lo que falta es casi todo medición**, más
tres bloqueadores estructurales que no son técnicos.

---

## 2. Mapa de bloques

| Bloque | Qué cierra | Issues | Depende de | Esfuerzo estimado |
|---|---|---|---|---|
| **B0** | Consolidación: commit, CI, merge | #222 | — | 2–3 h |
| **B1** | Scripts de provocación | #203 | B0 | 1–2 sesiones |
| **B2** | Oráculos escritos antes | #204 | B1 | 1 sesión |
| **B3** | Las 42 corridas | #205 | B2 | 3–4 sesiones |
| **B4** | Tabulación y métricas | #206, #214 | B3 | 1 sesión |
| **B5** | Comprensibilidad | #215 | B3 | 1 sesión + personas |
| **B6** | Empaquetado, demo, presentación | #218, #219, #220 | B4 | 1–2 sesiones |
| **B7** | Bloqueadores estructurales | — | — | En paralelo |

Los esfuerzos son **estimaciones, no compromisos**. La referencia empírica es que Modo 2 necesitó
cuatro intentos en el VPS para cerrar un solo gate.

---

## B0 — Consolidación (urgente, hacer primero)

El trabajo de Modo 3 existe únicamente en un disco. Es el único riesgo con pérdida irreversible.

| # | Paso | Criterio de cierre |
|---|---|---|
| B0.1 | Añadir `# shellcheck disable=SC1091` en `install.sh:37` y los 4 `fix_*.sh` | `shellcheck` de CI sale 0 |
| B0.2 | Commitear en commits lógicos separados: Modo 3 / evidencia VPS / docs / fix de CI | Árbol limpio |
| B0.3 | `git push` | Rama en `origin` con el trabajo completo |
| B0.4 | Abrir PR a `main` | CI corre por primera vez sobre los 91+ commits |
| B0.5 | Esperar CI verde | Los 3 pasos (compileall, pytest, shellcheck) en verde en `ubuntu-latest` |
| B0.6 | Fusionar y etiquetar `v0.1.0-rc1` | Tag en `origin` |
| B0.7 | En el VPS: `sudo ./instalador/install.sh` | Modo 3 llega a `/opt/doctorjk` |
| B0.8 | Regenerar `REPORTE-VALIDACION-*.md` | El actual declara "Modo 3 sin empezar" y desinforma |
| B0.9 | Cerrar #222 con evidencia | Enlace al commit que cablea el pipeline |

**Trampa de B0.5:** `desplegar.yml` hace `git reset --hard origin/main` en `/home/beetle/Beetle`,
pero **no ejecuta `install.sh` ni reinicia el servicio**. El agente vivo corre desde
`/opt/doctorjk`. El merge no estrena nada por sí solo — por eso B0.7 es un paso aparte.

**Trampa de B0.1:** el arreglo se verificó con shellcheck 0.11.0 (`shellcheck-py`). El CI instala
por `apt` en `ubuntu-latest`, que trae 0.9.x/0.10.x. El comportamiento de SC1091 es estable entre
esas versiones, pero una versión distinta podría levantar hallazgos adicionales. Si el CI falla por
otro código, se arregla en el PR, no se relaja el paso.

---

## B1 — Scripts de provocación (#203)

`demo/` y `demo/negativos/` contienen **solo su `README.md`**. Sin esto no existe la Fase 8: los 42
resultados no son comparables si cada provocación es manual.

### Los 14 scripts

| Grupo | Scripts |
|---|---|
| Básicos | `01_servicio_caido.sh`, `02_disco_lleno.sh`, `03_memoria_agotada.sh`, `04_puerto_ocupado.sh` |
| Realistas | `05_disco_por_logs.sh`, `06_fuga_memoria.sh`, `07_cascada.sh`, `08_config_rota.sh`, `09_puerto_secuestrado.sh` |
| Negativos | `N1_apt_upgrade.sh`, `N2_reinicio_programado.sh`, `N3_pico_trafico.sh`, `N4_rotacion_logs.sh`, `N5_backup.sh` |

Cada uno: `#!/usr/bin/env bash`, `set -euo pipefail`, comentario de propósito, **y su propio
cleanup verificado**. Idempotentes: correrlos dos veces no rompe nada.

### Correcciones al enunciado de #203 que hay que aplicar

El enunciado de la tarea tiene tres supuestos que el VPS real invalida. No copiarlo literal:

| Supuesto de #203 | Realidad del VPS | Qué hacer |
|---|---|---|
| `fallocate -l 18G /tmp/relleno` llena el disco | El boot volume es de 150 GB, con 140 GB libres. Llenar `/` necesita **~138 GB** | `fallocate` no escribe bloques: es instantáneo a cualquier tamaño. Usar el tamaño real, o el bind aislado ya probado en Modo 2 |
| "Script que reserva RAM hasta OOM" | El VPS es compartido y **no tiene swap**. Un OOM real tumba nginx, postgres y el trabajo de todo el equipo | Acotar por cgroup: `systemd-run -p MemoryAccounting=yes -p MemoryMax=300M`, como ya se hizo en la corrida del 2026-09-02 |
| Provocaciones contra `postgresql` real | Es el Postgres compartido del equipo | Decisión pendiente — ver §B3, decisión D1 |

### Condición transversal

Todas las corridas van **con tráfico de fondo** (sección 15.4). Usar `hey -z 2m`, **nunca `-z 24h`**:
el tráfico se enciende solo durante la prueba y por 2 minutos como máximo.

**Criterio de cierre:** los 14 scripts escritos, cada uno reproduce su escenario de forma
confiable, y existe un snapshot fresco del VPS antes de empezar B3.

---

## B2 — Oráculos escritos antes (#204)

14 documentos en `pruebas/esperados/`, uno por escenario, **escritos antes de la primera corrida**.
Es lo que separa medir de justificar a posteriori.

Cada documento define: síntoma observable, causa raíz, solución esperada, señales que **no** deben
aparecer, y criterio de evaluación.

Los 6 oráculos que ya existen corresponden a las sesiones de Modo 2/3 en VPS, no a los 9 escenarios
canónicos. **No se reciclan**: se escriben los 14.

**Criterio de cierre:** 14 oráculos commiteados **antes** del primer commit de resultados de B3. El
orden de los commits es la prueba de que no se escribieron después.

---

## B3 — Las 42 corridas (#205)

27 positivas (9 × 3) + 15 negativas (5 × 3). Es el camino crítico real hacia v0.1.0 y el bloque más
caro.

### La corrección más importante de todo el plan

Las 8 corridas existentes usan **stub local**. Miden pipeline, salvaguardas y remediación — no
miden lo único que el producto vende. Las métricas "causa raíz correcta >80%", "guía útil >70%" y
"comprensibilidad >80%" **no tienen un solo dato con modelo real**.

**Las 42 corridas van con Cloudflare real.** Sin esto, v0.1.0 no se puede afirmar. Costo: el techo
es $80 en 6 meses y Cloudflare proyecta $0; lo que hay que vigilar es la **cuota de neuronas**, no
el dinero. Si se agota, el fallback documentado es DeepSeek V4 Flash — que además cierra el
pendiente del P0 #8 (el cambio de backend nunca se ejerció de verdad).

### Decisiones que hay que tomar antes de empezar

| # | Decisión | Opciones | Recomendación |
|---|---|---|---|
| **D1** | ¿Los escenarios golpean los servicios reales del VPS o unidades efímeras? | (a) Reales: mide el producto de verdad, con blast radius sobre el equipo. (b) Efímeras: seguro, pero deja sin probar la remediación de servicios reales | (a) para los escenarios 1, 4, 8, 9, **con snapshot fresco y ventana coordinada con el equipo**. La opción (b) ya se agotó: es exactamente lo que se hizo el 2026-09-02 |
| **D2** | ¿El escenario 7 (cascada) entra? | Es el más valioso —tres fallos, una causa— y el más peligroso | Dejarlo de último, con snapshot inmediatamente antes |
| **D3** | ¿`auto_fix=true` en las 42? | Mezcla diagnóstico con remediación en la misma corrida | Separar: las 27 positivas en Modo 1 para medir diagnóstico; una segunda pasada con `auto_fix` solo sobre los escenarios remediables, para #214 |

### Protocolo por corrida

1. Verificar estado limpio del VPS (`systemctl --failed` en 0, disco y memoria en baseline).
2. Encender tráfico de fondo (`hey -z 2m`).
3. Ejecutar la provocación.
4. Observar: instante de detección, de confirmación, de informe escrito.
5. Copiar el informe a `pruebas/resultados/<fecha>_<escenario>/`.
6. Cleanup y **verificación del cleanup**.
7. Registrar la fila en la matriz, incluida la discrepancia con el oráculo si la hay.

### Presupuesto de snapshots

El límite gratuito son 5 y `crear-snapshot.sh` **bloquea la creación del sexto** — no está
verificado si Oracle rechaza o cobra. Hay 2 en uso, 3 libres. Planificar: un snapshot base antes de
B3, uno antes de D2, y dejar uno de margen. Restaurar cuesta entre 2 y 13 minutos y **cambia el
host key de SSH** (`ssh-keygen -R` para todo el equipo).

**Criterio de cierre:** 42 corridas ejecutadas con oráculo previo, o el número que se alcance con
las faltantes documentadas como no ejecutadas y por qué.

---

## B4 — Tabulación y métricas (#206, #214)

Tabla de 9 escenarios × 7 métricas, más el bloque de negativos.

| Métrica | Meta | Dato hoy |
|---|---|---|
| Tasa de detección | > 90% | 8/8 con stub |
| Precisión de causa raíz | > 80% | **Sin dato con modelo real** |
| Falsos positivos | < 10% | **Sin dato** — no se corrió ningún negativo |
| Tiempo a informe | < 120 s | 65 s con stub; falta con latencia real de proveedor |
| Utilidad de la guía | > 70% | **Sin dato** |
| Comprensibilidad | > 80% | **Sin dato** |
| Corrección automática | > 85% | 5/6 con stub |

Nótese que **la tasa de falsos positivos no tiene ni una sola corrida**: los 5 casos negativos
nunca se ejercitaron. Es la métrica con más riesgo de sorpresa, porque el detector por persistencia
nunca se enfrentó a `apt upgrade` ni a una rotación de logs.

**Criterio de cierre:** matriz completa, con cada celda respaldada por un informe en
`pruebas/resultados/` y cada hueco marcado como hueco.

---

## B5 — Comprensibilidad (#215)

5 informes reales mostrados a 3–5 personas que **no** son administradores de sistemas. Dos
preguntas: ¿entendieron qué pasó? ¿podrían seguir los pasos?

Es la métrica que valida la tesis comercial entera —"lenguaje accesible para alguien no experto"—
y la única que no se puede automatizar ni acelerar. Depende de agendar personas, así que **conviene
arrancarla apenas B3 produzca los primeros 5 informes con modelo real**, en paralelo al resto de B3.

Los informes deben ir sanitizados y sin rutas de usuario, IPs ni tokens.

**Criterio de cierre:** respuestas registradas en `pruebas/comprensibilidad/`, con el porcentaje
calculado y las citas textuales de lo que no se entendió.

---

## B6 — Cierre de producto (#218, #219, #220)

| Issue | Qué es | Nota |
|---|---|---|
| #216 Arquitectura | **Ya escrito** (`docs/arquitectura.md`, sin commitear) | Cierra en B0 |
| #217 README | **Ya actualizado** (sin commitear) | Cierra en B0 |
| #218 Empaquetado para distribución | Depende de la decisión de repo privado (B7) | Bloqueado |
| #219 Demo | Necesita el puerto 80 accesible desde fuera — ya verificado `HTTP 200` | Listo para armar tras B4 |
| #220 Presentación | Se apoya en la matriz de B4 | Último |

---

## B7 — Bloqueadores estructurales (en paralelo, no son técnicos)

| # | Bloqueador | Estado | Quién lo resuelve |
|---|---|---|---|
| 1 | **Repositorio público** — contradice la decisión cerrada de código cerrado y bloquea #218 | Abierto desde la auditoría del 2026-08-31 | Requiere autorización humana. Escalarlo ya, no al final |
| 2 | **24 h continuas con el Detector cableado** | Dos intentos invalidados: el primero sin Detector, el segundo interrumpido por `unattended-upgrades` + `needrestart` | Tercer intento, con las actualizaciones automáticas pausadas durante la ventana |
| 3 | **Cambio de backend LLM nunca ejercido** | `llm.py` soporta el cambio por config, pero solo se ha hablado con Cloudflare | Se cierra gratis dentro de B3 corriendo 2–3 escenarios contra DeepSeek |
| 4 | **`NoNewPrivileges` removido a propósito** | Decisión razonada y documentada en `doctorjk.service:38`, con control compensatorio en `/etc/sudoers.d/doctorjk` | Registrarla como decisión firmada, no solo como comentario en la unidad |

---

## 3. Orden de ejecución recomendado

```
B0  (hoy, 2-3 h)  ─────────────────────────────────► desbloquea todo
 │
 ├─ B7.1 escalar visibilidad del repo  ────────────► en paralelo, bloquea #218
 │
 └─ B1 scripts (1-2 ses.) ─► B2 oráculos (1 ses.) ─► B3 corridas (3-4 ses.)
                                                      │      │
                                                      │      └─► B7.2 ventana 24 h
                                                      │      └─► B7.3 DeepSeek
                                                      │
                                    B5 comprensibilidad ◄┘ (arranca con los 5 primeros informes)
                                                      │
                                                      └─► B4 métricas ─► B6 ─► v0.1.0
```

## 4. Definición de "MVP terminado"

| # | Criterio | Cómo se demuestra |
|---|---|---|
| 1 | El trabajo está integrado y respaldado | PR fusionado, CI verde, tag en `origin` |
| 2 | Los tres modos funcionan en hardware real | Ya demostrado para los tres |
| 3 | Las 5 salvaguardas están completas y verificadas | Ya demostrado: suite negativa + aborto real |
| 4 | La medición es real y con modelo real | 42 corridas con Cloudflare y oráculo previo |
| 5 | Las 7 métricas tienen un número | Matriz de B4, con los huecos marcados |
| 6 | Un no experto entiende el informe | #215 con ≥80% |
| 7 | El estado es auditable | `progreso-mvp.md` dice qué falta, sin adornos |

**Lo que NO es criterio de terminado:** #221 (backend web, fuera de alcance permanente), y #218 si
la decisión de visibilidad del repo no llega a tiempo — en ese caso se entrega `install.sh` desde
el repo y se declara el recorte.

---

## 5. Riesgo principal

No es el código: está completo y probado. Es que **B3 descubra que el modelo real diagnostica peor
que el stub**. Todo lo medido hasta hoy asume un diagnóstico correcto porque el stub lo entregaba
por construcción. La primera corrida con Cloudflare contra un oráculo escrito antes es el momento
de verdad del proyecto, y llega recién en B3.

Mitigación: ordenar B3 empezando por los 4 escenarios básicos, que son los de causa raíz más
evidente. Si ahí la precisión ya cae bajo 80%, el problema es del prompt (#191, #194) y hay que
iterarlo antes de gastar las 27 corridas restantes.
