import XCTest

@testable import Akahu

/// Port of the JS SDK's `__tests__/webhooks.ts`.
final class WebhookValidationTests: XCTestCase {
    private var client: AkahuClient!
    private var privKey: String!
    private var pubKey: String!
    private let testKeyId = 2

    private let body =
        #"{"webhook_type":"TOKEN","webhook_code":"DELETE","state":"","item_id":"user_token_1234"}"#
    private var signature: String!

    private let expectedPayload: WebhookPayload = .tokenDelete(
        TokenDeletePayload(
            webhookType: .token, webhookCode: "DELETE", state: "", itemId: "user_token_1234")
    )

    private let keysPath = "/v1/keys/2"

    override func setUp() {
        super.setUp()
        MockURLProtocol.reset()
        privKey = TestSupport.fixtureString("test_webhook_rsa")
        pubKey = TestSupport.fixtureString("test_webhook_rsa.pub")
        signature = TestSupport.sign(body, privateKeyPEM: privKey)
        client = TestSupport.mockClient()

        // Mock the API response with the public key.
        let pub = pubKey!
        let keysResponse = try! JSONSerialization.data(withJSONObject: [
            "success": true, "item": pub,
        ])
        MockURLProtocol.requestHandler = { request in
            if request.path == "/v1/keys/\(self.testKeyId)" {
                return (200, keysResponse)
            }
            return (404, Data(#"{"success":false}"#.utf8))
        }
    }

    private func iso(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    private func cachedJSON(id: Int, key: String, lastRefreshed: String) -> String {
        let data = try! JSONEncoder().encode(
            CachedKeyData(id: id, key: key, lastRefreshed: lastRefreshed))
        return String(data: data, encoding: .utf8)!
    }

    func testReturnsDeserializedPayloadForValidRequest() async throws {
        let result = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body)
        XCTAssertEqual(result, expectedPayload)
    }

    func testThrowsForInvalidSignature() async {
        let badSignature = TestSupport.sign("abcd", privateKeyPEM: privKey)
        do {
            _ = try await client.webhooks.validateWebhook(
                keyId: testKeyId, signature: badSignature, body: body)
            XCTFail("Expected validation to throw")
        } catch let error as AkahuWebhookValidationError {
            XCTAssertTrue(error.message.contains("Webhook signature verification failed."))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testCachesUsingDefaultCache() async throws {
        // Cache is initially empty.
        let initial = await client.defaultWebhookKeyCache.get("akahu__webhook_key")
        XCTAssertNil(initial)

        _ = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body)

        // The public key was retrieved from the API.
        XCTAssertEqual(MockURLProtocol.requests(path: keysPath).count, 1)

        // Cache is populated with key data.
        let raw = await client.defaultWebhookKeyCache.get("akahu__webhook_key")
        let cached = try XCTUnwrap(
            raw.flatMap { try? JSONDecoder().decode(CachedKeyData.self, from: Data($0.utf8)) })
        XCTAssertEqual(cached.id, testKeyId)
        XCTAssertEqual(cached.key, pubKey)

        // Second validation should hit the cache, not the API.
        _ = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body)
        XCTAssertEqual(MockURLProtocol.requests(path: keysPath).count, 1)
    }

    func testCachesUsingConfiguredCache() async throws {
        let cache = RecordingKeyCache()

        _ = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body,
            cache: cache, cacheKey: "customCacheKey"
        )

        XCTAssertEqual(MockURLProtocol.requests(path: keysPath).count, 1)

        let cached = try XCTUnwrap(
            cache.stored.flatMap {
                try? JSONDecoder().decode(CachedKeyData.self, from: Data($0.utf8))
            })
        XCTAssertEqual(cached.id, testKeyId)
        XCTAssertEqual(cached.key, pubKey)
        XCTAssertEqual(cache.getKeys, ["customCacheKey"])
        XCTAssertEqual(cache.setCalls.count, 1)
        XCTAssertEqual(cache.setCalls.first?.0, "customCacheKey")

        // Second validation: served from cache, no extra API call or set.
        _ = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body,
            cache: cache, cacheKey: "customCacheKey"
        )
        XCTAssertEqual(MockURLProtocol.requests(path: keysPath).count, 1)
        XCTAssertEqual(cache.getKeys, ["customCacheKey", "customCacheKey"])
        XCTAssertEqual(cache.setCalls.count, 1)
    }

    func testThrowsIfRequestedKeyIdOlderThanCached() async {
        let cache = RecordingKeyCache(
            initial: cachedJSON(id: 3, key: "abc", lastRefreshed: iso(Date())))
        do {
            _ = try await client.webhooks.validateWebhook(
                keyId: testKeyId, signature: signature, body: body, cache: cache
            )
            XCTFail("Expected validation to throw")
        } catch let error as AkahuWebhookValidationError {
            XCTAssertTrue(error.message.contains("Webhook signing key (id: 2) has expired"))
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testIgnoresCachedKeysOlderThanMaxAge() async throws {
        let maxAgeMs: Double = 1000 * 60 * 60  // 1 hour
        let justExpired = iso(Date(timeIntervalSinceNow: -(maxAgeMs + 1) / 1000))
        let cache = RecordingKeyCache(
            initial: cachedJSON(id: 2, key: "test", lastRefreshed: justExpired))

        _ = try await client.webhooks.validateWebhook(
            keyId: testKeyId, signature: signature, body: body,
            cache: cache, maxAgeMs: maxAgeMs
        )

        // Cache was consulted but the stale entry was rejected and refetched.
        XCTAssertFalse(cache.getKeys.isEmpty)
        XCTAssertEqual(MockURLProtocol.requests(path: keysPath).count, 1)

        let cached = try XCTUnwrap(
            cache.stored.flatMap {
                try? JSONDecoder().decode(CachedKeyData.self, from: Data($0.utf8))
            })
        XCTAssertEqual(cached.id, testKeyId)
        XCTAssertEqual(cached.key, pubKey)
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let refreshed = try XCTUnwrap(formatter.date(from: cached.lastRefreshed))
        XCTAssertLessThan(abs(refreshed.timeIntervalSinceNow), 5)
    }
}
