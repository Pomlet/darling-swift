// FileHandle.read(upToCount:), seekToEnd() and write(contentsOf:) as the macOS SDK declares them, over Darling's
// -[NSFileHandle readDataUpToLength:error:], -seekToEndReturningOffset:error: and -writeData:error:. Darling's SDK
// does not rename NSFileHandle to FileHandle.

@_exported import Foundation // Clang module

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension NSFileHandle {
    /// Reads up to `count` bytes, or returns nil at end of file.
    public func read(upToCount count: Int) throws -> Data? {
        let data = try readDataUp(toLength: count)
        return data.isEmpty ? nil : data
    }
}

@available(macOS 10.15.4, iOS 13.4, watchOS 6.2, tvOS 13.4, *)
extension NSFileHandle {
    /// Moves to the end of the file and returns the new offset.
    @discardableResult
    public func seekToEnd() throws -> UInt64 {
        var offset: UInt64 = 0
        try seek(toEndReturningOffset: &offset)
        return offset
    }
}

@available(macOS 10.15.4, iOS 13.4, watchOS 6.2, tvOS 13.4, *)
extension NSFileHandle {
    /// Writes the bytes at the current offset, throwing the error -writeData:error: reports.
    public func write<T: DataProtocol>(contentsOf data: T) throws {
        // -writeData: takes the plain name write(_:), so the importer gives the throwing method an `error: ()` label.
        try write(Data(data), error: ())
    }
}
