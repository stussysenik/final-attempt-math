/-! # Claim — the verified step type.

    Mirrors `contract/claim-chain.schema.json` 1:1. A `Solution` is a chain of
    `Step`s; each step carries a `Claim` that was discharged by a named tactic.
    Prose (`text`) is annotation — the claim is evidence. -/

namespace MathTool

/-- The relation asserted between lhs and rhs of a claim. -/
inductive Rel
  | eq | leq | lt | equiv | approx | implies
  deriving Repr, DecidableEq

/-- A claim: `lhs` relates to `rhs` by `rel`, discharged by `reason`. -/
structure Claim where
  lhs  : String
  rhs  : String
  rel  : Rel
  reason : String
  deriving Repr

/-- One verified step in a solution walkthrough. -/
structure Step where
  index : Nat
  claim : Claim
  text : String
  deriving Repr

/-- Badge — the brand. A step may only render at the `cas` level or higher. -/
inductive Badge
  | lean_certified   -- discharged by Lean 4 / Mathlib
  | cas_verified     -- confirmed by CAS (SymPy); Lean pending
  | refused          -- honestly declined (out of scope)
  deriving Repr, DecidableEq

/-- Domain of the problem. -/
inductive Domain
  | algebra | calculus | linearAlgebra | realAnalysis | arithmetic
  deriving Repr, DecidableEq

inductive Goal
  | solve | simplify | differentiate | integrate | prove
  deriving Repr, DecidableEq

/-- The full verified solution — the artifact the frontend renders. -/
structure Solution where
  problem : String
  domain : Domain
  goal : Goal
  steps : List Step
  answer : String
  badge : Badge
  deriving Repr

end MathTool
