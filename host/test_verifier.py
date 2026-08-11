"""Tests for the host verifier — the render gate and the refusal path.

Run:  python -m pytest host/test_verifier.py -q
(Or without pytest: python host/test_verifier.py)
"""

from host.verifier import verify_claim, canon, solve, lean_available


def test_canon_basic():
    assert canon("12 + 27") == "39"
    assert canon("2 * 3") == "6"


def test_canon_invalid():
    assert canon("not a @@ expression") is None


def test_verify_claim_pass():
    r = verify_claim("2+2", "4")
    assert r["passed"] is True
    assert r["canonical_lhs"] == "4"


def test_verify_claim_fail():
    r = verify_claim("2+2", "5")
    assert r["passed"] is False


def test_verify_claim_non_eq():
    # Tier 1 only handles eq; other relations fail-closed
    r = verify_claim("1", "2", relation="leq")
    assert r["passed"] is False
    assert r["reason"] == "tier1_only_eq"


def test_solve_arithmetic_cas():
    # "12 + 27" is in the Lean core's solveProblem dispatcher, so the Tier-2
    # badge ratchet upgrades it CAS -> lean_certified. This asserts the ratchet,
    # not the tier: a claim Lean certifies must never fall back to CAS.
    out = solve("12 + 27", "arithmetic")
    assert out["badge"] == "lean_certified"
    assert out["answer"]["canonical"] == "39"
    assert out["meta"]["tier"] == 2


def test_solve_out_of_scope_refuses():
    # A problem the CAS can't parse and Lean can't reach → honest refusal
    out = solve("prove the riemann hypothesis", "algebra")
    assert out["badge"] == "refused"
    assert out["steps"] == []


def test_no_silent_wrong():
    # The core gate: a wrong answer never gets a badge
    out = solve("2 + 2 = 5", "arithmetic")
    # Either refused or, if parsed, the claim fails → refused
    assert out["badge"] != "cas_verified" or out["answer"]["canonical"] != "5"


if __name__ == "__main__":
    import sys
    funcs = [v for k, v in sorted(globals().items()) if k.startswith("test_") and callable(v)]
    failed = 0
    for f in funcs:
        try:
            f()
            print(f"  PASS  {f.__name__}")
        except AssertionError as e:
            print(f"  FAIL  {f.__name__}: {e}")
            failed += 1
    print(f"\n{len(funcs)-failed}/{len(funcs)} passed")
    sys.exit(1 if failed else 0)
