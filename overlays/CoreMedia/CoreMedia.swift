// CoreMedia's Swift API: CMTime and CMTimeRange arithmetic, comparison and validity, the CMSyncProtocol over clocks and
// timebases, and the CMSampleBuffer accessors.
//
// Provenance. Declarations: Apple's public documentation of CoreMedia's Swift API (CMTime, CMTimeRange, CMClock,
// CMTimebase, CMSyncProtocol, CMSampleBuffer) and the exported names of the Swift 5.2.2 libswiftCoreMedia this library
// replaces. Written for Darling from that API over the C functions of Darling's CoreMedia; no Apple code.
// Behaviour: CMSampleBuffer.sampleTimingInfos() throws an NSError in NSOSStatusErrorDomain carrying the C status.

@_exported import CoreMedia
import Foundation

public func CMTIME_IS_VALID(_ time: CMTime) -> Bool { return time.flags.contains(.valid) }
public func CMTIME_IS_INVALID(_ time: CMTime) -> Bool { return !CMTIME_IS_VALID(time) }
public func CMTIME_IS_POSITIVEINFINITY(_ time: CMTime) -> Bool { return time.isValid && time.flags.contains(.positiveInfinity) }
public func CMTIME_IS_NEGATIVEINFINITY(_ time: CMTime) -> Bool { return time.isValid && time.flags.contains(.negativeInfinity) }
public func CMTIME_IS_INDEFINITE(_ time: CMTime) -> Bool { return time.isValid && time.flags.contains(.indefinite) }
public func CMTIME_IS_NUMERIC(_ time: CMTime) -> Bool {
    return time.flags.intersection([.valid, .impliedValueFlagsMask]) == .valid
}
public func CMTIME_HAS_BEEN_ROUNDED(_ time: CMTime) -> Bool { return time.isNumeric && time.flags.contains(.hasBeenRounded) }

public func CMTIMERANGE_IS_VALID(_ range: CMTimeRange) -> Bool { return range.isValid }
public func CMTIMERANGE_IS_INVALID(_ range: CMTimeRange) -> Bool { return !range.isValid }
public func CMTIMERANGE_IS_INDEFINITE(_ range: CMTimeRange) -> Bool { return range.isIndefinite }
public func CMTIMERANGE_IS_EMPTY(_ range: CMTimeRange) -> Bool { return range.isEmpty }

extension CMTime {
    public init(value: CMTimeValue, timescale: CMTimeScale) {
        self = CMTimeMake(value: value, timescale: timescale)
    }

    public init(seconds: Double, preferredTimescale: CMTimeScale) {
        self = CMTimeMakeWithSeconds(seconds, preferredTimescale: preferredTimescale)
    }

    public var isValid: Bool { return CMTIME_IS_VALID(self) }
    public var isPositiveInfinity: Bool { return CMTIME_IS_POSITIVEINFINITY(self) }
    public var isNegativeInfinity: Bool { return CMTIME_IS_NEGATIVEINFINITY(self) }
    public var isIndefinite: Bool { return CMTIME_IS_INDEFINITE(self) }
    public var isNumeric: Bool { return CMTIME_IS_NUMERIC(self) }
    public var hasBeenRounded: Bool { return CMTIME_HAS_BEEN_ROUNDED(self) }
    public var seconds: Double { return CMTimeGetSeconds(self) }

    public func convertScale(_ newTimescale: Int32, method: CMTimeRoundingMethod) -> CMTime {
        return CMTimeConvertScale(self, timescale: newTimescale, method: method)
    }
}

extension CMTime: Equatable, Comparable {
    public static func + (addend1: CMTime, addend2: CMTime) -> CMTime { return CMTimeAdd(addend1, addend2) }
    public static func - (minuend: CMTime, subtrahend: CMTime) -> CMTime { return CMTimeSubtract(minuend, subtrahend) }
    public static func == (time1: CMTime, time2: CMTime) -> Bool { return CMTimeCompare(time1, time2) == 0 }
    public static func != (time1: CMTime, time2: CMTime) -> Bool { return !(time1 == time2) }
    public static func < (time1: CMTime, time2: CMTime) -> Bool { return CMTimeCompare(time1, time2) < 0 }
    public static func <= (time1: CMTime, time2: CMTime) -> Bool { return CMTimeCompare(time1, time2) <= 0 }
    public static func > (time1: CMTime, time2: CMTime) -> Bool { return CMTimeCompare(time1, time2) > 0 }
    public static func >= (time1: CMTime, time2: CMTime) -> Bool { return CMTimeCompare(time1, time2) >= 0 }
}

extension CMTimeRange {
    public init(start: CMTime, end: CMTime) {
        self = CMTimeRangeFromTimeToTime(start: start, end: end)
    }

