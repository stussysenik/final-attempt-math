// Contract — the render gate's load-bearing twin.
//
// The Lean core's JSON is untrusted until it proves it matches the claim-chain
// schema. This module is the ONLY place that decides "is this a valid chain".
// It enforces the invariant the schema declares: every expr carries a
// `canonical` field, and verification operates on canonical alone.
//
// Split from Client so the rule is unit-testable without a network.

package;

import Model.ClaimChain;
import Model.Claim;
import Model.Step;
import Model.Answer;
import Model.Problem;
import Model.Expr;

class Contract {
    /// A valid expr has both latex and canonical strings. Canonical is the
    /// load-bearing field — if it's missing, the expr cannot be verified.
    public static function validExpr(e : Expr) : Bool {
        return e != null && Std.isOfType(e.latex, String)
                         && Std.isOfType(e.canonical, String);
    }

    /// A valid claim: both sides are valid exprs, relation is a known string.
    static var RELATIONS = ["eq","leq","lt","equiv","approx","implies"];

    public static function validClaim(c : Claim) : Bool {
        return c != null && validExpr(c.lhs) && validExpr(c.rhs)
               && c.relation != null && RELATIONS.indexOf(c.relation) >= 0;
    }

    /// A valid chain: well-formed problem, every step valid, a real answer
    /// expr, and a badge we recognise. One pass, fail-closed.
    static var BADGES = ["lean_certified","cas_verified","refused"];

    public static function validate(chain : ClaimChain) : Bool {
        if (chain == null) return false;
        if (chain.schema_version == null) return false;
        if (chain.problem == null || chain.problem.input == null) return false;
        if (chain.answer == null || !validExpr(chain.answer)) return false;
        if (chain.steps == null) return false;
        for (s in chain.steps) {
            if (s == null || !validClaim(s.claim)) return false;
        }
        if (chain.badge == null || BADGES.indexOf(chain.badge) < 0) return false;
        return true;
    }
}
