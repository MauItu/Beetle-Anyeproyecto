"""Pruebas de la lista blanca de Modo 3.

La lista blanca es una salvaguarda, no una comodidad: estos tests cubren los
rechazos que impiden que un plan del modelo se convierta en comandos libres.
"""

from __future__ import annotations

from pathlib import Path

import pytest

from doctorjk.lista_blanca import WhitelistError, WhitelistPolicy, validate_command


def _policy(root: Path, services: tuple[str, ...] = ("app.service",)) -> WhitelistPolicy:
    return WhitelistPolicy(
        allowed_services=frozenset(services),
        approved_file_roots=(root,),
    )


def test_permite_systemctl_solo_sobre_servicio_aprobado(tmp_path: Path):
    assert validate_command(
        ("systemctl", "restart", "app.service"), _policy(tmp_path)
    ) == ("systemctl", "restart", "app.service")


def test_rechaza_servicio_no_permitido(tmp_path: Path):
    with pytest.raises(WhitelistError):
        validate_command(("systemctl", "restart", "postgresql.service"), _policy(tmp_path))


def test_rechaza_rm_rf(tmp_path: Path):
    with pytest.raises(WhitelistError):
        validate_command(("rm", "-rf", "/"), _policy(tmp_path))


def test_rechaza_pipes_y_redirecciones(tmp_path: Path):
    with pytest.raises(WhitelistError):
        validate_command(("systemctl", "restart", "app.service;rm"), _policy(tmp_path))
    with pytest.raises(WhitelistError):
        validate_command(("truncate", "-s", "0", str(tmp_path / "x>y")), _policy(tmp_path))


def test_rechaza_traversal(tmp_path: Path):
    with pytest.raises(WhitelistError):
        validate_command(("rm", str(tmp_path / ".." / "otro.log")), _policy(tmp_path))


def test_rechaza_symlink_que_escapa_de_la_raiz(tmp_path: Path):
    outside = tmp_path / "fuera.log"
    outside.write_text("no tocar", encoding="utf-8")
    root = tmp_path / "raiz"
    root.mkdir()
    link = root / "link.log"
    link.symlink_to(outside)

    with pytest.raises(WhitelistError):
        validate_command(("rm", str(link)), _policy(root))


def test_permite_truncate_solo_en_archivo_regular_bajo_raiz_aprobada(tmp_path: Path):
    target = tmp_path / "doctorjk.log"
    target.write_text("x", encoding="utf-8")

    assert validate_command(("truncate", "-s", "0", str(target)), _policy(tmp_path))


def test_rechaza_comando_destructivo_no_listado(tmp_path: Path):
    with pytest.raises(WhitelistError):
        validate_command(("mkfs.ext4", "/dev/sda"), _policy(tmp_path))
