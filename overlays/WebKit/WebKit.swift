// The Swift refinements of WKWebView's script and find methods, written for Darling from the public API: the
// Objective-C methods are NS_REFINED_FOR_SWIFT, and Swift callers get a Result instead of an (id, NSError) pair and
// default arguments.

@_exported import _WebKitOverlayShims
import Foundation

// A script that completes without a value or error succeeds with a nil boxed as Any, which a caller that casts the
// value sees as absent.
private func resultHandler(_ handler: ((Result<Any, Error>) -> Void)?) -> ((Any?, Error?) -> Void)? {
    guard let handler = handler else { return nil }

    return { value, error in
        if let error = error {
            handler(.failure(error))
        } else {
            handler(.success(value as Any))
        }
    }
}

@available(macOS 11.0, *)
extension WKWebView {
    public func evaluateJavaScript(_ javaScript: String, in frame: WKFrameInfo? = nil, in contentWorld: WKContentWorld,
                                   completionHandler: ((Result<Any, Error>) -> Void)? = nil) {
        __evaluateJavaScript(javaScript, inFrame: frame, in: contentWorld, completionHandler: resultHandler(completionHandler))
    }

    public func callAsyncJavaScript(_ functionBody: String, arguments: [String: Any] = [:], in frame: WKFrameInfo? = nil,
                                    in contentWorld: WKContentWorld,
                                    completionHandler: ((Result<Any, Error>) -> Void)? = nil) {
        __callAsyncJavaScript(functionBody, arguments: arguments, inFrame: frame, in: contentWorld,
                              completionHandler: resultHandler(completionHandler))
    }

    public func find(_ string: String, configuration: WKFindConfiguration = .init(),
                     completionHandler: @escaping (WKFindResult) -> Void) {
        __find(string, with: configuration, completionHandler: completionHandler)
    }
}
