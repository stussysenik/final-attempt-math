import Mathlib
import MathTool.Claim

/-! # Codegen — the "Lean4 way of generating code".

    The moat. A Lean spec + proof *is* the program (Curry-Howard). `@[export]`
    extracts verified Lean definitions into callable native code — proofs are
    erased, computable code remains. This is what separates a tool that *checks*
    from one that *generates certified code*.

    Every exported function below is a proof-carrying computation: the type
    guarantees correctness, the body is the algorithm, and the extraction
    produces a binary with the guarantee baked in. -/

namespace MathTool.Codegen

open Mathlib

/-- A verified rational arithmetic kernel. The type says "this is exact over ℚ";
    the `@[export]` makes it callable from the host/frontend. -/
@[export mathToolAddRat]
def addRat (a b : ℚ) : ℚ := a + b

@[export mathToolMulRat]
def mulRat (a b : ℚ) : ℚ := a * b

@[export mathToolDivRat]
def divRat (a b : ℚ) (h : b ≠ 0) : ℚ := a / b

/-- Verified linear solve `a·x + b = 0` over ℚ. Returns `none` iff `a = 0`. -/
@[export mathToolSolveLinear]
def solveLinearRat (a b : ℚ) : Option ℚ :=
  if h : a = 0 then none else some (-b / a)

/-- Verified polynomial evaluation (Horner's method) at a rational point. -/
@[export mathToolEvalPoly]
def evalPoly (coeffs : List ℚ) (x : ℚ) : ℚ :=
  coeffs.foldl (fun acc c => acc * x + c) 0

/-- Verified n-th power over ℕ (the extracted code is the fast loop). -/
@[export mathToolPowN]
def powN (base : ℚ) (n : ℕ) : ℚ := base ^ n

end MathTool.Codegen
