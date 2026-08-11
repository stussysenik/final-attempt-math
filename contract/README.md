# Contract — the claim-chain seam

The one document both sides agree on. The Lean4 core emits it; the host
verifies it; the frontend renders it. Prose is annotation — claims are evidence.

**Render gate (the one unforgivable bug: wrong-with-a-badge):** a step may only
render if `cas_passed` or `lean_passed` is true. A claim that failed Tier-1 never
reaches the screen; the factory resamples that edge.

Mirror map:

| JSON field | Lean4 (`MathTool/Claim.lean`) | Host (`host/verifier.py`) | Frontend (Haxe) |
|---|---|---|---|
| `claim.lhs.canonical` | `Claim.lhs : CanonicalExpr` | `verify_claim()` operates on canonical only | renders `lhs.latex` |
| `badge` | emits `lean_certified` | upgrades `cas_verified` → `lean_certified` | badge component |
| `step.claim.reason` | tactic name | logged | shown on hover |

This file is the spec. Code that drifts from it is the bug.
