import Foundation

#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// The protocol used for Akahu API calls.
public enum AkahuProtocol: String {
    case http
    case https
}

/// Authentication and API endpoint configuration for ``AkahuClient``.
///
/// Mirrors the JS SDK's `AkahuClientConfig`.
public struct AkahuClientConfig {
    /// `appToken` is required to access the Akahu API. Must begin with `app_token_`.
    public var appToken: String
    /// `appSecret` is required for OAuth code exchange and app-specific endpoints.
    public var appSecret: String?
    /// The Akahu API version. Currently only `v1` is supported.
    public var apiVersion: String
    /// The protocol used for Akahu API calls.
    public var `protocol`: AkahuProtocol
    /// The Akahu API hostname.
    public var host: String
    /// The Akahu API port.
    public var port: Int?
    /// Additional headers included in each request.
    public var headers: [String: String]?
    /// Per-request timeout, in seconds. `nil` means no timeout.
    public var timeout: TimeInterval?
    /// The number of times requests are retried on network errors.
    public var retries: Int

    public init(
        appToken: String,
        appSecret: String? = nil,
        apiVersion: String = "v1",
        protocol: AkahuProtocol = .https,
        host: String = "api.akahu.io",
        port: Int? = nil,
        headers: [String: String]? = nil,
        timeout: TimeInterval? = nil,
        retries: Int = 0
    ) {
        self.appToken = appToken
        self.appSecret = appSecret
        self.apiVersion = apiVersion
        self.protocol = `protocol`
        self.host = host
        self.port = port
        self.headers = headers
        self.timeout = timeout
        self.retries = retries
    }
}

/// The AkahuClient provides a simple interface to the Akahu API.
///
/// In the case of an error while making an API request, you can expect to handle
/// one of the following:
/// - ``AkahuErrorResponse`` when an error response is returned from the API
/// - a `URLError` when the request failed before a response was received.
public final class AkahuClient {
    /// The SDK version reported in request headers.
    public static let version = "2.5.1"
    static let sdkHeader = "akahu-sdk-js/\(version)"

    let config: AkahuClientConfig
    private let session: URLSession

    /// Default in-memory cache used for webhook signing keys. Stored on the
    /// client so it persists across `client.webhooks` accesses.
    let defaultWebhookKeyCache = InMemoryWebhookKeyCache()

    var appToken: String { config.appToken }
    var appSecret: String? { config.appSecret }

    /// Create a client from a configuration object.
    ///
    /// - Throws: ``AkahuConfigurationError`` if `appToken` is invalid.
    public init(config: AkahuClientConfig, session: URLSession? = nil) throws {
        guard config.appToken.hasPrefix("app_token_") else {
            throw AkahuConfigurationError(
                "Invalid appToken value: \(config.appToken). " +
                "appToken must be a string beginning with app_token_"
            )
        }
        self.config = config
        if let session = session {
            self.session = session
        } else {
            let configuration = URLSessionConfiguration.default
            if let timeout = config.timeout {
                configuration.timeoutIntervalForRequest = timeout
            }
            self.session = URLSession(configuration: configuration)
        }
    }

    /// Convenience initializer.
    public convenience init(
        appToken: String,
        appSecret: String? = nil,
        session: URLSession? = nil
    ) throws {
        try self.init(config: AkahuClientConfig(appToken: appToken, appSecret: appSecret), session: session)
    }

    // MARK: - Resource accessors

    public var auth: AuthResource { AuthResource(client: self) }
    public var identities: IdentitiesResource { IdentitiesResource(client: self) }
    public var users: UsersResource { UsersResource(client: self) }
    public var connections: ConnectionsResource { ConnectionsResource(client: self) }
    public var categories: CategoriesResource { CategoriesResource(client: self) }
    public var accounts: AccountsResource { AccountsResource(client: self) }
    public var authorisations: AuthorisationsResource { AuthorisationsResource(client: self) }
    public var payments: PaymentsResource { PaymentsResource(client: self) }
    public var transfers: TransfersResource { TransfersResource(client: self) }
    public var transactions: TransactionsResource { TransactionsResource(client: self) }
    public var webhooks: WebhooksResource { WebhooksResource(client: self) }
    public var parties: PartiesResource { PartiesResource(client: self) }

