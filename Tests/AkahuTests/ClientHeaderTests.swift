import XCTest
@testable import Akahu

/// Port of the JS SDK's `__tests__/client.ts`.
final class ClientHeaderTests: XCTestCase {
    private var client: AkahuClient!
    private let dummyURL = URL(string: "https://api.akahu.io/v1/test")!

    override func setUpWithError() throws {
        client = try AkahuClient(config: AkahuClientConfig(appToken: "app_token_123", appSecret: "hunter2"))
    }

    // MARK: - authorizeRequest()

    func testAuthorizeRequestDoesNothingWhenNoAuthSpecified() throws {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "POST"
        request.setValue("1", forHTTPHeaderField: "DNT")

        let result = try client.authorizeRequest(request, auth: nil)

        XCTAssertNil(result.value(forHTTPHeaderField: "Authorization"))
        XCTAssertEqual(result, request)
    }

    func testAuthorizeRequestAddsTokenHeader() throws {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "POST"
        request.setValue("1", forHTTPHeaderField: "DNT")

        let result = try client.authorizeRequest(request, auth: .token("user_token_123"))

        XCTAssertEqual(result.value(forHTTPHeaderField: "Authorization"), "Bearer user_token_123")
        // Other config untouched
        XCTAssertEqual(result.value(forHTTPHeaderField: "DNT"), "1")
        XCTAssertEqual(result.httpMethod, "POST")
    }

    func testAuthorizeRequestAddsBasicAuth() throws {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "POST"
        request.setValue("1", forHTTPHeaderField: "DNT")

        let result = try client.authorizeRequest(request, auth: .basic)

        let expected = "Basic " + Data("app_token_123:hunter2".utf8).base64EncodedString()
        XCTAssertEqual(result.value(forHTTPHeaderField: "Authorization"), expected)
        XCTAssertEqual(result.value(forHTTPHeaderField: "DNT"), "1")
    }

    func testBasicAuthThrowsWithoutAppSecret() throws {
        let noSecret = try AkahuClient(config: AkahuClientConfig(appToken: "app_token_123"))
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "GET"
        XCTAssertThrowsError(try noSecret.authorizeRequest(request, auth: .basic)) { error in
            XCTAssertTrue(error is AkahuConfigurationError)
        }
    }

    // MARK: - makeIdempotent()

    func testMakeIdempotentAddsKeyToPost() {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "POST"
        request.setValue("1", forHTTPHeaderField: "DNT")

        let result = client.makeIdempotent(request, options: PostRequestOptions())

        XCTAssertNotNil(result.value(forHTTPHeaderField: "Idempotency-Key"))
        XCTAssertFalse(result.value(forHTTPHeaderField: "Idempotency-Key")!.isEmpty)
        XCTAssertEqual(result.value(forHTTPHeaderField: "DNT"), "1")
    }

    func testMakeIdempotentUsesProvidedKey() {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "POST"

        let result = client.makeIdempotent(request, options: PostRequestOptions(idempotencyKey: "my-idempotency-key"))

        XCTAssertEqual(result.value(forHTTPHeaderField: "Idempotency-Key"), "my-idempotency-key")
    }

    func testMakeIdempotentDoesNotAddKeyToNonPost() {
        var request = URLRequest(url: dummyURL)
        request.httpMethod = "GET"
        request.setValue("1", forHTTPHeaderField: "DNT")

        let result = client.makeIdempotent(request, options: PostRequestOptions())

        XCTAssertNil(result.value(forHTTPHeaderField: "Idempotency-Key"))
        XCTAssertEqual(result.value(forHTTPHeaderField: "DNT"), "1")
    }

    // MARK: - constructor validation

    func testInvalidAppTokenThrows() {
        XCTAssertThrowsError(try AkahuClient(config: AkahuClientConfig(appToken: "not_valid"))) { error in
            XCTAssertTrue(error is AkahuConfigurationError)
        }
    }
}
