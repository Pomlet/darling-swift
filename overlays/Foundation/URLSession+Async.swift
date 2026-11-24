// The async URLSession methods of the macOS 12 SDK, over the completion-handler tasks
// Darling's NSURLSession implements. Darling's tasks have no per-task delegate, so `delegate` is not consulted.
// Cancelling the calling Swift task cancels the URL session task.

@_exported import Foundation // Clang module

private final class _AsyncURLSessionTask: @unchecked Sendable {
    private let lock = NSLock()
    private var task: NSURLSessionTask?
    private var cancelled = false

    func start(_ task: NSURLSessionTask) {
        lock.lock()
        self.task = task
        let cancelled = self.cancelled
        lock.unlock()

        if cancelled {
            task.cancel()
        } else {
            task.resume()
        }
    }

    func cancel() {
        lock.lock()
        cancelled = true
        let task = self.task
        lock.unlock()

        task?.cancel()
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension URLSession {
    private func _run<T>(
        _ makeTask: (@escaping (T?, URLResponse?, Error?) -> Void) -> NSURLSessionTask
    ) async throws -> (T, URLResponse) {
        let box = _AsyncURLSessionTask()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                box.start(makeTask { value, response, error in
                    if let error = error {
                        continuation.resume(throwing: error)
                    } else if let value = value, let response = response {
                        continuation.resume(returning: (value, response))
                    } else {
                        continuation.resume(throwing: URLError(.badServerResponse))
                    }
                })
            }
        } onCancel: {
            box.cancel()
        }
    }

    public func data(for request: URLRequest, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (Data, URLResponse) {
        try await _run { handler in
            dataTask(with: request) { data, response, error in handler(data ?? Data(), response, error) }
        }
    }

    public func data(from url: URL, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (Data, URLResponse) {
        try await _run { handler in
            dataTask(with: url) { data, response, error in handler(data ?? Data(), response, error) }
        }
    }

    public func upload(for request: URLRequest, from bodyData: Data, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (Data, URLResponse) {
        try await _run { handler in
            uploadTask(with: request, from: bodyData) { data, response, error in handler(data ?? Data(), response, error) }
        }
    }

    /// The returned file is the caller's to move or delete, as on macOS: the session's own copy is removed when
    /// its completion handler returns, so it is moved aside first.
    public func download(for request: URLRequest, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (URL, URLResponse) {
        try await _run { handler in
            downloadTask(with: request) { location, response, error in
                guard let location = location, error == nil else { return handler(nil, response, error) }
                let kept = FileManager.default.temporaryDirectory
                    .appendingPathComponent("CFNetworkDownload_" + UUID().uuidString + ".tmp")
                do {
                    try FileManager.default.moveItem(at: location, to: kept)
                    handler(kept, response, nil)
                } catch {
                    handler(nil, response, error)
                }
            }
        }
    }
}
