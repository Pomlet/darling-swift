// The generic NSItemProvider loaders the macOS SDK's Foundation overlay declares, over
// -canLoadObjectOfClass: and -loadObjectOfClass:completionHandler:.

@available(macOS 10.13, iOS 11.0, *)
extension NSItemProvider {
    public func canLoadObject<T: _ObjectiveCBridgeable>(ofClass: T.Type) -> Bool
        where T._ObjectiveCType: NSItemProviderReading {
        canLoadObject(ofClass: T._ObjectiveCType.self)
    }

    public func loadObject<T: _ObjectiveCBridgeable>(ofClass: T.Type,
                                                     completionHandler: @escaping (T?, Error?) -> Void) -> Progress
        where T._ObjectiveCType: NSItemProviderReading {
        loadObject(ofClass: T._ObjectiveCType.self) { object, error in
            completionHandler(object.flatMap { ($0 as? T._ObjectiveCType).map(T._unconditionallyBridgeFromObjectiveC) }, error)
        }
    }
}
