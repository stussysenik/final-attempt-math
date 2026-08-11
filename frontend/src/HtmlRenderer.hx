// HtmlRenderer — the visual surface (js target only).
//
// Turns the app state's IR into real DOM. This is the "functional visual
// first" deliverable: a surface the user sees and operates. It owns the DOM
// tree; the reducer owns the state; the client owns the network. SRP.
//
// #if js — the whole file is browser-only. On Neko/native the console
// renderer is the surface. One IR, multiple emit backends, same as the Graph.

package;

import haxe.Json;
import Model.AppState;
import Model.SolveState;
import Model.ClaimChain;
import Model.Step;
import Model.Claim;
import Model.Problem;
import Model.Answer;
import Model.Action;
import MathTool.Badge;
import MathTool.Renderer;

#if js
import js.html.Element;
import js.html.InputElement;
import js.html.SelectElement;
import js.Browser;
#end

#if js
class HtmlRenderer {
    var root : Element;
    var input : InputElement;
    var domain : SelectElement;
    var onSolve : String -> String -> Void;

    public function new() {}

    public static function mount(rootId : String,
                                 onSolve : String -> String -> Void) : HtmlRenderer {
        var r = new HtmlRenderer();
        r.root = Browser.document.getElementById(rootId);
        r.onSolve = onSolve;
        r.build();
        return r;
    }

    function build() {
        root.innerHTML = "";
        root.appendChild(style());

        var header = el("div", "mt-header");
        header.innerHTML = "<h1>math</h1><p>verified, not guessed</p>";
        root.appendChild(header);

        var controls = el("div", "mt-controls");
        input = Browser.document.createInputElement();
        input.className = "mt-input";
        input.placeholder = "e.g. 3*x + 5 = 11";
        domain = Browser.document.createSelectElement();
        for (d in ["algebra","calculus","arithmetic","linear_algebra","real_analysis"]) {
            var o = Browser.document.createOptionElement();
            o.value = d; o.text = d;
            domain.add(o);
        }
        var btn = el("button", "mt-btn");
        btn.textContent = "solve";
        btn.onclick = function(_) onSolve(input.value, domain.value);
        input.addEventListener("keydown", function(e) {
            if (e.keyCode == 13) onSolve(input.value, domain.value);
        });
        controls.appendChild(input);
        controls.appendChild(domain);
        controls.appendChild(btn);
        root.appendChild(controls);

        var out = el("div", "mt-output");
        out.id = "mt-output";
        root.appendChild(out);

        var hist = el("div", "mt-history");
        hist.id = "mt-history";
        root.appendChild(hist);
    }

    /// Render the full state: result panel + history rewind controls.
    public function render(s : AppState) {
        var out = Browser.document.getElementById("mt-output");
        out.innerHTML = "";
        switch s.current {
            case Empty:
                out.innerHTML = "<p class='mt-hint'>type a problem and press solve.</p>";
            case Parsing:
                out.innerHTML = '<p class="mt-status">parsing "${esc(s.input)}"…</p>';
            case Verifying(tier):
                out.innerHTML = '<p class="mt-status">verifying (tier $tier)…</p>';
            case Certified(chain):
                out.appendChild(renderChain(chain));
            case Refused(reason):
                out.innerHTML = '<p class="mt-refused">refused: ${esc(reason)}</p>';
            case Error(msg):
                out.innerHTML = '<p class="mt-error">error: ${esc(msg)}</p>';
        }
        renderHistory(s);
    }

