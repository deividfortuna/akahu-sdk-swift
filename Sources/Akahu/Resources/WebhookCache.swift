import Foundation

/// Setter/getter interface to enable external/shared caching of webhook signing
/// keys. Accessors are async to support both in-memory and remote caches.
///
/// Mirrors the JS SDK's `WebhookSigningKeyCache`.
public protocol WebhookSigningKeyCache: Sendable {
    func get(_ key: String) async -> String?
    func set(_ key: String, value: String) async
}

/// Configuration for caching of webhook signing keys.
///
/// Mirrors the JS SDK's `WebhookCacheConfig`.
public struct WebhookCacheConfig {
    public var cache: WebhookSigningKeyCache
    public var key: String
    public var maxAgeMs: Double

    public init(cache: WebhookSigningKeyCache, key: String, maxAgeMs: Double) {
        self.cache = cache
        self.key = key
        self.maxAgeMs = maxAgeMs
    }
}

/// Default in-memory cache for webhook signing keys.
public actor InMemoryWebhookKeyCache: WebhookSigningKeyCache {
    private var storage: [String: String] = [:]

    public init() {}

    public func get(_ key: String) async -> String? {
        storage[key]
    }

    public func set(_ key: String, value: String) async {
        storage[key] = value
    }
}

/// The serialized cache entry for a webhook signing key.
struct CachedKeyData: Codable, Equatable {
    let id: Int
    let key: String
    let lastRefreshed: String
}
