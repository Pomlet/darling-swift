// URLSession.bytes(for:delegate:) and bytes(from:delegate:) of the macOS 12 SDK, written for Darling: the bytes of the
// response body arrive through a data task's per-task delegate as Darling's NSURLSession delivers them.
//
// _AsyncBytesBuffer is the buffer behind the AsyncBytes iterators. Clients built against the macOS SDK inline its
// next(): they read and advance nextPointer while it differs from endPointer, and call reloadBufferAndNext() when
// it does not. Its stored properties are therefore frozen as storage, nextPointer, endPointer (24 bytes), the layout
// such inlined code was observed to use; everything else lives in the storage object. The buffering scheme follows
// the AsyncBufferedByteIterator of apple/swift-async-algorithms (Apache-2.0).

@_exported import Foundation // Clang module

@frozen
public struct _AsyncBytesBuffer: AsyncIteratorProtocol {
    public typealias Element = UInt8

    @usableFromInline
    internal final class Storage {
        fileprivate let buffer: UnsafeMutableRawBufferPointer
        fileprivate let read: (UnsafeMutableRawBufferPointer) async throws -> Int
        fileprivate var finished = false

        fileprivate init(capacity: Int, read: @escaping (UnsafeMutableRawBufferPointer) async throws -> Int) {
            buffer = UnsafeMutableRawBufferPointer.allocate(byteCount: capacity, alignment: MemoryLayout<AnyObject>.alignment)
            self.read = read
        }

        deinit {
            buffer.deallocate()
        }
    }

    @usableFromInline internal let storage: Storage
    @usableFromInline internal var nextPointer: UnsafeRawPointer
    @usableFromInline internal var endPointer: UnsafeRawPointer

    internal init(capacity: Int, read: @escaping (UnsafeMutableRawBufferPointer) async throws -> Int) {
        storage = Storage(capacity: capacity, read: read)
        nextPointer = UnsafeRawPointer(storage.buffer.baseAddress!)
        endPointer = nextPointer
    }

    @inline(never) @usableFromInline
    internal mutating func reloadBufferAndNext() async throws -> UInt8? {
        if storage.finished {
            return nil
        }

        try Task.checkCancellation()
        let count: Int
        do {
            count = try await storage.read(storage.buffer)
        } catch {
            storage.finished = true
            nextPointer = endPointer
            throw error
        }

        if count == 0 {
            storage.finished = true
            nextPointer = endPointer
            return nil
        }

        nextPointer = UnsafeRawPointer(storage.buffer.baseAddress!)
        endPointer = nextPointer + count
        return try await next()
    }

    @inlinable @inline(__always)
    public mutating func next() async throws -> UInt8? {
        if _fastPath(nextPointer != endPointer) {
            let byte = nextPointer.load(as: UInt8.self)
            nextPointer += 1
            return byte
        }
        return try await reloadBufferAndNext()
    }
}

// The body of one data task: the response, then chunks of data until the task completes. Delegate callbacks arrive
// on the session's delegate queue; the reader waits on a continuation when no data is pending.
private final class _URLSessionByteStream: NSObject, NSURLSessionDataDelegate, @unchecked Sendable {
    private let lock = NSLock()
    private let forward: NSURLSessionTaskDelegate?
    private var response: CheckedContinuation<URLResponse, Error>?
    private var chunks: [Data] = []
    private var offset = 0
    private var completed = false
    private var error: Error?
    private var reader: CheckedContinuation<Void, Never>?
    var task: URLSessionDataTask!

    init(forward: NSURLSessionTaskDelegate?) {
        self.forward = forward
    }

    // The caller's delegate gets the task messages this stream does not handle itself, such as challenges and
    // redirections.
    override func responds(to selector: Selector) -> Bool {
        return super.responds(to: selector) || (forward?.responds(to: selector) ?? false)
    }

    override func forwardingTarget(for selector: Selector) -> Any? {
        return forward
    }

