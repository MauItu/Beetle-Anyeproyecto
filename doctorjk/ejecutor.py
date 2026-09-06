"""Ejecutor de planes de corrección de Modo 3.

La secuencia es deliberadamente rígida: validar cada argv contra lista blanca,
ejecutar la acción, validar y ejecutar su verificación, comparar contra el
oráculo estructurado y abortar ante el primer desvío. No hay reintentos
automáticos porque repetir un comando de corrección puede amplificar el daño.
"""

from __future__ import annotations

import logging
import json
import subprocess
from datetime import datetime, timezone
from typing import Callable

from doctorjk.lista_blanca import WhitelistError, WhitelistPolicy, validate_command
from doctorjk.modelos import (
    AutomaticOutcome,
    CommandExecution,
    CorrectionPlan,
    CorrectionStep,
    EscalationState,
    ExecutionResult,
    StepExecution,
    VerificationMatch,
)
from doctorjk.sanitizador import sanitize

log = logging.getLogger("doctorjk.ejecutor")


def execute_plan(
    plan: CorrectionPlan,
    policy: WhitelistPolicy,
    *,
    dry_run: bool,
    auto_fix: bool,
    use_privileged_helper: bool = False,
    now_fn: Callable[[], datetime] = lambda: datetime.now(timezone.utc),
) -> ExecutionResult:
    """Ejecuta o simula un plan ya parseado.

    dry_run valida y audita sin mutar. Ejecución real exige auto_fix explícito;
    sin ese opt-in el plan queda como NOT_ENABLED aunque sea válido.
    """
    started_at = now_fn()
    if not dry_run and not auto_fix:
        result = ExecutionResult(
            incident_id=plan.incident_id,
            started_at=started_at,
            finished_at=now_fn(),
            outcome=AutomaticOutcome.NOT_ENABLED,
            dry_run=dry_run,
            steps=(),
            escalation=EscalationState(
                reason="auto_fix=false: Modo 3 no tiene opt-in de ejecución real",
                pending_steps=plan.steps,
            ),
        )
        _log_result(result)
        return result

    executed: list[StepExecution] = []
    for index, step in enumerate(plan.steps, start=1):
        try:
            validate_command(step.argv, policy)
            validate_command(step.verify_argv, policy)
        except WhitelistError as error:
            return _abort(plan, started_at, now_fn(), executed, index, step, str(error))

        if dry_run:
            executed.append(
                StepExecution(
                    index=index,
                    step=step,
                    action=None,
                    verification=None,
                    decision="[DRY-RUN] validado por lista blanca; no ejecutado",
                )
            )
            continue

        action = _run_command(
            step.argv,
            timeout_s=step.timeout_s,
            use_privileged_helper=use_privileged_helper and _is_mutating(step.argv),
        )
        if action.timed_out or action.exit_code != 0:
            executed.append(
                StepExecution(index, step, action, None, "acción falló; se aborta")
            )
            return _finish_aborted(plan, started_at, now_fn(), tuple(executed), index)

        verification = _run_command(step.verify_argv, timeout_s=step.timeout_s)
        if not _matches_expected(step, verification):
            executed.append(
                StepExecution(
                    index,
                    step,
                    action,
                    verification,
                    "verificación inesperada; se aborta",
                )
            )
            return _finish_aborted(plan, started_at, now_fn(), tuple(executed), index)

        executed.append(
            StepExecution(index, step, action, verification, step.continue_on)
        )

    outcome = AutomaticOutcome.DRY_RUN if dry_run else AutomaticOutcome.RESOLVED
    result = ExecutionResult(
        incident_id=plan.incident_id,
        started_at=started_at,
        finished_at=now_fn(),
        outcome=outcome,
        dry_run=dry_run,
        steps=tuple(executed),
        escalation=None,
    )
    _log_result(result)
    return result


