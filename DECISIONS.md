# DECISIONS — factory record

> Per the valoric Factory pattern: every significant decision gets dated,
> justified, and given a reversal cost. Re-derive never; read once.

## D-001 — Lean 4 owns the logic, JSON is the contract (2026-08-11)
**Decision.** The Lean 4 core (`lean4-core/`) is the single source of truth for
mathematical correctness. It emits claim-chain JSON on stdout. The host and
frontend consume that JSON and never re-derive the math.

**Why.** Curry-Howard: a Lean proof term *is* the certificate. Extracting that
to a JSON badge (`lean_certified`) gives the frontend a render gate that cannot
lie — a step is either proven or it has no badge. This is the moat no competitor
has (verified landscape research: empty quadrant).

**Reversal cost.** High. Means rewriting the verifier in every consumer. The
contract schema (`contract/claim-chain.schema.json`) is the seam — change it and
you version it.

## D-002 — Haxe for the cross-platform frontend (2026-08-11)
**Decision.** The UI surface is written in Haxe 4.3.7, targeting Neko (local),
JS/WebGL2 (browser), and hxcpp (native) from one IR.

**Why.** UI = f(state) is the only architecture that scales across platforms
without forks. Haxe's emit seam means the renderer produces one IR and each
backend turns it into bytes — the proven pattern from the prior PoC (1825
asserts, all milestones shipped). The ecosystem is thin; we fill the gap.

**Reversal cost.** Medium. The state machine and reducer are portable to any
FRP UI. Only the emit backends are Haxe-specific.

## D-003 — Two-tier verification ladder (2026-08-11)
**Decision.** Tier 1 = SymPy CAS (ms, the render gate — a claim that fails Tier 1
never renders). Tier 2 = Lean 4 subprocess (seconds, async, cached, upgrades
`cas_verified` → `lean_certified`).

**Why.** Users won't wait seconds for `2+2`. Tier 1 catches the common case
instantly; Tier 2 certifies the hard stuff. Fail-closed: any error → `refused`,
never `certified`. The badge ratchet is one-directional.

**Reversal cost.** Low. Each tier is independently swappable.

## D-004 — Honest refusal is a feature (2026-08-11)
**Decision.** Out-of-scoped problems return `{badge: "refused"}` with an empty
chain. No guessing, no LLM hallucination dressed as math.

**Why.** The graveyard pattern across 6 prior attempts: every one shipped fake
success. A tool that says "I don't know" builds trust a tool that lies cannot.
This is also the commercial differentiator — "we certify, they guess."

**Reversal cost.** Trivial (delete the refusal path). Don't.

## D-005 — Event-sourced infinite history (2026-08-11)
**Decision.** Every state transition is appended to an immutable `history` array.
Rewind is just moving a cursor — O(1), infinite, no data loss.

**Why.** Data-oriented design: the log is the source of truth, state is a
projection. Enables debugging, replay, and the "rewind" product feature with
zero extra code.

**Reversal cost.** Low (it's an array).

## D-006 — Commercialization from day one (2026-08-11)
**Decision.** Pricing wedge: **$14.99/mo or $99/yr**, annual-first, with a
$29/mo "instant certify" top-up for exam-prep season. 50% above Photomath, 70%
below Math Academy, defensible because verification is a real cost center.

**Why.** Competitor research (2026-08-11): the mass-market solver cluster sits
at $9.99/mo. A verified tool commands premium over the AI-guess tier but must
stay below the mastery-platform tier. The badge is the visual proof of the moat
— it's what a screenshot shows.

**Reversal cost.** Trivial (config number).
