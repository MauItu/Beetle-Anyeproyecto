"""Planificador de Modo 3.

Pide al backend OpenAI-compatible un plan JSON y lo convierte a contratos
inmutables. Si falta un campo, sobra otro, el tipo no coincide o el plan supera
los límites, se invalida completo: ejecutor.py nunca recibe planes parciales.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from typing import Any, Protocol

import requests

from doctorjk.llm import MAX_COMPLETION_TOKENS
from doctorjk.modelos import (
    CorrectionPlan,
    CorrectionStep,
    ExpectedResult,
    SanitizedEvidence,
    VerificationMatch,
)

MAX_PLAN_BYTES = 16_384
MAX_STEPS = 6


class PlanError(ValueError):
    """Plan inválido o no obtenible; no debe ejecutarse nada."""


class _Response(Protocol):
    status_code: int

    def json(self) -> Any: ...


class _Session(Protocol):
    def post(self, url: str, *, json: Any, headers: dict[str, str], timeout: float) -> _Response: ...


@dataclass(frozen=True)
class PlannerConfig:
    """Configuración del proveedor para generar planes de corrección."""

    base_url: str
    model: str
    api_key: str
    timeout_s: float


def plan_correction(
    evidence: SanitizedEvidence,
    prompt: str,
    config: PlannerConfig,
    session: _Session,
) -> CorrectionPlan:
    """Genera y parsea un plan estricto desde evidencia sanitizada."""
    content = _request_plan(evidence, prompt, config, session)
    return parse_plan(content, expected_incident_id=evidence.incident_id)


def parse_plan(content: str, expected_incident_id: str) -> CorrectionPlan:
    """Convierte JSON estricto en CorrectionPlan o rechaza el plan completo."""
    encoded_size = len(content.encode("utf-8"))
    if encoded_size > MAX_PLAN_BYTES:
        raise PlanError(f"plan demasiado grande: {encoded_size} bytes")
    try:
        raw = json.loads(content)
    except json.JSONDecodeError as error:
        raise PlanError(f"plan no es JSON válido: {error}") from error
    if not isinstance(raw, dict):
        raise PlanError("plan debe ser un objeto JSON")
    _require_keys(raw, {"incident_id", "summary", "steps"}, "plan")
    incident_id = _read_text(raw, "incident_id", "plan")
    if incident_id != expected_incident_id:
        raise PlanError("incident_id del plan no coincide con la evidencia")
    summary = _read_text(raw, "summary", "plan")
    steps_raw = raw["steps"]
    if not isinstance(steps_raw, list) or not steps_raw:
        raise PlanError("steps debe ser una lista no vacía")
    if len(steps_raw) > MAX_STEPS:
        raise PlanError(f"steps supera el máximo permitido: {MAX_STEPS}")
    steps = tuple(_parse_step(item, index) for index, item in enumerate(steps_raw, start=1))
    return CorrectionPlan(incident_id=incident_id, summary=summary, steps=steps)


def _request_plan(
    evidence: SanitizedEvidence,
    prompt: str,
    config: PlannerConfig,
    session: _Session,
) -> str:
    payload = {
        "model": config.model,
        "messages": [
            {"role": "system", "content": prompt},
            {"role": "user", "content": _render_planner_input(evidence)},
        ],
        "max_tokens": MAX_COMPLETION_TOKENS,
        "response_format": {"type": "json_object"},
    }
    headers = {
        "Authorization": f"Bearer {config.api_key}",
        "Content-Type": "application/json",
    }
    try:
        response = session.post(
            config.base_url, json=payload, headers=headers, timeout=config.timeout_s
        )
    except requests.exceptions.RequestException as error:
        raise PlanError(f"no se pudo pedir plan al proveedor: {type(error).__name__}") from error
    if response.status_code != 200:
        raise PlanError(f"proveedor rechazó el plan: HTTP {response.status_code}")
    try:
        body = response.json()
    except (ValueError, json.JSONDecodeError) as error:
        raise PlanError(f"respuesta del proveedor no es JSON válido: {error}") from error
    if not isinstance(body, dict):
        raise PlanError("respuesta del proveedor no es un objeto")
    choices = body.get("choices")
    if not isinstance(choices, list) or not choices:
        raise PlanError("respuesta sin choices")
    message = choices[0].get("message") if isinstance(choices[0], dict) else None
    content = message.get("content") if isinstance(message, dict) else None
    if not isinstance(content, str) or not content.strip():
        raise PlanError("respuesta sin contenido de plan")
    return content.strip()


def _render_planner_input(evidence: SanitizedEvidence) -> str:
    """Incluye metadatos no sensibles que el modelo necesita para el contrato.

    El ID no forma parte obligatoria del texto crudo del recolector. Si no se
    envía acá, el modelo tendría que inventarlo y el parser lo rechazaría.
    """
    partial = ", ".join(evidence.partial_errors) if evidence.partial_errors else "ninguno"
    return "\n".join(
        [
            f"incident_id: {evidence.incident_id}",
            f"evidencia_generada: {evidence.generated_at.isoformat()}",
            f"errores_parciales: {partial}",
            "",
            evidence.text,
        ]
    )


def _parse_step(raw: object, index: int) -> CorrectionStep:
    if not isinstance(raw, dict):
        raise PlanError(f"paso {index} debe ser un objeto")
    _require_keys(
        raw,
        {
            "argv",
            "verify_argv",
            "expected",
            "continue_on",
            "abort_on",
            "justification",
            "timeout_s",
        },
        f"paso {index}",
    )
    expected_raw = raw["expected"]
    if not isinstance(expected_raw, dict):
        raise PlanError(f"expected del paso {index} debe ser objeto")
    _require_keys(expected_raw, {"match", "value"}, f"expected paso {index}")
    try:
        match = VerificationMatch(_read_text(expected_raw, "match", f"expected paso {index}"))
    except ValueError as error:
        raise PlanError(f"match inválido en paso {index}") from error
    value = expected_raw["value"]
    if match is VerificationMatch.EXIT_CODE and not isinstance(value, int):
        raise PlanError(f"value de exit_code en paso {index} debe ser entero")
    if match is not VerificationMatch.EXIT_CODE and not isinstance(value, str):
        raise PlanError(f"value textual en paso {index} debe ser texto")
    timeout_s = raw["timeout_s"]
    if isinstance(timeout_s, bool) or not isinstance(timeout_s, (int, float)) or timeout_s <= 0:
        raise PlanError(f"timeout_s inválido en paso {index}")
    return CorrectionStep(
        argv=_read_argv(raw, "argv", index),
        verify_argv=_read_argv(raw, "verify_argv", index),
        expected=ExpectedResult(match=match, value=value),
        continue_on=_read_text(raw, "continue_on", f"paso {index}"),
        abort_on=_read_text(raw, "abort_on", f"paso {index}"),
        justification=_read_text(raw, "justification", f"paso {index}"),
        timeout_s=float(timeout_s),
    )


def _require_keys(raw: dict[str, object], expected: set[str], where: str) -> None:
    keys = set(raw)
    if keys != expected:
        missing = ", ".join(sorted(expected - keys)) or "ninguna"
        extra = ", ".join(sorted(keys - expected)) or "ninguna"
        raise PlanError(f"{where}: claves faltantes={missing}; extra={extra}")


def _read_text(raw: dict[str, object], key: str, where: str) -> str:
    value = raw[key]
    if not isinstance(value, str) or not value.strip():
        raise PlanError(f"{where}.{key} debe ser texto no vacío")
    return value.strip()


def _read_argv(raw: dict[str, object], key: str, index: int) -> tuple[str, ...]:
    value = raw[key]
    if not isinstance(value, list) or not value:
        raise PlanError(f"{key} del paso {index} debe ser lista no vacía")
    if not all(isinstance(part, str) and part for part in value):
        raise PlanError(f"{key} del paso {index} contiene argumentos inválidos")
    return tuple(value)
