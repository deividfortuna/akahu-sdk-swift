import Foundation

/// HTTP methods used by the Akahu API.
enum HTTPMethod: String {
    case get = "GET"
    case post = "POST"
    case put = "PUT"
    case delete = "DELETE"
}

/// Internal flag to switch between API authentication methods.
///
/// Mirrors the JS SDK's `AuthMethod` union (`{ basic: true } | { token: string }`).
enum AuthMethod {
    /// HTTP Basic auth using the app token + app secret. Used for "app" endpoints.
    case basic
    /// Bearer token auth using a user token. Used for user-specific endpoints.
    case token(String)
}

/// Additional options for a POST request.
///
/// Mirrors the JS SDK's `PostRequestOptions`.
public struct PostRequestOptions {
    /// Specifying this key allows you to safely retry POST requests without the
    /// risk of taking the same action twice. Defaults to an auto-generated UUID.
    public var idempotencyKey: String?

    public init(idempotencyKey: String? = nil) {
        self.idempotencyKey = idempotencyKey
    }
}

// MARK: - Response envelopes

/// Minimal envelope used to read the API `success` flag.
struct StatusEnvelope: Decodable {
    let success: Bool?
}

/// Envelope for single-item responses: `{ success, item }`.
struct ItemEnvelope<T: Decodable>: Decodable {
    let success: Bool?
    let item: T?
}

/// Envelope for list responses: `{ success, items }`.
struct ItemsEnvelope<T: Decodable>: Decodable {
    let success: Bool?
    let items: [T]?
}

/// Envelope for paginated responses: `{ success, items, cursor }`.
struct PaginatedEnvelope<T: Decodable>: Decodable {
    let success: Bool?
    let items: [T]?
    let cursor: NextCursor?
}

/// Envelope for id responses: `{ success, item_id }` (or `item` as a string).
/// Mirrors the JS unpacking order `payload.item ?? payload.item_id`.
struct ItemIdEnvelope: Decodable {
    let success: Bool?
    let item: AnyCodable?
    let itemId: AnyCodable?

    enum CodingKeys: String, CodingKey {
        case success
        case item
        case itemId = "item_id"
    }
}

// MARK: - URL building

/// Build a URL from constituent components.
///
/// Ported from the JS SDK's `buildUrl` (`utils.ts`). Produces a URL of the form
/// `protocol://host[:port]/path[?query]`. Query values are encoded using
/// `application/x-www-form-urlencoded` rules (spaces become `+`), matching the
/// JS SDK's use of `URLSearchParams`. Insertion order of `query` is preserved.
func buildURL(
    protocol scheme: String,
    host: String,
    port: Int? = nil,
    path: String = "",
    query: [(String, String)] = []
) -> String {
    let portPart = port.map { ":\($0)" } ?? ""
    let queryString = query.isEmpty
        ? ""
        : "?" + query.map { "\(formURLEncode($0.0))=\(formURLEncode($0.1))" }.joined(separator: "&")
    return "\(scheme)://\(host)\(portPart)/\(path)\(queryString)"
}

/// Percent-encode a string using `application/x-www-form-urlencoded` rules to
/// match JavaScript's `URLSearchParams.toString()` behaviour.
private func formURLEncode(_ value: String) -> String {
    // URLSearchParams leaves these unescaped: A-Z a-z 0-9 * - . _
    // Spaces become "+"; everything else is percent-encoded (UTF-8 bytes).
    var allowed = CharacterSet()
    allowed.insert(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789*-._")
    let encoded = value
        .addingPercentEncoding(withAllowedCharacters: allowed) ?? value
    // Encode spaces as '+' (spaces are not in the allowed set above so they were
    // already turned into %20 — convert those to '+').
    return encoded.replacingOccurrences(of: "%20", with: "+")
}
