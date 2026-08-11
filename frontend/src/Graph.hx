// Graph — the proof as a graph.
//
// Renders a ClaimChain's steps as an SVG node/edge diagram. Each step is a
// node (its claim), and consecutive steps are linked by directed edges
// (the proof flow). This is the "graphs" the product vision named — the claim
// chain is not just a list, it's a rewrite graph.
//
// Pure: takes a ClaimChain, returns an SVG string. No DOM, no state. The
// renderer decides where the string goes (page, file, console-as-text).

package;

import Model.ClaimChain;
import Model.Step;
import Model.Claim;
import MathTool.Renderer;

class Graph {
    static inline var NODE_W = 150;
    static inline var NODE_H = 46;
    static inline var GAP_Y = 28;
    static inline var PAD = 24;

    /// Vertical top-to-bottom proof flow. Each step is a row; edges connect
    /// step i to step i+1. Returns a standalone SVG string.
    public static function render(chain : ClaimChain) : String {
        var steps = chain.steps;
        var n = steps.length;
        if (n == 0) return "";
        var w = NODE_W + PAD * 2;
        var h = n * (NODE_H + GAP_Y) + GAP_Y;
        var cx = w / 2;

        var buf = new StringBuf();
        buf.add('<svg xmlns="http://www.w3.org/2000/svg" width="$w" height="$h" '
              + 'viewBox="0 0 $w $h" font-family="sans-serif" font-size="12">\n');
        buf.add('<defs><marker id="arr" markerWidth="8" markerHeight="8" '
              + 'refX="6" refY="3" orient="auto">'
              + '<path d="M0,0 L6,3 L0,6 Z" fill="#888"/></marker></defs>\n');

        // edges first (behind nodes)
        for (i in 0...n - 1) {
            var y1 = GAP_Y + i * (NODE_H + GAP_Y) + NODE_H;
            var y2 = GAP_Y + (i + 1) * (GAP_Y);
            buf.add('<line x1="$cx" y1="$y1" x2="$cx" y2="$y2" '
                  + 'stroke="#888" marker-end="url(#arr)"/>\n');
        }

        // nodes
        for (i in 0...n) {
            var step = steps[i];
            var cy = GAP_Y + i * (NODE_H + GAP_Y);
            var x = cx - NODE_W / 2;
            var label = esc(step.claim.lhs.latex + " "
                           + Renderer.rel(step.claim.relation) + " "
                           + step.claim.rhs.latex);
            var sub = esc(step.text);
            var fill = stepFill(step.claim.relation);
            buf.add('<g>\n');
            buf.add('  <rect x="$x" y="$cy" width="$NODE_W" height="$NODE_H" '
                  + 'rx="6" ry="6" fill="$fill" stroke="#333" stroke-width="1"/>\n');
            buf.add('  <text x="$cx" y="${cy + 18}" text-anchor="middle" '
                  + 'fill="#fff" font-weight="bold">$label</text>\n');
            buf.add('  <text x="$cx" y="${cy + 34}" text-anchor="middle" '
                  + 'fill="#fff" opacity="0.85">$sub</text>\n');
            buf.add('</g>\n');
        }
        buf.add('</svg>');
        return buf.toString();
    }

    static function stepFill(relation : String) : String {
        return switch relation {
            case "eq": "#2563eb";
            case "leq" | "lt": "#9a6700";
            case "equiv": "#1a7f37";
            case "implies": "#6e40c0";
            case _: "#555";
        };
    }

    static function esc(s : String) : String {
        return StringTools.htmlEscape(s);
    }
}
