// URLSession.bytes(for:delegate:) and bytes(from:delegate:) through the Foundation overlay, under Darling, against an
// HTTP server on the loopback interface that sends half of the body only after the client has the response.
import Foundation

setvbuf(stdout, nil, _IONBF, 0)

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

let body = [UInt8]((0 ..< 40000).map { UInt8(truncatingIfNeeded: $0 &* 7) })
let half = body.count / 2
let responseSeen = DispatchSemaphore(value: 0)

func listen() -> (Int32, UInt16) {
    let fd = socket(AF_INET, SOCK_STREAM, 0)
    var address = sockaddr_in()
    address.sin_family = sa_family_t(AF_INET)
    address.sin_addr.s_addr = inet_addr("127.0.0.1")
    withUnsafePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
    }
    Darwin.listen(fd, 4)

    var length = socklen_t(MemoryLayout<sockaddr_in>.size)
    withUnsafeMutablePointer(to: &address) {
        $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { _ = getsockname(fd, $0, &length) }
    }
    return (fd, UInt16(bigEndian: address.sin_port))
}

func send(_ fd: Int32, _ bytes: [UInt8]) {
    var sent = 0
    while sent < bytes.count {
        let n = bytes[sent...].withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
        if n <= 0 { return }
        sent += n
    }
}

func serve(_ server: Int32, status: String, waitForClient: Bool) {
    Thread.detachNewThread {
        let client = accept(server, nil, nil)
        var request = [UInt8](repeating: 0, count: 4096)
        _ = read(client, &request, request.count)

        let header = "HTTP/1.1 \(status)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
        send(client, Array(header.utf8) + body[..<half])
        if waitForClient {
            responseSeen.wait()
        }
        send(client, Array(body[half...]))
        close(client)
    }
}

final class Observer: NSObject, NSURLSessionTaskDelegate {
    var completed = false

    func urlSession(_ session: URLSession, task: NSURLSessionTask, didCompleteWithError error: NSError?) {
        completed = true
    }
}

check(MemoryLayout<URLSession.AsyncBytes.Iterator>.size == 24, "the iterator is the 24-byte buffer")

let (server, port) = listen()
let url = URL(string: "http://127.0.0.1:\(port)/body")!

serve(server, status: "200 OK", waitForClient: true)
let observer = Observer()
let (bytes, response) = try await URLSession.shared.bytes(for: URLRequest(url: url), delegate: observer)
check((response as? HTTPURLResponse)?.statusCode == 200, "the response arrives before the whole body")
responseSeen.signal()

var received: [UInt8] = []
for try await byte in bytes {
    received.append(byte)
}
check(received == body, "the bytes are the body")
check(bytes.task.state == .completed, "the task completed")
check(observer.completed, "the caller's delegate is told the task completed")

serve(server, status: "404 Not Found", waitForClient: false)
let (missing, notFound) = try await URLSession.shared.bytes(from: url)
check((notFound as? HTTPURLResponse)?.statusCode == 404, "bytes(from:) returns other status codes")
var count = 0
for try await _ in missing {
    count += 1
}
check(count == body.count, "and their body")

close(server)
do {
    _ = try await URLSession.shared.bytes(from: url)
    check(false, "a refused connection throws")
} catch {
    check((error as? URLError)?.code == .cannotConnectToHost, "a refused connection throws")
}

exit(failures == 0 ? 0 : 1)
