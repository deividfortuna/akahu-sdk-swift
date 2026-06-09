import Foundation

/// Utilities for managing, retrieving, and validating webhooks.
public struct WebhooksResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Get active webhooks for the user associated with `token`.
    public func list(token: String) async throws -> [Webhook] {
        try await client.requestItems(Webhook.self, path: "/webhooks", auth: .token(token))
    }

    /// Subscribe to a webhook.
    ///
    /// - Returns: The newly created webhook id.
    public func subscribe(
        token: String,
        webhook: WebhookCreateParams,
        requestOptions: PostRequestOptions = PostRequestOptions()
    ) async throws -> String {
        try await client.requestItemId(
            method: .post,
            path: "/webhooks",
            body: webhook,
            auth: .token(token),
            options: requestOptions
        )
    }

    /// Unsubscribe from a previously created webhook.
    public func unsubscribe(token: String, webhookId: String) async throws {
        try await client.requestVoid(
            method: .delete, path: "/webhooks/\(webhookId)", auth: .token(token))
    }

    /// List webhook events with the specified status in the given date range
    /// (defaults server-side to the last 30 days).
    public func listEvents(query: WebhookEventQueryParams) async throws -> [WebhookEvent] {
        try await client.requestItems(
            WebhookEvent.self, path: "/webhook-events", query: query.queryItems, auth: .basic)
    }

    /// Get a webhook signing public-key by id.
    public func getPublicKey(keyId: Int) async throws -> String {
        try await client.requestItem(String.self, path: "/keys/\(keyId)", auth: .basic)
    }

    /// Get a webhook signing public-key by id (string form).
    public func getPublicKey(keyId: String) async throws -> String {
        try await client.requestItem(String.self, path: "/keys/\(keyId)", auth: .basic)
    }

    /// Validate a webhook request payload.
    ///
    /// Fetches (and caches) the signing public key, verifies the signature using
    /// RSASSA-PKCS1-v1_5 with SHA-256, and returns the deserialized payload.
    ///
    /// - Throws: ``AkahuWebhookValidationError`` if validation fails due to an
    ///   invalid signature or an expired signing key; ``AkahuErrorResponse`` if
    ///   the signing key cannot be fetched from the Akahu API.
    public func validateWebhook(
        keyId: Int,
        signature: String,
        body: String,
        cache: WebhookSigningKeyCache? = nil,
        cacheKey: String = "akahu__webhook_key",
        maxAgeMs: Double = 24 * 60 * 60 * 1000
    ) async throws -> WebhookPayload {
        let config = WebhookCacheConfig(
            cache: cache ?? client.defaultWebhookKeyCache,
            key: cacheKey,
            maxAgeMs: maxAgeMs
        )

        let publicKey = try await resolvePublicKey(keyId: keyId, config: config)

        let isValid = try RSAVerifier.verify(
            body: body,
            base64Signature: signature,
            publicKeyPEM: publicKey
        )

        if !isValid {
            throw AkahuWebhookValidationError("Webhook signature verification failed.")
        }

        guard let data = body.data(using: .utf8) else {
            throw AkahuWebhookValidationError("Webhook request body is not valid UTF-8.")
        }
        return try AkahuJSON.decoder.decode(WebhookPayload.self, from: data)
    }

    // MARK: - Private key resolution

    /// Resolve the public key for `keyId` from cache (if valid) or the API.
    ///
    /// If a cached key has a newer id than requested, the requested key is
    /// considered superseded and an error is thrown.
    private func resolvePublicKey(keyId: Int, config: WebhookCacheConfig) async throws -> String {
        if let cached = await cachedKeyData(config: config) {
            if keyId == cached.id {
                return cached.key
            }
            if keyId < cached.id {
                throw AkahuWebhookValidationError(
                    "Webhook signing key (id: \(keyId)) has expired. Unable to validate webhook."
                )
            }
            // keyId > cached.id: the cached key is stale — fall through to API.
        }

        let key = try await getPublicKey(keyId: keyId)
        let fresh = CachedKeyData(id: keyId, key: key, lastRefreshed: Self.isoNow())
        if let encoded = try? AkahuJSON.encoder.encode(fresh),
            let string = String(data: encoded, encoding: .utf8)
        {
            await config.cache.set(config.key, value: string)
        }
        return key
    }

    /// Look up the current cached key, ignoring entries older than `maxAgeMs`.
    private func cachedKeyData(config: WebhookCacheConfig) async -> CachedKeyData? {
        guard
            let raw = await config.cache.get(config.key),
            let data = raw.data(using: .utf8),
            let keyData = try? AkahuJSON.decoder.decode(CachedKeyData.self, from: data),
            let refreshed = Self.parseISO(keyData.lastRefreshed)
        else {
            return nil
        }

        let ageMs = Date().timeIntervalSince1970 * 1000 - refreshed.timeIntervalSince1970 * 1000
        return ageMs < config.maxAgeMs ? keyData : nil
    }

    // MARK: - ISO 8601 helpers

    private static func isoNow() -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: Date())
    }

    private static func parseISO(_ string: String) -> Date? {
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: string) { return date }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: string)
    }
}