def _run_command(
    argv: tuple[str, ...],
    timeout_s: float,
    *,
    use_privileged_helper: bool = False,
) -> CommandExecution:
    effective_argv = _helper_argv() if use_privileged_helper else argv
    stdin_payload = None
    if use_privileged_helper:
        stdin_payload = json.dumps({"argv": list(argv), "timeout_s": timeout_s})
    try:
        completed = subprocess.run(
            effective_argv,
            input=stdin_payload,
            capture_output=True,
            text=True,
            timeout=timeout_s,
            check=False,
        )
        return CommandExecution(
            argv=argv,
            exit_code=completed.returncode,
            stdout=sanitize(completed.stdout),
            stderr=sanitize(completed.stderr),
            timed_out=False,
        )
    except FileNotFoundError as error:
        return CommandExecution(argv, None, "", sanitize(str(error)), timed_out=False)
    except PermissionError as error:
        return CommandExecution(argv, None, "", sanitize(str(error)), timed_out=False)
    except subprocess.TimeoutExpired as error:
        stdout = error.stdout.decode() if isinstance(error.stdout, bytes) else (error.stdout or "")
        stderr = error.stderr.decode() if isinstance(error.stderr, bytes) else (error.stderr or "")
        return CommandExecution(
            argv=argv,
            exit_code=None,
            stdout=sanitize(stdout),
            stderr=sanitize(stderr or f"tiempo agotado tras {timeout_s}s"),
            timed_out=True,
        )


def _helper_argv() -> tuple[str, ...]:
    """Comando sudo exacto autorizado por install.sh para Modo 3."""
    return (
        "sudo",
        "-n",
        "/opt/doctorjk/venv/bin/python3",
        "-I",
        "-m",
        "doctorjk.ayudante_privilegiado",
    )


def _is_mutating(argv: tuple[str, ...]) -> bool:
    if not argv:
        return False
    if argv[0] in {"truncate", "rm"}:
        return True
    return argv[0] == "systemctl" and len(argv) > 1 and argv[1] in {"start", "restart"}


def _matches_expected(step: CorrectionStep, verification: CommandExecution) -> bool:
    expected = step.expected
    if expected.match is VerificationMatch.EXIT_CODE:
        return verification.exit_code == expected.value
    if expected.match is VerificationMatch.STDOUT_CONTAINS:
        return isinstance(expected.value, str) and expected.value in verification.stdout
    if expected.match is VerificationMatch.STDOUT_EQUALS:
        return isinstance(expected.value, str) and verification.stdout.strip() == expected.value
    return False


def _abort(
    plan: CorrectionPlan,
    started_at: datetime,
    finished_at: datetime,
    executed: list[StepExecution],
    index: int,
    step: CorrectionStep,
    reason: str,
) -> ExecutionResult:
    executed.append(StepExecution(index, step, None, None, f"rechazado: {reason}"))
    return _finish_aborted(plan, started_at, finished_at, tuple(executed), index)


def _finish_aborted(
    plan: CorrectionPlan,
    started_at: datetime,
    finished_at: datetime,
    executed: tuple[StepExecution, ...],
    failed_index: int,
) -> ExecutionResult:
    pending = plan.steps[failed_index:]
    reason = executed[-1].decision if executed else "aborto sin pasos ejecutados"
    result = ExecutionResult(
        incident_id=plan.incident_id,
        started_at=started_at,
        finished_at=finished_at,
        outcome=AutomaticOutcome.FAILED,
        dry_run=False,
        steps=executed,
        escalation=EscalationState(reason=reason, pending_steps=pending),
    )
    _log_result(result)
    return result


def _log_result(result: ExecutionResult) -> None:
    level = logging.ERROR if result.outcome in {
        AutomaticOutcome.FAILED,
        AutomaticOutcome.INVALID_PLAN,
    } else logging.INFO
    log.log(
        level,
        "Modo 3: incidente=%s resultado=%s dry_run=%s inicio=%s fin=%s pasos=%d escalamiento=%s",
        result.incident_id,
        result.outcome.value,
        result.dry_run,
        result.started_at.isoformat(),
        result.finished_at.isoformat(),
        len(result.steps),
        result.escalation.reason if result.escalation else "no",
    )
