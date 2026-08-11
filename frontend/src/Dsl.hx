// Dsl — a category-theoretic DSL for composing math claims.
//
// Curry-Code: a proof IS a program. Here a Claim is a morphism (an arrow
// lhs → rhs in some domain), and the DSL lets you COMPOSE them like category
// theory arrows:  f : a→b,  g : b→c,  g ∘ f : a→c.  The claim chain is exactly
// the trace of composing these morphisms — the proof is the composition.
//
// This is the "dsl" the product vision named, and the "category theory +
// curryhoward" differentiator. It's not decoration: composing claims and
// re-verifying the composite is how you build bigger proofs from small ones.

package;

import Model.Expr;

/// A morphism in the category of (Expr, relation). Composition is the
/// transitive step — the heart of equational reasoning.
typedef Morphism = {
    var lhs : Expr;
    var rhs : Expr;
    var relation : String;
    var reason : String;
    var domain : String;
};

class Dsl {
    /// Identity morphism: e → e. The unit of the category.
    public static function id(e : Expr) : Morphism {
        return { lhs: e, rhs: e, relation: "eq", reason: "refl", domain: "any" };
    }

    /// Compose two morphisms when the rhs of the first matches the lhs of the
    /// second (transitivity). Returns null if they don't compose — composition
    /// is partial, as in any real category.
    public static function compose(f : Morphism, g : Morphism) : Null<Morphism> {
        if (f.rhs.canonical != g.lhs.canonical) return null;
        return {
            lhs: f.lhs,
            rhs: g.rhs,
            relation: "eq",
            reason: f.reason + " ▶ " + g.reason,
            domain: f.domain == g.domain ? f.domain : "mixed"
        };
    }

    /// A literal expression from a canonical string (latex == canonical until
    /// the renderer prettifies it).
    public static function expr(s : String) : Expr {
        return { latex: s, canonical: s };
    }

    /// Wrap a Morphism as a single-step Claim (the claim-chain's atom).
    public static function claimOf(m : Morphism) : Claim {
        return { lhs: m.lhs, rhs: m.rhs, relation: m.relation, reason: m.reason };
    }

    /// Fold a list of composable morphisms into a single claim chain — the
    /// whole proof as one composed arrow, with each intermediate as a step.
    /// This is the Curry-Code move: the list of morphisms IS the proof term.
    public static function proof(morphisms : Array<Morphism>) : Array<Claim> {
        var claims = [];
        for (i in 0...morphisms.length) {
            claims.push(claimOf(morphisms[i]));
        }
        return claims;
    }

    /// The canonical form of a composed chain — what the final answer is.
    /// Walks the composition and returns the terminal rhs.
    public static function canonicalOf(morphisms : Array<Morphism>) : String {
        if (morphisms.length == 0) return "";
        return morphisms[morphisms.length - 1].rhs.canonical;
    }
}
