"""gh-style CLI + local server for the verified math engine.

Commands (mirror `gh`):   math solve <problem>   math eval   math serve
The server is the seam the Haxe frontend consumes — POST a problem,
get claim-chain JSON back. Inertia-style: one endpoint, one contract.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from host.verifier import solve, lean_available, LEAN_SRC


def cmd_solve(args: argparse.Namespace) -> int:
    out = solve(args.problem, domain=args.domain)
    print(json.dumps(out, indent=2, ensure_ascii=False))
    return 0 if out.get("badge") in ("lean_certified", "cas_verified") else 1


def cmd_eval(args: argparse.Namespace) -> int:
    """Run the Lean eval corpus gate via the core, plus Tier-1 spot checks."""
    import subprocess
    if not lean_available():
        print("Lean core not built yet. Build: cd lean4-core && lake build", file=sys.stderr)
        return 1
    res = subprocess.run(
        [str(LEAN_SRC / ".lake" / "build" / "bin" / "mathToolExe")],
        cwd=str(LEAN_SRC), capture_output=True, text=True,
        input="eval\n",
    )
    print(res.stdout)
    if res.stderr:
        print(res.stderr, file=sys.stderr)
    return res.returncode


def cmd_serve(args: argparse.Namespace) -> int:
    """Minimal stdlib HTTP server — no framework, no deps, the contract is the API."""
    from http.server import BaseHTTPRequestHandler, HTTPServer

    class H(BaseHTTPRequestHandler):
        def log_message(self, *a):
            pass  # quiet

        def _cors(self):
            # The frontend is served separately from the API (different origin),
            # so the browser needs cross-origin headers to call /solve.
            self.send_header("Access-Control-Allow-Origin", "*")
            self.send_header("Access-Control-Allow-Headers", "Content-Type")
            self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")

        def _json(self, code: int, obj: dict):
            body = json.dumps(obj, ensure_ascii=False).encode()
            self.send_response(code)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(body)))
            self._cors()
            self.end_headers()
            self.wfile.write(body)

        def do_OPTIONS(self):
            # CORS preflight — answer before the browser ever sends the body.
            self.send_response(204)
            self._cors()
            self.end_headers()

        def do_GET(self):
            if self.path == "/health":
                self._json(200, {"ok": True, "lean": lean_available()})
            elif self.path.startswith("/solve"):
                # /solve?p=3*x+%2B+5+%3D+11&domain=algebra
                from urllib.parse import urlparse, parse_qs
                q = parse_qs(urlparse(self.path).query)
                p = q.get("p", [""])[0]
                d = q.get("domain", ["algebra"])[0]
                self._json(200, solve(p, d))
            else:
                self._json(404, {"error": "not_found", "usage": "/solve?p=<problem>&domain=<domain>"})

        def do_POST(self):
            if self.path == "/solve":
                n = int(self.headers.get("Content-Length", 0))
                data = json.loads(self.rfile.read(n)) if n else {}
                out = solve(data.get("problem", ""), data.get("domain", "algebra"))
                self._json(200, out)
            else:
                self._json(404, {"error": "not_found"})

    server = HTTPServer(("127.0.0.1", args.port), H)
    print(f"math-engine serving on http://127.0.0.1:{args.port}")
    print("  GET  /health")
    print("  GET  /solve?p=<problem>&domain=<domain>")
    print("  POST /solve  {\"problem\":..., \"domain\":...}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        return 0


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(prog="math", description="Verified math engine — it doesn't guess, it certifies.")
    sub = p.add_subparsers(dest="cmd", required=True)

    s = sub.add_parser("solve", help="solve a problem, emit claim-chain JSON")
    s.add_argument("problem")
    s.add_argument("--domain", default="algebra")
    s.set_defaults(func=cmd_solve)

    e = sub.add_parser("eval", help="run the eval corpus gate")
    e.set_defaults(func=cmd_eval)

    sv = sub.add_parser("serve", help="start the local server")
    sv.add_argument("--port", type=int, default=8100)
    sv.set_defaults(func=cmd_serve)

    args = p.parse_args(argv)
    return args.func(args)


if __name__ == "__main__":
    sys.exit(main())
