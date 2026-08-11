// Client — the backend seam.
//
// The ONLY place the frontend talks to the outside world. Talks to the host
// server's /solve endpoint (the same contract the Lean core emits). Cross-
// platform: haxe.Http works on sys (Neko/native) and js (XHR/fetch).
//
// SRP: this module owns the network boundary. It maps untrusted JSON into the
// typed ClaimChain; nothing downstream ever touches raw HTTP.

package;

import haxe.Json;
import Model.ClaimChain;

typedef SolveResult = {
    var ok : Bool;
    var chain : Null<ClaimChain>;
    var reason : String;
};

class Client {
    var baseUrl : String;

    public function new(baseUrl : String) {
        this.baseUrl = baseUrl;
    }

    /// POST a problem to /solve. Callback-style: Haxe's Http is async on
    /// sys, sync-on-complete on js. We keep one shape for both.
    public function solve(problem : String, domain : String,
                          onResult : SolveResult -> Void) : Void {
        var url = baseUrl + "/solve";
        var h = new haxe.Http(url);
        h.setHeader("Content-Type", "application/json");
        h.setPostData(Json.stringify({ problem: problem, domain: domain }));

        h.onData = function(raw : String) {
            var r = parse(raw);
            onResult(r);
        };
        h.onError = function(msg : String) {
            onResult({ ok: false, chain: null, reason: msg });
        };
        h.request(true);
    }

    /// Parse + validate the claim-chain JSON. Fails closed: anything that does
    /// not match the contract is a refusal, never a silent badge.
    public static function parse(raw : String) : SolveResult {
        var dyn : Dynamic;
        try {
            dyn = Json.parse(raw);
        } catch (e : Dynamic) {
            return { ok: false, chain: null, reason: "invalid_json" };
        }
        var badge = dyn.badge;
        if (badge == null || badge == "refused")
            return { ok: false, chain: null, reason: reasonOf(dyn) };
        var chain : ClaimChain = dyn;
        if (!Contract.validate(chain))
            return { ok: false, chain: null, reason: "schema_mismatch" };
        return { ok: true, chain: chain, reason: "" };
    }

    static function reasonOf(dyn : Dynamic) : String {
        var meta = dyn.meta;
        if (meta != null && meta.reason != null) return Std.string(meta.reason);
        return "out_of_scope";
    }
}
