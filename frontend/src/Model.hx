// Model — the shared data layer. The one source of truth for the shape of
// state across every module (reducer, client, renderers, graph, DSL).
//
// DOP: data is generic, immutable, and separate from code. Every field here
// is the contract — the Lean core emits JSON that must match these typedefs,
// the renderers consume them, the reducer threads them. If this changes, the
// contract changes.

package;

// ── Claim-chain schema (mirrors contract/claim-chain.schema.json) ───────────

typedef Expr = { latex : String, canonical : String };
typedef Claim = { lhs : Expr, rhs : Expr, relation : String, reason : String };
typedef Step  = { index : Int, claim : Claim, text : String };
typedef Problem = { input : String, domain : String, goal : String };
typedef Answer = { latex : String, canonical : String };
typedef Meta = {
    lean_ms : Int,
    cas_ms : Int,
    tier : Int,
    total_ms : Int,
};
typedef ClaimChain = {
    var schema_version : String;
    var problem : Problem;
    var steps : Array<Step>;
    var answer : Answer;
    var badge : String;
    var meta : Meta;
};

// ── Finite state machine for the solve flow ─────────────────────────────────

enum SolveState {
    Empty;
    Parsing;
    Verifying(tier : Int);
    Certified(chain : ClaimChain);
    Refused(reason : String);
    Error(msg : String);
}

// ── The app state — one atomic immutable value ──────────────────────────────

typedef HistoryEntry = { t : Float, state : SolveState, input : String };
typedef AppState = {
    input : String,
    current : SolveState,
    history : Array<HistoryEntry>,   // event-sourced, infinite rewind
    cursor : Int,                    // position in history for rewind
};

// ── Actions the reducer accepts ─────────────────────────────────────────────

enum Action {
    SetInput(text : String);
    Submit;
    Verifying(tier : Int);
    GotResult(chain : ClaimChain);
    GotRefusal(reason : String);
    GotError(msg : String);
    Rewind(to : Int);
    Clear;
}
