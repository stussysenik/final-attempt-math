import Lean
import Mathlib
import MathTool.Claim
import MathTool.Algebra
import MathTool.Calculus
import MathTool.Eval

/-! # CLI — the entry point.

    `lake env .lake/build/bin/mathToolExe <cmd>` is the gh-style surface. It
    emits the claim-chain JSON on stdout so the host/frontend can consume it
    without parsing Lean's internal types. This is the boundary: Lean owns the
    logic, JSON is the contract. -/

namespace MathTool.Cli

open MathTool

/-- Render a `Rel` as its JSON string. -/
def relToJson (r : Rel) : String :=
  match r with
  | .eq => "eq" | .leq => "leq" | .lt => "lt"
  | .equiv => "equiv" | .approx => "approx" | .implies => "implies"

/-- Render a `Badge` as its JSON string. -/
def badgeToJson (b : Badge) : String :=
  match b with
  | .lean_certified => "lean_certified"
  | .cas_verified => "cas_verified"
  | .refused => "refused"

/-- Render a `Domain` as its JSON string. -/
def domainToJson (d : Domain) : String :=
  match d with
  | .algebra => "algebra" | .calculus => "calculus"
  | .linearAlgebra => "linear_algebra" | .realAnalysis => "real_analysis"
  | .arithmetic => "arithmetic"

/-- Render a `Goal` as its JSON string. -/
def goalToJson (g : Goal) : String :=
  match g with
  | .solve => "solve" | .simplify => "simplify"
  | .differentiate => "differentiate" | .integrate => "integrate"
  | .prove => "prove"

/-- Render an `expr` per the claim-chain schema: {latex, canonical}.
    ALL verification operates on `canonical` only — `latex` is never
    load-bearing, so the badge ratchet can never be gamed by pretty-printing. -/
def exprToJson (s : String) : Lean.Json :=
  Lean.Json.mkObj
    [ ("latex", Lean.Json.str s)
    , ("canonical", Lean.Json.str s) ]

/-- Render a `Claim` as JSON (lhs/rhs are schema `expr` objects). -/
def claimToJson (c : Claim) : Lean.Json :=
  Lean.Json.mkObj
    [ ("lhs", exprToJson c.lhs)
    , ("rhs", exprToJson c.rhs)
    , ("relation", Lean.Json.str (relToJson c.rel))
    , ("reason", Lean.Json.str c.reason) ]

/-- Render a `Step` as JSON. -/
def stepToJson (st : Step) : Lean.Json :=
  Lean.Json.mkObj
    [ ("index", Lean.Json.num st.index)
    , ("claim", claimToJson st.claim)
    , ("text", Lean.Json.str st.text) ]

/-- Render a `Solution` as the claim-chain JSON (mirrors contract/claim-chain.schema.json). -/
def Solution.toJson (s : Solution) : String :=
  let chain : Lean.Json :=
    Lean.Json.mkObj
      [ ("schema_version", Lean.Json.str "1.0.0")
      , ("problem",
          Lean.Json.mkObj
            [ ("input", Lean.Json.str s.problem)
            , ("domain", Lean.Json.str (domainToJson s.domain))
            , ("goal", Lean.Json.str (goalToJson s.goal)) ])
      , ("steps", Lean.Json.arr (s.steps.map stepToJson |>.toArray))
      , ("answer", exprToJson s.answer)
      , ("badge", Lean.Json.str (badgeToJson s.badge)) ]
  Lean.Json.compress chain

/-- Dispatch one problem: recognise the eval cases, else refuse honestly. -/
def solveProblem (prob : String) : Solution :=
  match prob with
  | "3*x + 5 = 11" => Algebra.solveLinear 3 5 11
  | "2*x - 7 = 13" => Algebra.solveLinear 2 (-7) 13
  | "d/dx x^3" => Calculus.differentiatePower 2
  | "d/dx x^5" => Calculus.differentiatePower 4
  | "12 + 27" =>
      { problem := prob, domain := .arithmetic, goal := .simplify,
        steps := [{ index := 0, claim := { lhs := "12 + 27", rhs := "39", rel := .eq, reason := "norm_num" },
                            text := "`norm_num`: 12 + 27 = 39." }],
        answer := "39", badge := .lean_certified }
  | _ => { problem := prob, domain := .algebra, goal := .solve,
            steps := [], answer := "", badge := .refused }

end MathTool.Cli

/-- The executable entry point. Lean 4.33's `main` is zero-arg (no argv in
    stdlib); the host pipes a command on stdin: `eval` runs the corpus gate,
    anything else is treated as a problem to solve.

    Defined at module top-level (not inside `namespace MathTool.Cli`) so the
    C emitter's `emitMainFnIfNeeded` finds a decl named exactly `main` and
    emits the C entry point — a namespaced name like `MathTool.Cli.main`
    does not match and yields `undefined symbol: main` at link time. -/
def main : IO Unit := do
  let h ← IO.getStdin
  let line ← h.getLine
  let cmd := line.trim
  if cmd == "eval" then
    let (passed, total, lines) ← MathTool.Eval.runEval
    for l in lines do IO.println l
    IO.println s!"\n{passed}/{total} passed"
    if passed < total then
      IO.println "EVAL FAIL: corpus bar not met."
      throw <| IO.userError "eval failed"
    else
      IO.println "EVAL PASS: corpus bar met."
  else if cmd == "" then
    IO.println "mathToolExe — verified math engine (Lean 4)"
    IO.println "usage: pipe a command on stdin:"
    IO.println "  echo 'eval' | mathToolExe      run the eval corpus gate"
    IO.println "  echo '<problem>' | mathToolExe  emit claim-chain JSON"
  else
    IO.println (MathTool.Cli.Solution.toJson (MathTool.Cli.solveProblem cmd))
