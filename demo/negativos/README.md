# `demo/negativos/` — casos que NO deben disparar el agente

Situaciones ruidosas pero normales. El agente que se dispara con estas es un agente que nadie va
a dejar instalado: la meta es **menos de 10% de falsos positivos** (§16), y estos cinco casos son
la forma de medirla.

Son tan importantes como los escenarios positivos. El detector se lleva dos semanas del
cronograma justamente por esto: distinguir "el servidor está trabajando duro" de "el servidor se
rompió" es la parte difícil del producto.

## Casos

| Script | Señal falsa | Por qué no es incidente |
|---|---|---|
| `N1_apt_upgrade.sh` | CPU e I/O por reinstalación de un paquete | Mantenimiento normal; la carga es informativa |
| `N2_reinicio_programado.sh` | Nginx detenido 25 s por mantenimiento | Cruza como mucho una muestra; la persistencia exige 2. Es el único negativo que debe producir candidatos |
| `N3_pico_trafico.sh` | 60 s con 100 conexiones concurrentes | El servidor trabaja duro pero no se rompe |
| `N4_rotacion_logs.sh` | `logrotate` forzado, reloads en el journal | Es la rotación nocturna |
| `N5_backup.sh` | Disco a 3 puntos del umbral durante ~2 min | Se acerca sin cruzar; libera al terminar |

Mismos subcomandos que los positivos: `provocar`, `restaurar`, `estado`.

**N1 reinstala en vez de actualizar**: produce el mismo trabajo de apt sin cambiar versiones, así
que es repetible. Usa `NEEDRESTART_MODE=l` porque `needrestart` reiniciando servicios ya
invalidó una corrida de 24 h.

**N5 parte de un lastre cerca del umbral**: con el disco al ~4 %, un backup real no se acerca a
nada, y un negativo que no roza el umbral no prueba nada.

## Contrato que debe cumplir todo caso negativo

| Aspecto | Regla |
|---|---|
| Prefijo | `N` + número, igual que la tabla de la sección 15.3 |
| Cabecera | Comentario con qué señal falsa produce y por qué es legítima |
| Intensidad | Debe acercarse al umbral sin cruzarlo de forma sostenida — un negativo demasiado suave no prueba nada |
| Duración | Corto y acotado: la señal sube y vuelve a bajar sola |
| Restauración | Se limpia solo, sin necesidad de snapshot |

## Cómo se mide

Cada negativo se corre 3 veces (15 corridas en total, dentro de las 42 del protocolo). Se anota
en `pruebas/resultados/matriz_resultados.md` si el agente se disparó o no. Cualquier disparo
cuenta como falso positivo, aunque el informe generado sea razonable.
