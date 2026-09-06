"""Pruebas del parser estricto de planes de Modo 3."""

from __future__ import annotations

import json
from datetime import datetime, timezone

import pytest

from doctorjk.modelos import SanitizedEvidence, VerificationMatch
from doctorjk.planificador import MAX_STEPS, PlanError, _render_planner_input, parse_plan


def _plan(**overrides) -> str:
    base = {
        "incident_id": "inc-1",
        "summary": "reiniciar servicio caído",
        "steps": [
            {
                "argv": ["systemctl", "restart", "app.service"],
                "verify_argv": ["systemctl", "is-active", "app.service"],
                "expected": {"match": "stdout_contains", "value": "active"},
                "continue_on": "servicio activo",
                "abort_on": "servicio sigue caído",
                "justification": "reiniciar la unidad corrige una caída local",
                "timeout_s": 30,
            }
        ],
    }
    base.update(overrides)
    return json.dumps(base)


def test_parsea_plan_valido():
    plan = parse_plan(_plan(), expected_incident_id="inc-1")

    assert plan.incident_id == "inc-1"
    assert plan.steps[0].argv == ("systemctl", "restart", "app.service")
    assert plan.steps[0].expected.match is VerificationMatch.STDOUT_CONTAINS


def test_json_malformado_invalida_todo():
    with pytest.raises(PlanError):
        parse_plan("{no", expected_incident_id="inc-1")


def test_campo_desconocido_invalida_todo():
    with pytest.raises(PlanError):
        parse_plan(_plan(extra="no permitido"), expected_incident_id="inc-1")


def test_campo_faltante_invalida_todo():
    raw = json.loads(_plan())
    del raw["steps"][0]["abort_on"]

    with pytest.raises(PlanError):
        parse_plan(json.dumps(raw), expected_incident_id="inc-1")


def test_tipo_incorrecto_invalida_todo():
    raw = json.loads(_plan())
    raw["steps"][0]["timeout_s"] = "30"

    with pytest.raises(PlanError):
        parse_plan(json.dumps(raw), expected_incident_id="inc-1")


def test_incident_id_distinto_invalida_todo():
    with pytest.raises(PlanError):
        parse_plan(_plan(incident_id="otro"), expected_incident_id="inc-1")


def test_demasiados_pasos_invalida_todo():
    raw = json.loads(_plan())
    raw["steps"] = raw["steps"] * (MAX_STEPS + 1)

    with pytest.raises(PlanError):
        parse_plan(json.dumps(raw), expected_incident_id="inc-1")


def test_input_del_planificador_incluye_incident_id():
    evidence = SanitizedEvidence(
        incident_id="inc-1",
        generated_at=datetime(2026, 9, 1, tzinfo=timezone.utc),
        text="texto sanitizado",
        partial_errors=(),
    )

    rendered = _render_planner_input(evidence)

    assert "incident_id: inc-1" in rendered
    assert "texto sanitizado" in rendered
