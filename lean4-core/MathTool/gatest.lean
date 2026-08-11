import Lean
def test : Json :=
  Json.mkObj [("schema_version", Json.str "1.0.0"), ("badge", Json.str "lean_certified")]
def main (args : List String) : IO Unit := do
  IO.println (Lean.Json.compress test)
EOF
lake env lean MathTool/gatest.lean 2>&1 | head -5
rm -f MathTool/gatest.lean