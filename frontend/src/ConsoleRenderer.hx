// ConsoleRenderer — the text emit backend (sys/native target).
//
// Same IR as HtmlRenderer, different target. On Neko/native this is the
// surface; on js the DOM renderer takes over. One IR, two backends.

package;

import Model.AppState;
import Model.SolveState;
import Model.ClaimChain;
import MathTool.Renderer;
import MathTool.Badge;

class ConsoleRenderer {
    public function new() {}

    public function render(s : AppState) : String {
        var buf = new StringBuf();
        buf.add("╔══════════════════════════════════════╗\n");
        buf.add("║  math — verified, not guessed        ║\n");
        buf.add("╚══════════════════════════════════════╝\n\n");
        switch s.current {
            case Empty:
                buf.add("  type a problem and press enter.\n");
            case Parsing:
                buf.add('  parsing "${s.input}"…\n');
            case Verifying(tier):
                buf.add('  verifying (tier $tier)…\n');
            case Certified(chain):
                buf.add('  ${chain.problem.input}\n');
                buf.add('  domain: ${chain.problem.domain}  goal: ${chain.problem.goal}\n\n');
                for (st in chain.steps) {
                    buf.add('  [${st.index}] ${st.claim.lhs.latex} '
                          + '${Renderer.rel(st.claim.relation)} ${st.claim.rhs.latex}\n');
                    buf.add('       ${st.text}\n');
                }
                buf.add('\n  answer: ${chain.answer.latex}\n');
                buf.add('  ${Badge.render(chain.badge)}\n');
                buf.add('  (${chain.meta.total_ms}ms, tier ${chain.meta.tier})\n');
            case Refused(reason):
                buf.add('  refused: $reason\n');
            case Error(msg):
                buf.add('  error: $msg\n');
        }
        buf.add('\n  history: ${s.history.length} entries  (cursor: ${s.cursor})\n');
        return buf.toString();
    }
}
