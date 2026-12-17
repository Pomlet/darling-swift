// WKWebView's Swift-refined evaluateJavaScript, callAsyncJavaScript and find, WKFindConfiguration and WKContentWorld,
// under Darling. Darling's web views cannot run scripts, so the scripts fail and nothing is found.
import AppKit
import WebKit

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

func waitFor(_ done: () -> Bool) {
    let deadline = Date(timeIntervalSinceNow: 10)
    while !done() && Date() < deadline {
        RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.05))
    }
}

let configuration = WKFindConfiguration()
check(configuration.wraps && !configuration.backwards && !configuration.caseSensitive, "find configuration defaults")
configuration.backwards = true
configuration.caseSensitive = true
configuration.wraps = false
let copy = configuration.copy() as! WKFindConfiguration
check(copy !== configuration && copy.backwards && copy.caseSensitive && !copy.wraps, "copy keeps the options")

check(WKContentWorld.page === WKContentWorld.page && WKContentWorld.page !== WKContentWorld.defaultClient,
      "built-in worlds are distinct singletons")
check(WKContentWorld.world(name: "a") === WKContentWorld.world(name: "a"), "a name maps to one world")
check(WKContentWorld.world(name: "a").name == "a" && WKContentWorld.page.name == nil, "world names")

let webView = WKWebView(frame: NSRect(x: 0, y: 0, width: 100, height: 100), configuration: WKWebViewConfiguration())

var evaluated: Result<Any, Error>?
webView.evaluateJavaScript("1 + 1", in: nil, in: .page) { evaluated = $0 }
waitFor { evaluated != nil }
if case .failure(let error)? = evaluated {
    check(error._domain == WKErrorDomain, "evaluateJavaScript fails with a WebKit error")
} else {
    check(false, "evaluateJavaScript fails with a WebKit error")
}

var called: Result<Any, Error>?
webView.callAsyncJavaScript("return x", arguments: ["x": 1], in: nil, in: .defaultClient) { called = $0 }
waitFor { called != nil }
if case .failure? = called { check(true, "callAsyncJavaScript fails") } else { check(false, "callAsyncJavaScript fails") }

webView.evaluateJavaScript("1", in: nil, in: .page)

var found: WKFindResult?
webView.find("text") { found = $0 }
waitFor { found != nil }
check(found.map { !$0.matchFound } ?? false, "find completes without a match")

exit(failures == 0 ? 0 : 1)
