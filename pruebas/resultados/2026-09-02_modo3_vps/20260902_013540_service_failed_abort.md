# Informe de incidente — service_failed

- **Incidente:** `da970e9398c44a87af5f41e6b83b67f5`
- **Recurso:** `service:doctorjk-test-svc.service`
- **Detectado:** 2026-09-02T01:35:35.924099+00:00
- **Confirmado:** 2026-09-02T01:35:40.951108+00:00
- **Informe generado:** 2026-09-02T01:36:40.978642+00:00
- **Diagnóstico por:** stub-abort

---

## DIAGNOSTICO

La unidad efimera fue detenida para probar aborto.

---

## Corrección automática (Modo 3)

- **Resultado:** Corrección abortada — requiere revisión manual
- **Inicio:** 2026-09-02T01:36:41.058128+00:00
- **Fin:** 2026-09-02T01:36:41.151790+00:00
- **Dry-run:** no
- **Escalamiento:** verificación inesperada; se aborta
- **Pasos pendientes:** 1

### Paso 1

- **Comando:** `systemctl restart doctorjk-test-svc.service`
- **Verificación:** `systemctl is-active doctorjk-test-svc.service`
- **Decisión:** verificación inesperada; se aborta
- **Justificación:** paso efimero para probar aborto

**stdout verificación:**
```
active
```
