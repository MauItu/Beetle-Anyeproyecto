# `demo/` — escenarios que provocan incidentes

Scripts que rompen el servidor de pruebas a propósito, de forma controlada y repetible. Son la
materia prima de la medición: sin escenarios reproducibles no hay forma de calcular tasa de
detección ni precisión de causa raíz.

**Solo corren en `beetle-vps` y como root.** Lo comprueban ellos mismos y se niegan a correr en
cualquier otra máquina.

## Uso

Cada escenario tiene tres subcomandos:

```bash
sudo demo/02_disco_lleno.sh provocar    # rompe y deja la falla sostenida
sudo demo/02_disco_lleno.sh estado      # activo / inactivo, sin tocar nada
sudo demo/02_disco_lleno.sh restaurar   # deshace exactamente lo que hizo provocar, y lo verifica
```

Si `provocar` no llega al final, se restaura solo lo que alcanzó a hacer.

## Escenarios

| Script | Provoca | Señales esperadas |
|---|---|---|
| `01_servicio_caido.sh` | SIGKILL a PostgreSQL | servicio + puerto 5432 caídos |
| `02_disco_lleno.sh` | Archivo grande lleva `/` al 93 % | `disk_full` |
| `03_memoria_agotada.sh` | Un servicio retiene memoria hasta dejar ~350 MB | `memory_low` |
| `04_puerto_ocupado.sh` | Otro proceso toma el 5432 y PostgreSQL no arranca | `port_occupied` (*) |
| `05_disco_por_logs.sh` | DEBUG activado hace 6 h, sin rotación | `disk_full` |
| `06_fuga_memoria.sh` | Fuga gradual de 128 MB cada 5 s | `memory_low` (~8 min) |
| `07_cascada.sh` | Disco lleno hasta que el agente lo examina → PostgreSQL cae → la app pierde la base | disco + servicio + puerto |
| `08_config_rota.sh` | Línea inválida en `pg_hba.conf` + reinicio | servicio + puerto 5432 caídos |
| `09_puerto_secuestrado.sh` | PostgreSQL parado y otro proceso toma el 5432 | `port_occupied` (*) |
| `trafico_fondo.sh` | Tráfico moderado, 2 minutos como máximo | — |

(*) El monitor no emite la señal de servicio cuando su puerto lo ocupa otro proceso: así el
Modo 2 no reinicia PostgreSQL mientras el puerto siga tomado. Es diseño, no falta de detección.

Los negativos están en [negativos/](negativos/README.md). Lo que se espera de cada uno, en
[pruebas/esperados/](../pruebas/esperados/).

## Correcciones al enunciado de #203

El enunciado original tenía supuestos que el VPS real invalida. **No se copió literal:**

| Enunciado | Problema | Qué se hizo |
|---|---|---|
| `systemctl stop postgresql` = servicio caído | Es una parada **ordenada**, no una caída, y no genera ningún evento de advertencia | SIGKILL al proceso principal |
| `fallocate -l 18G` llena el disco | El disco tiene ~140 GB libres; 18 GB no cruzan nada | Tamaño calculado contra el umbral real |
| Reservar RAM "hasta OOM" | Sin swap y compartido: un OOM real puede matar PostgreSQL | Consumo exacto, `OOMScoreAdjust=1000`, `RuntimeMaxSec` |
| Cascada llenando el disco | Sin bloques reservados, al 100 % caen `journald`, `sshd` y `tailscaled` | Reserva temporal de 3 GB para root con `tune2fs` |
| "Modificar `pg_hba.conf`" | PostgreSQL sigue arriba y ninguna señal vigilada lo nota | El fallo real de una config rota: el siguiente arranque |

## Reglas que cumplen todos los scripts

- **Nada descriptivo al journal.** El agente lee el journal como evidencia; si un script
  registrara "rompiendo pg_hba.conf", el modelo copiaría la respuesta. Todo el registro va a
  stdout y a `/var/lib/demo-escenarios/registro.log`, que el agente no recolecta.
- **Respaldos fuera de `/etc`.** El recolector busca cambios recientes en `/etc`; un `.bak` al
  lado del archivo roto sería una pista que un servidor real no tendría.
- **Nombres realistas.** Las unidades se llaman `reportes-batch`, `pgbouncer`, `cache-warmup`:
  nada que diga "demo" o "prueba" en la evidencia.
- **Un escenario a la vez**, con candado en `/run/demo-escenario.activo`.
- **Umbrales leídos de `/etc/doctorjk/config.toml`**, no copiados: si la configuración cambia,
  el escenario no deja de cruzar en silencio.

## Antes de una tanda de corridas

1. Snapshot fresco: `.github/scripts/crear-snapshot.sh antes-de-corridas` (desde tu portátil).
2. Archivar `/var/lib/doctorjk/informes/` entre corrida y corrida: el recolector incluye en la
   evidencia los nombres de los informes previos.
3. Arrancar `trafico_fondo.sh` justo antes de cada `provocar`.
