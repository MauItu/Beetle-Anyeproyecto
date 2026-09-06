"""Lista blanca de comandos para Modo 3.

Valida argv y recurso antes de que ejecutor.py toque el sistema. La política es
cerrada por defecto: solo pasan comandos explícitos, con número exacto de
argumentos, rutas absolutas y unidades systemd aprobadas por configuración.
"""

from __future__ import annotations

import re
from dataclasses import dataclass
from pathlib import Path

from doctorjk.config import AppConfig


class WhitelistError(ValueError):
    """Comando rechazado por la lista blanca de Modo 3."""


_SYSTEMD_UNIT_PATTERN = re.compile(r"^[A-Za-z0-9@_.\-]+$")
_FORBIDDEN_CHARS = frozenset({"|", ">", "<", ";", "&", "$", "`", "\n", "\r"})


@dataclass(frozen=True)
class WhitelistPolicy:
    """Política concreta para validar recursos de Modo 3.

    Las raíces de archivos no salen del modelo: las inyecta el agente desde
    configuración o pruebas. Así el LLM nunca puede ampliar su propio perímetro.
    """

    allowed_services: frozenset[str]
    approved_file_roots: tuple[Path, ...]


def build_policy(config: AppConfig) -> WhitelistPolicy:
    """Construye la política mínima desde AppConfig.

    reports_dir queda aprobado para operaciones de archivo porque es el único
    árbol propio del agente en una instalación normal. El VPS puede inyectar una
    raíz aislada adicional en pruebas, sin cambiar config.toml.
    """
    services = set(config.monitored_services)
    services.update(port.service for port in config.monitored_ports)
    if config.approved_memory_unit:
        services.add(config.approved_memory_unit)
    return WhitelistPolicy(
        allowed_services=frozenset(services),
        approved_file_roots=(config.reports_dir,),
    )


def validate_command(argv: tuple[str, ...], policy: WhitelistPolicy) -> tuple[str, ...]:
    """Devuelve argv si está permitido; lanza WhitelistError si no."""
    _validate_argv_shape(argv)
    command = argv[0]
    if command == "systemctl":
        return _validate_systemctl(argv, policy)
    if command == "truncate":
        return _validate_truncate(argv, policy)
    if command == "rm":
        return _validate_rm(argv, policy)
    if command == "df":
        return _validate_df(argv)
    if command == "ss":
        return _validate_ss(argv)
    raise WhitelistError(f"comando no permitido: {command}")


def _validate_argv_shape(argv: tuple[str, ...]) -> None:
    if not argv:
        raise WhitelistError("argv vacío")
    for part in argv:
        if not isinstance(part, str) or not part:
            raise WhitelistError(f"argumento inválido: {part!r}")
        if any(char in part for char in _FORBIDDEN_CHARS):
            raise WhitelistError(f"metacaracter no permitido en argumento: {part!r}")


def _validate_systemctl(argv: tuple[str, ...], policy: WhitelistPolicy) -> tuple[str, ...]:
    if len(argv) != 3:
        raise WhitelistError("systemctl exige acción y unidad exactas")
    action, unit = argv[1], argv[2]
    if action not in {"start", "restart", "is-active"}:
        raise WhitelistError(f"acción systemctl no permitida: {action}")
    if _SYSTEMD_UNIT_PATTERN.fullmatch(unit) is None:
        raise WhitelistError(f"unidad systemd inválida: {unit!r}")
    if unit not in policy.allowed_services:
        raise WhitelistError(f"unidad systemd no aprobada: {unit}")
    return argv


def _validate_truncate(argv: tuple[str, ...], policy: WhitelistPolicy) -> tuple[str, ...]:
    if len(argv) != 4 or argv[1:3] != ("-s", "0"):
        raise WhitelistError("truncate solo permite: truncate -s 0 <archivo>")
    _validate_regular_file(argv[3], policy)
    return argv


def _validate_rm(argv: tuple[str, ...], policy: WhitelistPolicy) -> tuple[str, ...]:
    if len(argv) != 2:
        raise WhitelistError("rm solo permite borrar un archivo regular")
    _validate_regular_file(argv[1], policy)
    return argv


def _validate_regular_file(raw_path: str, policy: WhitelistPolicy) -> Path:
    candidate = Path(raw_path)
    if not candidate.is_absolute() or ".." in candidate.parts:
        raise WhitelistError(f"ruta no permitida: {raw_path!r}")
    try:
        if candidate.is_symlink():
            raise WhitelistError(f"symlink no permitido: {raw_path}")
        resolved = candidate.resolve(strict=True)
    except OSError as error:
        raise WhitelistError(f"no se pudo resolver la ruta: {raw_path}") from error
    if not resolved.is_file():
        raise WhitelistError(f"la ruta no es un archivo regular: {raw_path}")
    roots = tuple(root.resolve(strict=False) for root in policy.approved_file_roots)
    if not any(resolved == root or resolved.is_relative_to(root) for root in roots):
        raise WhitelistError(f"archivo fuera de raíz aprobada: {raw_path}")
    return resolved


def _validate_df(argv: tuple[str, ...]) -> tuple[str, ...]:
    if len(argv) not in {1, 3}:
        raise WhitelistError("df solo permite df o df -P <ruta>")
    if len(argv) == 3 and argv[1] != "-P":
        raise WhitelistError("df solo permite la opción -P")
    if len(argv) == 3:
        path = Path(argv[2])
        if not path.is_absolute() or ".." in path.parts:
            raise WhitelistError(f"ruta df no permitida: {argv[2]!r}")
    return argv


def _validate_ss(argv: tuple[str, ...]) -> tuple[str, ...]:
    if argv not in {("ss", "-ltn"), ("ss", "-ltnp")}:
        raise WhitelistError("ss solo permite -ltn o -ltnp")
    return argv
