// MathTool — the verified math surface.
//
// Cross-platform Haxe frontend. UI = f(state). The claim-chain JSON from the
// host is the only input; this file is the entry point that boots the App.
// Data-oriented, immutable state, event-sourced history for infinite rewind.
//
// Targets: JS (browser) + sys/native (console). One IR, multiple emit backends.
// Shared types live in Model.hx; this file keeps the reducer, badge, IR seam.

package;

import Model.AppState;
import Model.Action;
import Model.SolveState;
import Model.Step;
import Model.Answer;
import Model.ClaimChain;
import Model.HistoryEntry;

// ── Pure reducer: state transition is a pure function ────────────────────

class Reducer {
    public static function init() : AppState {
        return { input: "", current: Empty, history: [], cursor: 0 };
    }

    public static function transition(s : AppState, action : Action) : AppState {
        return switch action {
            case SetInput(text):
                { input: text, current: s.current, history: s.history, cursor: s.cursor };
            case Submit:
                pushHistory(s, Parsing);
            case Verifying(tier):
                pushHistory(s, Verifying(tier));
            case GotResult(chain):
                pushHistory(s, Certified(chain));
            case GotRefusal(reason):
                pushHistory(s, Refused(reason));
            case GotError(msg):
                pushHistory(s, Error(msg));
            case Rewind(to):
                { input: s.input, current: s.history[to].state, history: s.history, cursor: to };
            case Clear:
                init();
        }
    }

    static function pushHistory(s : AppState, next : SolveState) : AppState {
        var entry : HistoryEntry = { t: Date.now().getTime(), state: next, input: s.input };
        return {
            input: s.input,
            current: next,
            history: s.history.concat([entry]),
            cursor: s.history.length,
        };
    }
}

// ── Badge — the brand, the moat, the render gate ─────────────────────────

class Badge {
    public static function render(b : String) : String {
        // The render gate: wrong-with-a-badge is the one unforgivable bug.
        // This function is the ONLY place a badge string becomes pixels.
        return switch b {
            case "lean_certified": "✓ Lean certified";
            case "cas_verified": "✓ CAS verified";
            case "refused": "— refused (out of scope)";
            case other: '— unknown badge "$other"';  // never silently badge
        }
    }

    public static function color(b : String) : Int {
        return switch b {
            case "lean_certified": 0x1a7f37;   // green
            case "cas_verified":   0x9a6700;   // amber
            case "refused":        0x6e6e6e;   // grey
            case _:                0xcf222e;   // red = bug
        };
    }
}

// — Renderer: state → IR (backend-agnostic) + shared relation symbols ──────

class Renderer {
    // The emit seam: one IR, multiple backends. Returns a structured IR;
    // the target emitter (DOM / console / SVG) turns it into bytes.
    public static function toIR(s : AppState) : Dynamic {
        return {
            input: s.input,
            state: stateLabel(s.current),
            badge: badgeOf(s.current),
            steps: stepsOf(s.current),
            answer: answerOf(s.current),
            history_len: s.history.length,
            cursor: s.cursor
        };
    }

    public static function rel(r : String) : String return switch r {
        case "eq": "="; case "leq": "≤"; case "lt": "<";
        case "equiv": "≡"; case "approx": "≈"; case "implies": "⇒";
        case _: r;
    }

    static function stateLabel(c : SolveState) : String return switch c {
        case Empty: "empty"; case Parsing: "parsing";
        case Verifying(t): 'verifying($t)';
        case Certified(_): "certified"; case Refused(r): 'refused: $r';
        case Error(m): 'error: $m';
    }
    static function badgeOf(c : SolveState) : String return switch c {
        case Certified(ch): ch.badge; case _: "";
    }
    static function stepsOf(c : SolveState) : Array<Step> return switch c {
        case Certified(ch): ch.steps; case _: [];
    }
    static function answerOf(c : SolveState) : Answer return switch c {
        case Certified(ch): ch.answer; case _: { latex: "", canonical: "" };
    }
}

// ── Entry point ──────────────────────────────────────────────────────────

class MathTool {
    static var HOST = "http://127.0.0.1:8100";

    static function main() {
        var app = new App(HOST);
        #if js
            app.mountJs("app");
        #else
            app.runConsole();
        #end
    }
}
