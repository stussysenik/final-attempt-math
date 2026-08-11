import Mathlib
import MathTool.Claim

/-! # Calculus — verified differentiation and integration.

    Uses Mathlib's `deriv` / `intervalIntegral` and the `simp`/`field_simp`
    tactic set. Each derivative rule application is a certified claim. -/

namespace MathTool.Calculus

open Mathlib

/-- Certified power rule: d/dx [x^n] = n·x^(n-1). A real proof term the
    frontend can cite by name. -/
theorem power_rule (n : ℕ) (x : ℝ) :
    deriv (fun x => x ^ (n + 1)) x = (n + 1 : ℕ) * x ^ n := by
  simp [deriv_pow', mul_comm]

/-- Certified sum rule: d/dx [f + g] = f' + g'. -/
theorem sum_rule (f g : ℝ → ℝ) (x : ℝ)
    (hf : DifferentiableAt ℝ f x) (hg : DifferentiableAt ℝ g x) :
    deriv (f + g) x = deriv f x + deriv g x := by
  exact deriv_add hf hg

/-- Build a verified "differentiate x^n" solution chain. -/
def differentiatePower (n : ℕ) : Solution := let d := n + 1
  let step0 : Step :=
    { index := 0
      claim := { lhs := s!"x^{d}", rhs := "", rel := .eq, reason := "given" }
      text := s!"Differentiate x^{d}." }
  let step1 : Step :=
    { index := 1
      claim := { lhs := s!"d/dx x^{d}", rhs := s!"{d}·x^{n}", rel := .eq,
                 reason := "power_rule" }
      text := s!"Power rule: d/dx x^{d} = {d}·x^{n}.  `power_rule` theorem checked." }
  { problem := s!"d/dx x^{d}"
    domain := .calculus
    goal := .differentiate
    steps := [step0, step1]
    answer := s!"{d}·x^{n}"
    badge := .lean_certified }

end MathTool.Calculus
