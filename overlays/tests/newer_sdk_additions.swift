// Result.Publisher, Optional.Publisher and Just.setFailureType(to:) in Combine, DispatchQueue.asyncAndWait,
// CGContext.textPosition and the CoreGraphics debugDescriptions, and NWPath.isConstrained, under Darling.
import Combine
import CoreGraphics
import Dispatch
import Network

var failures = 0
func check(_ condition: Bool, _ label: String) {
    print(condition ? "ok:" : "FAIL:", label)
    if !condition { failures += 1 }
}

struct E: Error, Equatable {}

var received: [Int] = []
var completion: Subscribers.Completion<E>?
let failable: Result<Int, E>.Publisher = Just(1).setFailureType(to: E.self)
_ = failable.sink(receiveCompletion: { completion = $0 }, receiveValue: { received.append($0) })
check(received == [1] && completion == .finished, "setFailureType keeps the value and finishes")

received = []
_ = Result<Int, E>.success(2).publisher.sink(receiveCompletion: { completion = $0 }, receiveValue: { received.append($0) })
check(received == [2] && completion == .finished, "Result.Publisher publishes a success")
_ = Result<Int, E>.failure(E()).publisher.sink(receiveCompletion: { completion = $0 }, receiveValue: { received.append($0) })
check(received == [2] && completion == .failure(E()), "Result.Publisher fails with the failure")
check(Result<Int, E>.Publisher(.success(3)).result == .success(3), "Result.Publisher keeps its result")

var optionals: [Int] = []
_ = Optional(4).publisher.sink { optionals.append($0) }
_ = Optional<Int>.none.publisher.sink { optionals.append($0) }
check(optionals == [4], "Optional.Publisher publishes only a value")
check(Optional<Int>.Publisher(5).output == 5, "Optional.Publisher keeps its output")

let queue = DispatchQueue(label: "asyncAndWait")
var order: [Int] = []
queue.async { order.append(1) }
let value = queue.asyncAndWait { () -> Int in
    order.append(2)
    return 42
}
check(value == 42 && order == [1, 2], "asyncAndWait runs after earlier work and returns its result")
check((try? queue.asyncAndWait { () throws -> Int in throw E() }) == nil, "asyncAndWait rethrows")
let item = DispatchWorkItem { order.append(3) }
queue.asyncAndWait(execute: item)
check(order == [1, 2, 3], "asyncAndWait(execute:) runs the work item before returning")

check(CGRect(x: 1, y: 2, width: 3, height: 4).debugDescription == "(1.0, 2.0, 3.0, 4.0)", "CGRect debugDescription")
check(CGPoint(x: 1, y: 2).debugDescription == "(1.0, 2.0)", "CGPoint debugDescription")
check(CGSize(width: 3, height: 4).debugDescription == "(3.0, 4.0)", "CGSize debugDescription")
check(CGVector(dx: 5, dy: 6).debugDescription == "(5.0, 6.0)", "CGVector debugDescription")

let space = CGColorSpaceCreateDeviceRGB()
let context = CGContext(data: nil, width: 4, height: 4, bitsPerComponent: 8, bytesPerRow: 16, space: space, bitmapInfo: 1)!
context.textPosition = CGPoint(x: 7, y: 8)
check(context.textPosition == CGPoint(x: 7, y: 8), "textPosition round-trips")

// Darling has no Low Data Mode, so no path is constrained.
check(!NWPathMonitor().currentPath.isConstrained, "a path is not constrained")

exit(failures == 0 ? 0 : 1)
