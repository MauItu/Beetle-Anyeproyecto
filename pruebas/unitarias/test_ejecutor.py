"""Pruebas del ejecutor de Modo 3 y sus salvaguardas."""

from __future__ import annotations

import subprocess
from datetime import datetime, timezone
from pathlib import Path

from doctorjk.ejecutor import execute_plan
from doctorjk.lista_blanca import WhitelistPolicy
from doctorjk.modelos import (
    AutomaticOutcome,
    CorrectionPlan,
    CorrectionStep,
    ExpectedResult,
    VerificationMatch,
)

AHORA = datetime(2026, 9, 1, 12, 0, tzinfo=timezone.utc)


def _policy(root: Path) -> WhitelistPolicy:
    return WhitelistPolicy(allowed_services=frozenset(), approved_file_roots=(root,))


def _step(action: tuple[str, ...], expected_value: str = "") -> CorrectionStep:
    return CorrectionStep(
        argv=action,
        verify_argv=("df",),
        expected=ExpectedResult(
            match=VerificationMatch.STDOUT_CONTAINS,
            value=expected_value,
        ),
        continue_on="verificación esperada",
        abort_on="verificación inesperada",
        justification="paso de prueba sobre archivo temporal aprobado",
        timeout_s=2.0,
    )


def _plan(*steps: CorrectionStep) -> CorrectionPlan:
    return CorrectionPlan("inc-1", "plan de prueba", steps)


def test_dry_run_no_muta_estado(tmp_path: Path):
    target = tmp_path / "archivo.log"
    target.write_text("contenido", encoding="utf-8")

    result = execute_plan(
        _plan(_step(("truncate", "-s", "0", str(target)))),
        _policy(tmp_path),
        dry_run=True,
        auto_fix=False,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.DRY_RUN
    assert target.read_text(encoding="utf-8") == "contenido"
    assert result.steps[0].action is None


def test_sin_auto_fix_no_ejecuta_en_modo_real(tmp_path: Path):
    target = tmp_path / "archivo.log"
    target.write_text("contenido", encoding="utf-8")

    result = execute_plan(
        _plan(_step(("truncate", "-s", "0", str(target)))),
        _policy(tmp_path),
        dry_run=False,
        auto_fix=False,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.NOT_ENABLED
    assert target.read_text(encoding="utf-8") == "contenido"


def test_aborta_si_paso_dos_no_verifica_y_no_corre_el_tres(tmp_path: Path):
    first = tmp_path / "uno.log"
    second = tmp_path / "dos.log"
    third = tmp_path / "tres.log"
    for file in (first, second, third):
        file.write_text("contenido", encoding="utf-8")

    result = execute_plan(
        _plan(
            _step(("rm", str(first)), expected_value="Filesystem"),
            _step(("rm", str(second)), expected_value="texto imposible"),
            _step(("rm", str(third)), expected_value="Filesystem"),
        ),
        _policy(tmp_path),
        dry_run=False,
        auto_fix=True,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.FAILED
    assert not first.exists()
    assert not second.exists()
    assert third.exists()
    assert result.escalation is not None
    assert len(result.escalation.pending_steps) == 1


def test_rechazo_de_lista_blanca_aborta_sin_ejecutar(tmp_path: Path):
    result = execute_plan(
        _plan(_step(("rm", "-rf", "/"))),
        _policy(tmp_path),
        dry_run=False,
        auto_fix=True,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.FAILED
    assert "rechazado" in result.steps[0].decision


def test_timeout_se_audita_y_aborta(monkeypatch, tmp_path: Path):
    target = tmp_path / "archivo.log"
    target.write_text("contenido", encoding="utf-8")

    def timeout(*args, **kwargs):
        raise subprocess.TimeoutExpired(cmd=args[0], timeout=kwargs["timeout"], output="x")

    monkeypatch.setattr(subprocess, "run", timeout)

    result = execute_plan(
        _plan(_step(("truncate", "-s", "0", str(target)))),
        _policy(tmp_path),
        dry_run=False,
        auto_fix=True,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.FAILED
    assert result.steps[0].action is not None
    assert result.steps[0].action.timed_out is True


def test_stdout_y_stderr_se_sanitizan(monkeypatch, tmp_path: Path):
    target = tmp_path / "archivo.log"
    target.write_text("contenido", encoding="utf-8")

    def completed(*args, **kwargs):
        return subprocess.CompletedProcess(
            args=args[0],
            returncode=0,
            stdout="ok desde 10.0.0.5",
            stderr="PASSWORD=secreto",
        )

    monkeypatch.setattr(subprocess, "run", completed)

    result = execute_plan(
        _plan(_step(("truncate", "-s", "0", str(target)), expected_value="[IP_1]")),
        _policy(tmp_path),
        dry_run=False,
        auto_fix=True,
        now_fn=lambda: AHORA,
    )

    assert result.outcome is AutomaticOutcome.RESOLVED
    assert result.steps[0].action is not None
    assert "10.0.0.5" not in result.steps[0].action.stdout
    assert "secreto" not in result.steps[0].action.stderr
