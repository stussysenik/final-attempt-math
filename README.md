# math — verified, not guessed

> The 10-billion-dollar math tool. Every step carries a proof term. If it's
> not certified, it doesn't render.

**math** is a cross-platform verified-math engine. You give it a problem; it
returns a *claim-chain* — a sequence of steps, each backed by a real proof
discharged in **Lean 4 / Mathlib** and cross-checked by a **SymPy CAS** pass.
The UI renders a badge per answer. Wrong-with-a-badge is the one unforgivable
bug, so the render gate is the whole product.

This is the differentiator no competitor has: every other solver *generates*
answers and hopes they're right. **math** *proves* them.

## The moat

| Tool | Verifies? |
|------|-----------|
| Photomath, Symbolab, Thetawise, Khanmigo, IXL, Brilliant | No (ML/CAS inference) |
| Wolfram Alpha | Partial (CAS `VerifySolutions`, not proof) |
| **math** | **Yes — Lean 4 proof term + CAS cross-check** |

Empty quadrant. We own it.

## Stack

| Layer | Tech | Why |
|-------|------|-----|
| **Proof engine** | Lean 4.33 + Mathlib | Curry-Howard: the proof *is* the certificate |
| **Code extraction** | `@[export]` | The Lean4 way — proofs erased, verified code extracted |
| **Contract** | `contract/claim-chain.schema.json` | The seam — Lean emits JSON, everyone consumes it |
| **Host / CLI** | Python 3 + SymPy | Tier-1 CAS render gate, Tier-2 Lean bridge, gh-style CLI |
| **Frontend** | Haxe 4.3.7 | UI = f(state); one IR → Neko / JS / hxcpp from one source |
| **State** | Event-sourced, immutable | Infinite rewind, zero data loss |

## Verification ladder

- **Tier 1 — CAS** (SymPy, milliseconds): the *render gate*. A claim that fails
  Tier 1 never renders a badge. Catches `2+2` instantly.
- **Tier 2 — Lean 4** (seconds, async, cached): upgrades `cas_verified` →
  `lean_certified`. The real moat.
- **Fail-closed**: any error → `refused`, never `certified`. Honest refusal is a
  feature.

## Commands

```bash
# Build the proof engine
cd lean4-core && lake build

# Solve a problem → claim-chain JSON
python -m host solve "3*x + 5 = 11" --domain algebra

# Run the eval corpus gate (≥90% pass, zero silently-wrong)
python -m host eval

# Start the local server (the seam the frontend consumes)
python -m host serve --port 8100
#   GET  /health
#   GET  /solve?p=3*x+%2B+5+%3D+11&domain=algebra
#   POST /solve  {"problem":..., "domain":...}

# Run the Haxe frontend (Neko target)
cd frontend && haxe build.hxml && neko build/MathTool.n
```

## Layout

```
contract/                 the integration seam (claim-chain JSON schema)
lean4-core/               Lean 4 proof engine — owns the logic
  MathTool/Claim.lean     the verified step type (mirrors schema 1:1)
  MathTool/Algebra.lean   ring / linarith / norm_num solvers
  MathTool/Calculus.lean  verified differentiation
  MathTool/Codegen.lean   @[export] code extraction (Curry-Howard)
  MathTool/Eval.lean      the progress bar (corpus gate)
  MathTool/Cli.lean       emits claim-chain JSON on stdout
host/                     thin chrome — CAS gate + Lean bridge + CLI
  verifier.py             Tier-1 SymPy + Tier-2 Lean subprocess
  serve.py                gh-style CLI + stdlib HTTP server
frontend/                 Haxe cross-platform surface
  src/MathTool.hx         UI = f(state); FSM; event-sourced history; badge gate
DECISIONS.md              factory record (dated, justified, reversal-costed)
```

## Commercialization

Pricing wedge: **$14.99/mo or $99/yr**, annual-first, with a **$29/mo "instant
certify"** top-up for exam-prep season. 50% above Photomath, 70% below Math
Academy, defensible because verification is a real cost center competitors
can't replicate without re-architecting.

The badge is the visual proof of the moat — it's what a screenshot shows.

## Design principles

- **Code is proof** (Curry-Howard). A badge without a proof term is a bug.
- **Data-oriented, immutable state.** UI = f(state). The log is the source of
  truth; state is a projection.
- **SRP.** Each module is useful standalone — the contract schema, the CAS
  gate, the Lean core, the Haxe renderer. Rip one out, the rest still run.
- **Binary truth.** No success claim without terminal-verified proof. The eval
  gate is the progress bar; "features shipped" is not.
