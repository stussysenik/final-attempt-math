# math

A math solver that refuses to render an answer without a proof term.

**Reviewed 2026-11-27** · 2026-08-11 → 2026-08-11 · 1 commit

- **What it is** — Lean 4 engine, SymPy render gate, Python CLI and Haxe frontend behind a claim-chain JSON contract
- **Focus** — eliminating silently wrong answers from step-by-step math tooling
- **Learning outcome** — extracting verified Lean code with `@[export]` and projecting it into an event-sourced UI
- **Innovation** — Tier 1 CAS checks gate rendering; Tier 2 Lean certification upgrades the badge asynchronously
- **Build** — one-day build, 1 commit

## Screenshots / evidence

```text
$ python -m host --help
usage: math [-h] {solve,eval,serve} ...

Verified math engine — it doesn't guess, it certifies.
```

## Run

```sh
cd lean4-core && lake build
python -m host solve "3*x + 5 = 11" --domain algebra
python -m host eval
python -m host serve --port 8100
cd frontend && haxe build.hxml && neko build/MathTool.n
```

## Details

- Any error resolves to `refused`, never `certified`; the eval corpus gate demands ≥90% with zero silent wrongs
- Haxe compiles one source to Neko, JS or hxcpp
