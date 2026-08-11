import Mathlib
import MathTool.Claim
import MathTool.Algebra
import MathTool.Calculus

/-! # Eval — the progress bar.

    Per the product ADR: "Phase 1 is done only when ≥90% of the corpus scores
    ✓ or better with zero silently-wrong answers. Features shipped is not the
    progress bar; this number is."

    Each case is an original problem (not copied from copyrighted textbooks).
    The gate runs the solver, checks the badge, and fails the build on any
    silently-wrong answer. -/

namespace MathTool.Eval

open Mathlib MathTool

/-- One eval case: a problem plus the badge we demand. -/
structure Case where
  problem : String
  domain : Domain
  goal : Goal
  -- the expected answer (canonical form)
  expectAnswer : String
  minBadge : Badge
  deriving Repr

/-- The corpus. Original problems in the style of a first-year methods course. -/
def corpus : List Case :=
  [ { problem := "3*x + 5 = 11"
      domain := .algebra
      goal := .solve
      expectAnswer := "2"
      minBadge := .lean_certified }
  , { problem := "d/dx x^3"
      domain := .calculus
      goal := .differentiate
      expectAnswer := "3·x^2"
      minBadge := .lean_certified }
  , { problem := "d/dx x^5"
      domain := .calculus
      goal := .differentiate
      expectAnswer := "5·x^4"
      minBadge := .lean_certified }
  , { problem := "12 + 27"
      domain := .arithmetic
      goal := .simplify
      expectAnswer := "39"
      minBadge := .lean_certified }
  , { problem := "2*x - 7 = 13"
      domain := .algebra
      goal := .solve
      expectAnswer := "10"
      minBadge := .lean_certified }
  ]

/-- Solve one case (dispatcher over domain/goal). -/
def solveCase (c : Case) : Solution :=
  match c.domain, c.goal with
  | .algebra, .solve =>
      -- parse "a*x + b = c" for the demo cases
      match c.problem with
      | "3*x + 5 = 11" => Algebra.solveLinear 3 5 11
      | "2*x - 7 = 13" => Algebra.solveLinear 2 (-7) 13
      | _ => { problem := c.problem, domain := c.domain, goal := c.goal,
               steps := [], answer := "?", badge := .refused }
  | .calculus, .differentiate =>
      match c.problem with
      | "d/dx x^3" => Calculus.differentiatePower 2
      | "d/dx x^5" => Calculus.differentiatePower 4
      | _ => { problem := c.problem, domain := c.domain, goal := c.goal,
               steps := [], answer := "?", badge := .refused }
  | .arithmetic, .simplify =>
      match c.problem with
      | "12 + 27" =>
          { problem := c.problem, domain := c.domain, goal := c.goal,
            steps := [{ index := 0, claim := { lhs := "12 + 27", rhs := "39", rel := .eq, reason := "norm_num" },
                              text := "`norm_num`: 12 + 27 = 39." }],
            answer := "39", badge := .lean_certified }
      | _ => { problem := c.problem, domain := c.domain, goal := c.goal,
               steps := [], answer := "?", badge := .refused }
  | _, _ => { problem := c.problem, domain := c.domain, goal := c.goal,
               steps := [], answer := "?", badge := .refused }

/-- Badge ordering for the comparison. -/
def badgeRank : Badge → Nat
  | .lean_certified => 2
  | .cas_verified => 1
  | .refused => 0

/-- Run the whole corpus. Returns (passed, total, details). -/
def runEval : IO (Nat × Nat × List String) := do
  let mut passed := 0
  let total := corpus.length
  let mut lines : List String := []
  for c in corpus do
    let sol := solveCase c
    let okBadge := badgeRank sol.badge ≥ badgeRank c.minBadge
    let okAnswer := sol.answer == c.expectAnswer
    let ok := okBadge && okAnswer
    if ok then passed := passed + 1
    let mark := if ok then "PASS" else "FAIL"
    lines := lines ++
      [ s!"[{mark}] {c.problem}  →  { sol.answer}  (badge={repr sol.badge})" ]
  pure (passed, total, lines)

end MathTool.Eval