    func waitForResponse() async throws -> URLResponse {
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                lock.lock()
                response = continuation
                lock.unlock()
                task.resume()
            }
        } onCancel: {
            task.cancel()
        }
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive received: URLResponse,
                    completionHandler: @escaping (NSURLSessionResponseDisposition) -> Void) {
        lock.lock()
        let continuation = response
        response = nil
        lock.unlock()

        completionHandler(.allow)
        continuation?.resume(returning: received)
    }

    func urlSession(_ session: URLSession, dataTask: URLSessionDataTask, didReceive data: Data) {
        lock.lock()
        chunks.append(data)
        let waiting = reader
        reader = nil
        lock.unlock()

        waiting?.resume()
    }

    func urlSession(_ session: URLSession, task: NSURLSessionTask, didCompleteWithError failure: NSError?) {
        lock.lock()
        completed = true
        error = failure
        let continuation = response
        response = nil
        let waiting = reader
        reader = nil
        lock.unlock()

        // The task holds its delegate until it completes; AsyncBytes keeps the stream from here on.
        task.delegate = nil
        continuation?.resume(throwing: failure ?? URLError(.badServerResponse))
        waiting?.resume()
        forward?.urlSession?(session, task: task, didCompleteWithError: failure)
    }

    // Copies pending data into the buffer; 0 means the body ended.
    func read(into buffer: UnsafeMutableRawBufferPointer) async throws -> Int {
        while true {
            lock.lock()
            let ready = !chunks.isEmpty || completed
            lock.unlock()

            if !ready {
                await withCheckedContinuation { continuation in
                    lock.lock()
                    if chunks.isEmpty && !completed {
                        reader = continuation
                        lock.unlock()
                    } else {
                        lock.unlock()
                        continuation.resume()
                    }
                }
                continue
            }

            lock.lock()
            defer { lock.unlock() }
            guard let chunk = chunks.first else {
                if let error = error {
                    throw error
                }
                return 0
            }

            let count = min(buffer.count, chunk.count - offset)
            chunk.withUnsafeBytes { bytes in
                buffer.copyMemory(from: UnsafeRawBufferPointer(rebasing: bytes[offset ..< offset + count]))
            }
            offset += count
            if offset == chunk.count {
                chunks.removeFirst()
                offset = 0
            }
            return count
        }
    }
}

@available(macOS 12.0, iOS 15.0, tvOS 15.0, watchOS 8.0, *)
extension URLSession {
    public struct AsyncBytes: AsyncSequence {
        public typealias Element = UInt8

        private let stream: _URLSessionByteStream

        fileprivate init(stream: _URLSessionByteStream) {
            self.stream = stream
        }

        public var task: URLSessionDataTask {
            return stream.task
        }

        @frozen
        public struct Iterator: AsyncIteratorProtocol {
            public typealias Element = UInt8

            @usableFromInline var buffer: _AsyncBytesBuffer

            fileprivate init(stream: _URLSessionByteStream) {
                buffer = _AsyncBytesBuffer(capacity: 16384) { try await stream.read(into: $0) }
            }

            @inlinable
            public mutating func next() async throws -> UInt8? {
                return try await buffer.next()
            }
        }

        public func makeAsyncIterator() -> Iterator {
            return Iterator(stream: stream)
        }
    }

    public func bytes(for request: URLRequest, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (AsyncBytes, URLResponse) {
        let stream = _URLSessionByteStream(forward: delegate)
        stream.task = dataTask(with: request)
        stream.task.delegate = stream
        let response = try await stream.waitForResponse()
        return (AsyncBytes(stream: stream), response)
    }

    public func bytes(from url: URL, delegate: NSURLSessionTaskDelegate? = nil) async throws -> (AsyncBytes, URLResponse) {
        return try await bytes(for: URLRequest(url: url), delegate: delegate)
    }
}
