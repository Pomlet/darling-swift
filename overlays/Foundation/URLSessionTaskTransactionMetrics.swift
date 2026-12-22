// The typed TLS properties of URLSessionTaskTransactionMetrics, written for Darling: the Objective-C properties
// carry the negotiated values as NSNumber, and these read them as the Security framework's enums.

import Security

@available(macOS 10.15, *)
extension NSURLSessionTaskTransactionMetrics {
    public var negotiatedTLSProtocolVersion: tls_protocol_version_t? {
        (value(forKey: "negotiatedTLSProtocolVersion") as? NSNumber).flatMap { tls_protocol_version_t(rawValue: $0.unsignedShortValue) }
    }

    public var negotiatedTLSCipherSuite: tls_ciphersuite_t? {
        (value(forKey: "negotiatedTLSCipherSuite") as? NSNumber).flatMap { tls_ciphersuite_t(rawValue: $0.unsignedShortValue) }
    }
}
