// App — the wiring. The only imperative shell in the system.
//
// Everything else is pure: the reducer is UI = f(state), the client maps
// JSON→typed, the renderers map IR→pixels. This module is the thin glue that
// connects them: it owns the app loop, dispatches actions, and calls the
// right renderer for the target (DOM on js, console on sys).
//
// Two backends, one contract. The reducer and state never know which one is
// rendering — that's the whole point of the IR seam.

package;

import Model.AppState;
import Model.Action;
import Model.SolveState;
import Model.ClaimChain;
import MathTool.Reducer;
import MathTool.Badge;

class App {
    var state : AppState;
    var client : Client;
    var host : String;

    #if js
    var jsRenderer : HtmlRenderer;
    #end
    var consoleRenderer : ConsoleRenderer;

    public function new(host : String) {
        this.host = host;
        this.client = new Client(host);
        this.state = Reducer.init();
    }

    /// The single transition point. Pure reducer, then render. Every state
    /// change in the app goes through here — the event-sourced core.
    function step(action : Action) {
        state = Reducer.transition(state, action);
        render();
    }

    function render() {
        #if js
            if (jsRenderer != null) jsRenderer.render(state);
        #else
            Sys.println(consoleRenderer.render(state));
        #end
    }

    /// User submitted a problem. The live pipeline: Parsing → Verifying →
    /// async backend → Certified/Refused/Error.
    public function submit(problem : String, domain : String) {
        if (StringTools.trim(problem) == "") return;
        step(SetInput(problem));
        step(Submit);
        step(Verifying(2));
        client.solve(problem, domain, function(res) {
            if (res.ok) step(GotResult(res.chain));
            else step(GotRefusal(res.reason));
        });
    }

    /// Rewind the history cursor — the "infinite history" feature.
    public function rewind(to : Int) {
        if (to >= 0 && to < state.history.length) step(Rewind(to));
    }

    // ── js entry: mount DOM, wire controls ──────────────────────────────────

    #if js
    public function mountJs(rootId : String) {
        jsRenderer = HtmlRenderer.mount(rootId, function(problem, domain) {
            submit(problem, domain);
        });
        jsRenderer.onAction = function(a) step(a);
        render();
    }
    #end

    // ── sys entry: interactive console loop ──────────────────────────────────

    #if sys
    public function runConsole() {
        consoleRenderer = new ConsoleRenderer();
        Sys.println("math — verified, not guessed    (host: " + host + ")");
        Sys.println("type a problem and press enter.  commands: /hist, /rewind <n>, /quit");
        render();
        while (true) {
            Sys.print("> ");
            var line = Sys.stdin().readLine();
            if (line == "/quit") break;
            if (line == "/hist") {
                render();
                continue;
            }
            if (StringTools.startsWith(line, "/rewind ")) {
                var n = Std.parseInt(line.substr(8));
                if (n != null) rewind(n);
                continue;
            }
            submit(line, "algebra");
        }
    }
    #end
}
