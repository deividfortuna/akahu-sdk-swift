import Foundation
import XCTest
#if canImport(Security)
import Security
#endif
@testable import Akahu

enum TestSupport {
    /// URL of a fixture file copied into the test bundle's `Fixtures` directory.
    static func fixtureURL(_ name: String) -> URL {
        guard let resourceURL = Bundle.module.resourceURL else {
            fatalError("Test bundle has no resource URL")
        }
        return resourceURL.appendingPathComponent("Fixtures/\(name)")
    }

    static func fixtureString(_ name: String) -> String {
        try! String(contentsOf: fixtureURL(name), encoding: .utf8)
    }

    /// Build an AkahuClient whose URLSession is backed by `MockURLProtocol`.
    static func mockClient(
        appToken: String = "app_token_123",
        appSecret: String? = "hunter2"
    ) -> AkahuClient {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let config = AkahuClientConfig(appToken: appToken, appSecret: appSecret)
        return try! AkahuClient(config: config, session: session)
    }

    #if canImport(Security)
    /// Sign a payload string with a PKCS#1 RSA private key PEM, returning a
    /// base64 signature — the Swift equivalent of Node's
    /// `createSign("sha256").update(payload).sign(privKey, "base64")`.
    static func sign(_ payload: String, privateKeyPEM: String) -> String {
        let base64 = privateKeyPEM
            .split(whereSeparator: \.isNewline)
            .filter { !$0.hasPrefix("-----") }
            .joined()
        let der = Data(base64Encoded: base64, options: [.ignoreUnknownCharacters])!
        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPrivate,
        ]
        var error: Unmanaged<CFError>?
        let key = SecKeyCreateWithData(der as CFData, attributes as CFDictionary, &error)!
        let signature = SecKeyCreateSignature(
            key,
            .rsaSignatureMessagePKCS1v15SHA256,
            Data(payload.utf8) as CFData,
            &error
        )!
        return (signature as Data).base64EncodedString()
    }
    #endif
}

/// A webhook key cache that records its get/set calls, for cache-behaviour tests.
final class RecordingKeyCache: WebhookSigningKeyCache, @unchecked Sendable {
    private let lock = NSLock()
    private(set) var stored: String?
    private(set) var getKeys: [String] = []
    private(set) var setCalls: [(String, String)] = []

    init(initial: String? = nil) {
        self.stored = initial
    }

    func get(_ key: String) async -> String? {
        lock.lock(); defer { lock.unlock() }
        getKeys.append(key)
        return stored
    }

    func set(_ key: String, value: String) async {
        lock.lock(); defer { lock.unlock() }
        setCalls.append((key, value))
        stored = value
    }
}
