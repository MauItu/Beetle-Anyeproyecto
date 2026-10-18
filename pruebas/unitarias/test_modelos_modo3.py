"""Pruebas de contratos de datos de Modo 3."""

from __future__ import annotations

from dataclasses import FrozenInstanceError

import pytest

from doctorjk.modelos import CorrectionPlan, CorrectionStep, ExpectedResult, VerificationMatch


def test_correction_plan_es_inmutable_y_usa_argv_estructurado():
    step = CorrectionStep(
        argv=("systemctl", "restart", "app.service"),
        verify_argv=("systemctl", "is-active", "app.service"),
        expected=ExpectedResult(VerificationMatch.STDOUT_CONTAINS, "active"),
        continue_on="seguir",
        abort_on="abortar",
        justification="reinicio acotado a una unidad aprobada",
        timeout_s=30.0,
    )
    plan = CorrectionPlan("inc-1", "resumen", (step,))

    with pytest.raises(FrozenInstanceError):
        plan.summary = "otro"  # type: ignore[misc]
    assert isinstance(plan.steps[0].argv, tuple)