    // MARK: - Request building (internal, individually testable)

    /// Apply the common SDK headers to a request.
    func applyCommonHeaders(_ request: URLRequest) -> URLRequest {
        var req = request
        req.setValue(Self.sdkHeader, forHTTPHeaderField: "X-Akahu-Sdk")
        req.setValue(config.appToken, forHTTPHeaderField: "X-Akahu-Id")
        req.setValue(Self.sdkHeader, forHTTPHeaderField: "User-Agent")
        if let headers = config.headers {
            for (key, value) in headers {
                req.setValue(value, forHTTPHeaderField: key)
            }
        }
        return req
    }

    /// Apply the appropriate authentication to a request.
    ///
    /// Mirrors the JS SDK's `_authorizeRequest`.
    func authorizeRequest(_ request: URLRequest, auth: AuthMethod?) throws -> URLRequest {
        guard let auth = auth else { return request }
        var req = request
        switch auth {
        case .basic:
            guard let appSecret = config.appSecret else {
                throw AkahuConfigurationError(
                    "This resource requires authentication using your Akahu app secret. " +
                    "Include this using the `appSecret` option when initializing the AkahuClient."
                )
            }
            let credentials = "\(config.appToken):\(appSecret)"
            let encoded = Data(credentials.utf8).base64EncodedString()
            req.setValue("Basic \(encoded)", forHTTPHeaderField: "Authorization")
        case let .token(token):
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return req
    }

    /// Add an `Idempotency-Key` header to POST requests.
    ///
    /// Mirrors the JS SDK's `_makeIdempotent`.
    func makeIdempotent(_ request: URLRequest, options: PostRequestOptions) -> URLRequest {
        guard request.httpMethod?.uppercased() == "POST" else { return request }
        var req = request
        req.setValue(options.idempotencyKey ?? UUID().uuidString, forHTTPHeaderField: "Idempotency-Key")
        return req
    }

    func makeURL(path: String, query: [String: String]) throws -> URL {
        var components = URLComponents()
        components.scheme = config.protocol.rawValue
        components.host = config.host
        if let port = config.port { components.port = port }
        components.path = "/\(config.apiVersion)\(path)"
        if !query.isEmpty {
            components.queryItems = query
                .map { URLQueryItem(name: $0.key, value: $0.value) }
                .sorted { $0.name < $1.name }
        }
        guard let url = components.url else {
            throw AkahuConfigurationError("Failed to construct a valid URL for path: \(path)")
        }
        return url
    }

    // MARK: - Request execution

    /// Build, authorize and execute a request, returning the raw response body.
    func perform(
        method: HTTPMethod,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws -> Data {
        var request = URLRequest(url: try makeURL(path: path, query: query))
        request.httpMethod = method.rawValue
        if let body = body {
            request.httpBody = try AkahuJSON.encoder.encode(body)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        request = applyCommonHeaders(request)
        request = try authorizeRequest(request, auth: auth)
        request = makeIdempotent(request, options: options)

        let (data, http) = try await execute(request)

        guard (200..<300).contains(http.statusCode) else {
            throw makeAPIError(data: data, statusCode: http.statusCode)
        }

        // Safety check: some endpoints include an explicit `success: false`.
        if !data.isEmpty,
           let status = try? AkahuJSON.decoder.decode(StatusEnvelope.self, from: data),
           status.success == false {
            throw makeAPIError(data: data, statusCode: http.statusCode)
        }

        return data
    }

    private func makeAPIError(data: Data, statusCode: Int) -> AkahuErrorResponse {
        let body = try? AkahuJSON.decoder.decode([String: AnyCodable].self, from: data)
        let statusText = HTTPURLResponse.localizedString(forStatusCode: statusCode)
        return AkahuErrorResponse(status: statusCode, statusText: statusText, data: body)
    }

    /// Execute a request with retry-on-network-error semantics.
    ///
    /// Mirrors the JS SDK's `axiosRetryOnNetworkError`: only transport errors
    /// (no HTTP response) are retried, up to `config.retries` times, and POST
    /// requests are only retried when an `Idempotency-Key` is present.
    private func execute(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        var attempt = 0
        while true {
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                return (data, http)
            } catch let error as URLError {
                let isPost = request.httpMethod?.uppercased() == "POST"
                let hasIdempotencyKey = request.value(forHTTPHeaderField: "Idempotency-Key") != nil
                let isIdempotent = !isPost || hasIdempotencyKey
                let shouldRetry = isIdempotent
                    && attempt < config.retries
                    && Self.isRetryableURLError(error)
                if shouldRetry {
                    attempt += 1
                    continue
                }
                throw error
            }
        }
    }

    /// URLError codes that should not be retried (permanent / security failures).
    private static let retryDenyList: Set<URLError.Code> = [
        .cannotFindHost,
        .serverCertificateUntrusted,
        .serverCertificateHasBadDate,
        .serverCertificateHasUnknownRoot,
        .serverCertificateNotYetValid,
        .secureConnectionFailed,
        .clientCertificateRejected,
        .clientCertificateRequired,
        .cancelled,
    ]

    private static func isRetryableURLError(_ error: URLError) -> Bool {
        !retryDenyList.contains(error.code)
    }

    // MARK: - Typed response helpers (replace JS dynamic envelope unpacking)

    /// `{ success, item }` → `item`.
    func requestItem<T: Decodable>(
        _ type: T.Type = T.self,
        method: HTTPMethod = .get,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws -> T {
        let data = try await perform(method: method, path: path, query: query, body: body, auth: auth, options: options)
        let envelope = try AkahuJSON.decoder.decode(ItemEnvelope<T>.self, from: data)
        guard let item = envelope.item else {
            throw AkahuConfigurationError("Expected `item` in response from \(path) but found none.")
        }
        return item
    }

    /// `{ success, items }` → `items`.
    func requestItems<T: Decodable>(
        _ type: T.Type = T.self,
        method: HTTPMethod = .get,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws -> [T] {
        let data = try await perform(method: method, path: path, query: query, body: body, auth: auth, options: options)
        let envelope = try AkahuJSON.decoder.decode(ItemsEnvelope<T>.self, from: data)
        return envelope.items ?? []
    }

    /// `{ success, items, cursor }` → `Paginated<T>`.
    func requestPaginated<T: Decodable>(
        _ type: T.Type = T.self,
        path: String,
        query: [String: String] = [:],
        auth: AuthMethod? = nil
    ) async throws -> Paginated<T> {
        let data = try await perform(method: .get, path: path, query: query, auth: auth)
        let envelope = try AkahuJSON.decoder.decode(PaginatedEnvelope<T>.self, from: data)
        return Paginated(items: envelope.items ?? [], cursor: envelope.cursor ?? NextCursor(next: nil))
    }

    /// `{ success, item_id }` (or `item` as a string) → the id string.
    func requestItemId(
        method: HTTPMethod = .post,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws -> String {
        let data = try await perform(method: method, path: path, query: query, body: body, auth: auth, options: options)
        let envelope = try AkahuJSON.decoder.decode(ItemIdEnvelope.self, from: data)
        guard let id = envelope.item?.stringValue ?? envelope.itemId?.stringValue else {
            throw AkahuConfigurationError("Expected `item_id` in response from \(path) but found none.")
        }
        return id
    }

    /// Decode the top-level response payload into `T` (e.g. OAuth `/token`).
    func requestPayload<T: Decodable>(
        _ type: T.Type = T.self,
        method: HTTPMethod = .get,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws -> T {
        let data = try await perform(method: method, path: path, query: query, body: body, auth: auth, options: options)
        return try AkahuJSON.decoder.decode(T.self, from: data)
    }

    /// Perform a request with no return value.
    func requestVoid(
        method: HTTPMethod,
        path: String,
        query: [String: String] = [:],
        body: (any Encodable)? = nil,
        auth: AuthMethod? = nil,
        options: PostRequestOptions = PostRequestOptions()
    ) async throws {
        _ = try await perform(method: method, path: path, query: query, body: body, auth: auth, options: options)
    }
}
