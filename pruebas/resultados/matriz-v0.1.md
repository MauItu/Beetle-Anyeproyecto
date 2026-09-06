# Matriz v0.1

8 corridas de las 42 previstas por #203-#206; el resto no se ejecutó.

Esta matriz registra el estado honesto tras el bloque local B1 y la ventana de
VPS: Modo 2 ejecutó correcciones reales para servicio, puerto, disco y memoria;
Modo 3 ejecutó una corrección real y un aborto forzado sobre unidad efímera.

Nota de medición: las dos filas dry-run no tuvieron oráculo escrito en
`pruebas/esperados/` antes de la corrida; se conservan como evidencia técnica.
Las filas reales posteriores sí tienen oráculo previo. Todas las filas usan stub
local OpenAI-compatible, así que miden pipeline, salvaguardas y remediación; no
miden calidad diagnóstica de Cloudflare.

| Escenario | Detectado | Causa raíz correcta | Tiempo a informe | Corregido | FP |
|---|---|---|---|---|---|
| service_failed efímero Modo 3 dry-run | Sí | Sí, por stub local | 65 s | No, dry-run | No |
| port_down efímero Modo 3 dry-run | Sí | Parcial, por stub local | 65 s | No, dry-run | No |
| service_failed efímero Modo 2 real | Sí | Sí, por stub local | 65 s | Sí | No |
| service_failed efímero Modo 3 real | Sí | Sí, por stub local | 65 s | Sí | No |
| port_occupied efímero Modo 2 real | Sí | Sí, por stub local | 65 s | Sí | No |
| service_failed efímero Modo 3 aborto | Sí | Sí, por stub local | 65 s | No, aborto esperado | No |
| disk_full aislado Modo 2 real | Sí | Sí, por stub local | 65 s | Sí | No |
| memory_low cgroup Modo 2 real | Sí | Sí, por stub local | 65 s | Sí | No |

## Métricas sobre estas 8 corridas

| Métrica | Resultado | Nota |
|---|---:|---|
| Detección | 8/8 (100%) | Incluye dry-run y aborto |
| Causa raíz correcta | 7/8 (87,5%) | `port_down` dry-run queda parcial |
| Corrección real exitosa | 5/6 (83,3%) | Excluye dry-run; el aborto cuenta como no resuelto por diseño |
| Falsos positivos | 0/8 (0%) | No hubo negativos en esta tanda |