    public var isValid: Bool {
        return start.isValid && duration.isValid && duration.epoch == 0 && duration.value >= 0
    }

    public var isIndefinite: Bool { return isValid && (start.isIndefinite || duration.isIndefinite) }
    public var isEmpty: Bool { return isValid && duration == .zero }
    public var end: CMTime { return CMTimeRangeGetEnd(self) }

    public func union(_ otherRange: CMTimeRange) -> CMTimeRange {
        return CMTimeRangeGetUnion(self, otherRange: otherRange)
    }

    public func intersection(_ otherRange: CMTimeRange) -> CMTimeRange {
        return CMTimeRangeGetIntersection(self, otherRange: otherRange)
    }

    public func containsTime(_ time: CMTime) -> Bool {
        return CMTimeRangeContainsTime(self, time: time)
    }

    public func containsTimeRange(_ range: CMTimeRange) -> Bool {
        return CMTimeRangeContainsTimeRange(self, otherRange: range)
    }
}

extension CMTimeRange: Equatable {
    public static func == (range1: CMTimeRange, range2: CMTimeRange) -> Bool { return CMTimeRangeEqual(range1, range2) }
    public static func != (range1: CMTimeRange, range2: CMTimeRange) -> Bool { return !(range1 == range2) }
}

/// A clock or a timebase.
public protocol CMSyncProtocol {
    func rate<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Double
    func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
        -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime)
    func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime
    func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool
    var time: CMTime { get }
}

private func osStatusError(_ status: OSStatus) -> Error {
    return NSError(domain: NSOSStatusErrorDomain, code: Int(status))
}

private func syncRate(_ of: AnyObject, _ relativeTo: AnyObject) -> Double {
    return CMSyncGetRelativeRate(of, relativeTo)
}

private func syncRateAndAnchorTime(_ of: AnyObject, _ relativeTo: AnyObject) throws
    -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
    var rate = 0.0
    var anchorTime = kCMTimeInvalid
    var referenceTime = kCMTimeInvalid
    let status = CMSyncGetRelativeRateAndAnchorTime(of, relativeTo, &rate, &anchorTime, &referenceTime)
    guard status == 0 else { throw osStatusError(status) }
    return (rate, anchorTime, referenceTime)
}

extension CMClock: CMSyncProtocol {
    public static var hostTimeClock: CMClock { return CMClockGetHostTimeClock() }

    public var time: CMTime { return CMClockGetTime(self) }

    public func rate<T: CMSyncProtocol>(relativeTo relativeToClockOrTimebase: T) -> Double {
        return syncRate(self, relativeToClockOrTimebase as AnyObject)
    }

    public func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
        -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
        return try syncRateAndAnchorTime(self, clockOrTimebase as AnyObject)
    }

    public func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime {
        return CMSyncConvertTime(time, self, clockOrTimebase as AnyObject)
    }

    public func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool {
        return CMSyncMightDrift(self, clockOrTimebase as AnyObject)
    }
}

extension CMTimebase: CMSyncProtocol {
    public var time: CMTime { return CMTimebaseGetTime(self) }

    public func rate<T: CMSyncProtocol>(relativeTo relativeToClockOrTimebase: T) -> Double {
        return syncRate(self, relativeToClockOrTimebase as AnyObject)
    }

    public func rateAndAnchorTime<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) throws
        -> (rate: Double, anchorTime: CMTime, referenceTime: CMTime) {
        return try syncRateAndAnchorTime(self, clockOrTimebase as AnyObject)
    }

    public func convertTime<T: CMSyncProtocol>(_ time: CMTime, to clockOrTimebase: T) -> CMTime {
        return CMSyncConvertTime(time, self, clockOrTimebase as AnyObject)
    }

    public func mightDrift<T: CMSyncProtocol>(relativeTo clockOrTimebase: T) -> Bool {
        return CMSyncMightDrift(self, clockOrTimebase as AnyObject)
    }
}

extension CMSampleBuffer {
    public var imageBuffer: CVImageBuffer? { return CMSampleBufferGetImageBuffer(self) }

    public var presentationTimeStamp: CMTime { return CMSampleBufferGetPresentationTimeStamp(self) }

    public func sampleTimingInfos() throws -> [CMSampleTimingInfo] {
        var count: CMItemCount = 0
        var status = CMSampleBufferGetSampleTimingInfoArray(self, 0, nil, &count)
        guard status == 0 else { throw osStatusError(status) }
        var infos = [CMSampleTimingInfo](repeating: CMSampleTimingInfo(), count: count)
        status = CMSampleBufferGetSampleTimingInfoArray(self, count, &infos, &count)
        guard status == 0 else { throw osStatusError(status) }
        return infos
    }
}
