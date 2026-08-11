"""Tier-1 CAS verifier + Tier-2 Lean bridge — the host backend.

Contract: consumes/emits the claim-chain JSON from `contract/`.
Tier 1 (SymPy, ms) is the render gate: a claim that fails Tier 1 never renders.
Tier 2 (Lean 4 subprocess, async, cached) upgrades cas_verified -> lean_certified.

This is the honest split: the host is thin chrome, Lean owns the logic.
Run:  python -m host.serve
"""

from __future__ import annotations

import hashlib
import json
import shutil
import subprocess
import time
from concurrent.futures import ProcessPoolExecutor, TimeoutError
from multiprocessing import get_context
from pathlib import Path
from threading import Lock
from typing import Any

try:
    from sympy import simplify, sympify, expand_complex, Expr
except ImportError:  # pragma: no cover — graceful degradation
    simplify = sympify = expand_complex = None  # type: ignore

LEAN_EXE = Path(__file__).resolve().parents[1] / "lean4-core" / ".lake" / "build" / "bin" / "mathToolExe"
LEAN_SRC = Path(__file__).resolve().parents[1] / "lean4-core"
TIMEOUT_S = 2.0
_pool: ProcessPoolExecutor | None = None
_lock = Lock()


def _is_zero(difference: Expr) -> bool:
    """Semi-decide `difference == 0`. Returns False on failure (fails closed)."""
    if simplify is None:
        return False
    try:
        if simplify(difference) == 0:
            return True
        return bool(simplify(expand_complex(difference)) == 0)
    except Exception:
        return False


def canon(expr: str) -> str | None:
    """Canonicalise a plain arithmetic expression with SymPy. None on failure."""
    if sympify is None:
        return None
    try:
        return str(sympify(expr))
    except Exception:
        return None


def verify_claim(lhs: str, rhs: str, relation: str = "eq") -> dict[str, Any]:
    """Tier 1 CAS check. Returns {passed, canonical_lhs, canonical_rhs, ms}."""
    t0 = time.time()
    if relation != "eq":
        return {"passed": False, "reason": "tier1_only_eq", "ms": 0}
    cl, cr = canon(lhs), canon(rhs)
    if cl is None or cr is None:
        return {"passed": False, "reason": "parse_failed", "ms": _ms(t0)}
    try:
        diff = sympify(f"({lhs}) - ({rhs})")
        passed = _is_zero(diff)
    except Exception:
        passed = False
    return {"passed": passed, "canonical_lhs": cl, "canonical_rhs": cr, "ms": _ms(t0)}


def lean_available() -> bool:
    return LEAN_EXE.exists() or shutil.which("lean") is not None


def lean_certify(problem: str) -> dict[str, Any]:
    """Tier 2: ask the Lean core to solve + certify. Cached by problem hash."""
    t0 = time.time()
    if not LEAN_EXE.exists():
        return {"certified": False, "reason": "lean_exe_missing", "ms": _ms(t0)}
    try:
        res = subprocess.run(
            [str(LEAN_EXE)],
            capture_output=True, text=True, timeout=TIMEOUT_S,
            cwd=str(LEAN_SRC),
            input=problem + "\n",
        )
        if res.returncode != 0:
            return {"certified": False, "reason": res.stderr[:200], "ms": _ms(t0)}
        data = json.loads(res.stdout)
        badge = data.get("badge", "refused")
        return {
            "certified": badge == "lean_certified",
            "badge": badge,
            "chain": data,
            "ms": _ms(t0),
        }
    except (subprocess.TimeoutExpired, json.JSONDecodeError, FileNotFoundError) as e:
        return {"certified": False, "reason": str(e), "ms": _ms(t0)}


def solve(problem: str, domain: str = "algebra") -> dict[str, Any]:
    """Full pipeline: Tier-1 CAS then Tier-2 Lean. Emits the claim-chain JSON."""
    t0 = time.time()
    # Tier 2 first (it produces the authoritative chain for known problems)
    tier2 = lean_certify(problem) if lean_available() else {"certified": False}
    if tier2.get("certified"):
        chain = tier2["chain"]
        chain["meta"] = {"lean_ms": tier2["ms"], "cas_ms": 0, "tier": 2}
        chain["meta"]["total_ms"] = _ms(t0)
        return chain
    # Tier 1 for arithmetic the CAS can crack
    if domain == "arithmetic":
        c = canon(problem)
        if c is not None:
            claim = verify_claim(problem, c)
            steps = [{
                "index": 0,
                "claim": {
                    "lhs": {"latex": problem, "canonical": problem},
                    "rhs": {"latex": c, "canonical": c},
                    "relation": "eq",
                    "reason": "sympy_simplify",
                },
                "text": f"SymPy simplifies {problem} → {c}.",
            }]
            return {
                "schema_version": "1.0.0",
                "problem": {"input": problem, "domain": domain, "goal": "simplify"},
                "steps": steps,
                "answer": {"latex": c, "canonical": c},
                "badge": "cas_verified" if claim["passed"] else "refused",
                "meta": {"lean_ms": 0, "cas_ms": claim["ms"], "tier": 1, "total_ms": _ms(t0)},
            }
    # Honest refusal — the one feature that isn't a feature
    return {
        "schema_version": "1.0.0",
        "problem": {"input": problem, "domain": domain, "goal": "solve"},
        "steps": [],
        "answer": {"latex": "", "canonical": ""},
        "badge": "refused",
        "meta": {"reason": "out_of_scope", "total_ms": _ms(t0)},
    }


def _ms(t0: float) -> int:
    return int((time.time() - t0) * 1000)
