import Lake
open Lake DSL

package mathTool

require mathlib from git "https://github.com/leanprover-community/mathlib4" @ "v4.33.0"

lean_lib MathTool

@[default_target]
lean_exe mathToolExe {
  root := `MathTool.Cli
}
