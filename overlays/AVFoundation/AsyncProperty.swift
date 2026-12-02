// AVAsyncProperty: typed keys of the asynchronously loaded properties of AVAsset and AVAssetTrack, and their status.
//
// Provenance. Declarations: Apple's public documentation of AVFoundation's Swift API (AVAnyAsyncProperty,
// AVPartialAsyncProperty, AVAsyncProperty and its Status, AVAsynchronousKeyValueLoading.status(of:)) and the exported
// names macOS 15 applications link. Written for Darling over the Objective-C key-value loading API; no Apple code.
// Behaviour: a property's description is "<class>.<key>", status(of:) maps -statusOfValueForKey:error: (a cancelled
// load fails with NSUserCancelledError) and reads a loaded value with -valueForKey:.

import Foundation
@_exported import CoreMedia
import _AVFoundationOverlayShims

/// Any asynchronously loadable property.
public class AVAnyAsyncProperty: CustomStringConvertible, @unchecked Sendable {
    let ownerName: String
    let propertyKey: String

    init(ownerName: String, key: String) {
        self.ownerName = ownerName
        self.propertyKey = key
    }

    public var description: String { return "\(ownerName).\(propertyKey)" }
}

/// An asynchronously loadable property of `Root`.
public class AVPartialAsyncProperty<Root>: AVAnyAsyncProperty, @unchecked Sendable {
    override public var description: String { return super.description }
}

/// An asynchronously loadable property of `Root` whose value is a `Value`.
public class AVAsyncProperty<Root, Value>: AVPartialAsyncProperty<Root>, @unchecked Sendable {
    let convert: (Any?) -> Value?

    init(ownerName: String, key: String, convert: @escaping (Any?) -> Value?) {
        self.convert = convert
        super.init(ownerName: ownerName, key: key)
    }
}

extension AVAsyncProperty {
    @frozen public enum Status {
        case notYetLoaded
        case loading
        case loaded(Value)
        case failed(NSError)
    }
}

extension AVAsyncProperty.Status: Equatable where Value: Equatable {
    public static func == (lhs: AVAsyncProperty<Root, Value>.Status, rhs: AVAsyncProperty<Root, Value>.Status) -> Bool {
        switch (lhs, rhs) {
        case (.notYetLoaded, .notYetLoaded), (.loading, .loading): return true
        case let (.loaded(a), .loaded(b)): return a == b
        case let (.failed(a), .failed(b)): return a == b
        default: return false
        }
    }
}

extension AVAsyncProperty.Status: Sendable where Value: Sendable {}

extension AVAsyncProperty.Status: CustomStringConvertible {
    public var description: String {
        switch self {
        case .notYetLoaded: return "notYetLoaded"
        case .loading: return "loading"
        case .loaded(let value): return "loaded(\(value))"
        case .failed(let error): return "failed(\(error))"
        }
    }
}

extension AVAsynchronousKeyValueLoading {
    public func status<T>(of property: AVAsyncProperty<Self, T>) -> AVAsyncProperty<Self, T>.Status {
        var error: NSError?
        switch statusOfValue(forKey: property.propertyKey, error: &error) {
        case .unknown:
            return .notYetLoaded
        case .loading:
            return .loading
        case .loaded:
            let raw = (self as AnyObject).value(forKey: property.propertyKey)
            guard let value = property.convert(raw) else {
                return .failed(NSError(domain: NSCocoaErrorDomain, code: NSKeyValueValidationError))
            }
            return .loaded(value)
        case .cancelled:
            return .failed(error ?? NSError(domain: NSCocoaErrorDomain, code: NSUserCancelledError))
        default:
            return .failed(error ?? NSError(domain: NSCocoaErrorDomain, code: NSFileReadUnknownError))
        }
    }
}

extension AVPartialAsyncProperty where Root: AVAsset {
    public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> {
        return AVAsyncProperty(ownerName: "AVAsset", key: "tracks") { $0 as? [AVAssetTrack] ?? [] }
    }
}

extension AVPartialAsyncProperty where Root: AVAssetTrack {
    public static var languageCode: AVAsyncProperty<Root, String?> {
        return AVAsyncProperty(ownerName: "AVAssetTrack", key: "languageCode") { .some($0 as? String) }
    }

    public static var timeRange: AVAsyncProperty<Root, CMTimeRange> {
        return AVAsyncProperty(ownerName: "AVAssetTrack", key: "timeRange") { ($0 as? NSValue)?.cmTimeRangeValue }
    }
}
