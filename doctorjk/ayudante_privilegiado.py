"""Helper privilegiado de Modo 3.

Este módulo corre como root vía sudoers y revalida el argv recibido antes de
ejecutarlo. Existe para no dar al usuario `doctorjk` permisos sudo directos
sobre `systemctl`, `rm` o `truncate`: el único comando sudo permitido es este
helper, y la política vive en Python con los mismos contratos que ejecutor.py.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from typing import Any

from doctorjk.config import load_config
from doctorjk.lista_blanca import WhitelistError, build_policy, validate_command

CONFIG_PATH = Path("/etc/doctorjk/config.toml")


def main() -> int:
    """Lee JSON por stdin, valida con política root-side y ejecuta el argv."""
    try:
        payload = json.loads(sys.stdin.read())
        argv = _read_argv(payload)
        config = load_config(CONFIG_PATH)
        validate_command(argv, build_policy(config))
    except (json.JSONDecodeError, ValueError, WhitelistError, OSError) as error:
        sys.stderr.write(f"rechazado por helper privilegiado: {error}\n")
        return 126

    try:
        completed = subprocess.run(
            argv,
            capture_output=True,
            text=True,
            timeout=float(payload["timeout_s"]),
            check=False,
        )
    except FileNotFoundError as error:
        sys.stderr.write(str(error) + "\n")
        return 127
    except PermissionError as error:
        sys.stderr.write(str(error) + "\n")
        return 126
    except subprocess.TimeoutExpired as error:
        stdout = error.stdout.decode() if isinstance(error.stdout, bytes) else (error.stdout or "")
        stderr = error.stderr.decode() if isinstance(error.stderr, bytes) else (error.stderr or "")
        sys.stdout.write(stdout)
        sys.stderr.write(stderr or f"tiempo agotado tras {payload['timeout_s']}s\n")
        return 124

    sys.stdout.write(completed.stdout)
    sys.stderr.write(completed.stderr)
    return completed.returncode


def _read_argv(payload: Any) -> tuple[str, ...]:
    if not isinstance(payload, dict):
        raise ValueError("payload debe ser objeto")
    raw_argv = payload.get("argv")
    timeout_s = payload.get("timeout_s")
    if not isinstance(raw_argv, list) or not raw_argv:
        raise ValueError("argv debe ser lista no vacía")
    if not all(isinstance(part, str) and part for part in raw_argv):
        raise ValueError("argv contiene argumentos inválidos")
    if isinstance(timeout_s, bool) or not isinstance(timeout_s, (int, float)) or timeout_s <= 0:
        raise ValueError("timeout_s inválido")
    return tuple(raw_argv)


if __name__ == "__main__":
    raise SystemExit(main())
