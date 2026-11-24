// FileHandle.read(upToCount:) as the macOS 10.15 SDK declares it, over Darling's
// -[NSFileHandle readDataUpToLength:error:]. Darling's SDK does not rename NSFileHandle to FileHandle.

@_exported import Foundation // Clang module

@available(macOS 10.15, iOS 13.0, tvOS 13.0, watchOS 6.0, *)
extension NSFileHandle {
    /// Reads up to `count` bytes, or returns nil at end of file.
    public func read(upToCount count: Int) throws -> Data? {
        let data = try readDataUp(toLength: count)
        return data.isEmpty ? nil : data
    }
}