    function renderChain(chain : ClaimChain) : Element {
        var wrap = el("div", "mt-chain");

        var badge = el("div", "mt-badge mt-badge-" + chain.badge);
        badge.textContent = Badge.render(chain.badge);
        wrap.appendChild(badge);

        var prob = el("div", "mt-problem");
        prob.innerHTML = '<span class="mt-dom">${esc(chain.problem.domain)}</span>'
                       + ' · <span class="mt-goal">${esc(chain.problem.goal)}</span>';
        wrap.appendChild(prob);

        var steps = el("ol", "mt-steps");
        for (st in chain.steps) {
            var li = el("li", "mt-step");
            li.innerHTML = '<span class="mt-claim">'
                + esc(st.claim.lhs.latex) + ' ' + Renderer.rel(st.claim.relation)
                + ' ' + esc(st.claim.rhs.latex) + '</span>'
                + '<span class="mt-reason">' + esc(st.text) + '</span>';
            steps.appendChild(li);
        }
        wrap.appendChild(steps);

        var ans = el("div", "mt-answer");
        ans.innerHTML = "<span class='mt-ans-label'>answer</span> "
                      + esc(chain.answer.latex);
        wrap.appendChild(ans);

        // the proof graph
        var svg = Graph.render(chain);
        if (svg != "") {
            var gwrap = el("div", "mt-graph");
            gwrap.innerHTML = svg;
            wrap.appendChild(gwrap);
        }

        var meta = el("div", "mt-meta");
        meta.textContent = '${chain.meta.total_ms}ms · tier ${chain.meta.tier}';
        wrap.appendChild(meta);

        return wrap;
    }

    /// Infinite history rewind: a scrubber over every past state.
    function renderHistory(s : AppState) {
        var hist = Browser.document.getElementById("mt-history");
        hist.innerHTML = "";
        if (s.history.length == 0) return;
        var title = el("div", "mt-hist-title");
        title.textContent = 'history (${s.history.length}) — click to rewind';
        hist.appendChild(title);
        for (i in 0...s.history.length) {
            var e = s.history[i];
            var chip = el("button", "mt-chip" + (i == s.cursor ? " active" : ""));
            chip.textContent = '#${i + 1} ${e.input}';
            chip.onclick = function(_) {
                // dispatch the rewind back to the app loop
                if (onAction != null) onAction(Rewind(i));
            };
            hist.appendChild(chip);
        }
    }

    public var onAction : Action -> Void;

    // ── tiny DOM helpers ─────────────────────────────────────────────────────

    static function el(tag : String, cls : String) : Element {
        var e = Browser.document.createElement(tag);
        e.className = cls;
        return e;
    }

    static function esc(s : String) : String {
        return StringTools.htmlEscape(s);
    }

    static function style() : Element {
        var s = Browser.document.createElement("style");
        s.textContent = "
            .mt-header h1 { margin:0; font-size:28px; letter-spacing:-0.5px; }
            .mt-header p  { margin:2px 0 0; color:#666; font-size:13px; }
            .mt-controls { display:flex; gap:8px; margin:16px 0; }
            .mt-input { flex:1; padding:10px 12px; font-size:16px; border:1px solid #ccc;
                        border-radius:6px; }
            .mt-btn { padding:10px 18px; font-size:15px; background:#2563eb; color:#fff;
                      border:none; border-radius:6px; cursor:pointer; }
            .mt-output { min-height:60px; }
            .mt-badge { display:inline-block; padding:4px 10px; border-radius:12px;
                        font-weight:bold; font-size:13px; color:#fff; }
            .mt-badge-lean_certified { background:#1a7f37; }
            .mt-badge-cas_verified   { background:#9a6700; }
            .mt-problem { margin:8px 0; font-size:13px; color:#555; }
            .mt-dom { background:#eef; padding:1px 6px; border-radius:4px; }
            .mt-goal { background:#efe; padding:1px 6px; border-radius:4px; }
            .mt-steps { margin:12px 0; padding-left:22px; }
            .mt-step { margin:6px 0; }
            .mt-claim { font-family:monospace; font-size:15px; }
            .mt-reason { display:block; font-size:12px; color:#777; margin-left:4px; }
            .mt-answer { margin:14px 0; font-size:22px; font-weight:bold; }
            .mt-ans-label { font-size:12px; color:#888; font-weight:normal; }
            .mt-graph { margin:14px 0; overflow-x:auto; }
            .mt-meta { font-size:12px; color:#999; }
            .mt-history { margin-top:20px; border-top:1px solid #eee; padding-top:10px; }
            .mt-hist-title { font-size:12px; color:#999; margin-bottom:6px; }
            .mt-chip { margin:3px; padding:4px 10px; font-size:12px; border:1px solid #ddd;
                       border-radius:10px; background:#fafafa; cursor:pointer; }
            .mt-chip.active { background:#2563eb; color:#fff; border-color:#2563eb; }
            .mt-hint { color:#999; }
            .mt-refused { color:#6e6e6e; }
            .mt-error { color:#cf222e; }
        ";
        return s;
    }
}
#end
