import Foundation

/// Base protocol for all errors thrown by the Akahu SDK.
///
/// Mirrors the JS SDK's `AkahuError` base class, which exposes an `isAkahuError`
/// flag that can be used to detect SDK-originated errors.
public protocol AkahuError: Error {
    /// Flag that can be used to detect exceptions thrown by the Akahu SDK.
    var isAkahuError: Bool { get }
    /// Human readable error message.
    var message: String { get }
}

public extension AkahuError {
    var isAkahuError: Bool { true }
}

/// Error type for error responses received from the Akahu API.
///
/// An error response is characterised by a non-2XX status code and/or a body
/// payload that contains `success: false` along with an accompanying error
/// message.
///
/// Mirrors the JS SDK's `AkahuErrorResponse`.
public struct AkahuErrorResponse: AkahuError, LocalizedError, CustomStringConvertible {
    /// The response status code.
    public let status: Int
    /// Human readable error message, resolved from the response body / status.
    public let message: String
    /// The raw response body (decoded as JSON) if one was available.
    public let body: [String: AnyCodable]?

    /// Mapping of OAuth error codes to human readable messages.
    /// Ported verbatim from the JS SDK (`errors.ts`).
    static let oAuthErrorCodeMap: [String: String] = [
        "invalid_request": "Invalid OAuth request.",
        "unauthorized_client": "This application is not authorized to make this request.",
        "unsupported_response_type": "Unsupported OAuth response type.",
        "invalid_scope": "Unknown or invalid scope.",
        "server_error": "Unknown server error.",
        "temporarily_unavailable": "The authorization server is temporarily unavailable.",
        "invalid_grant": "Invalid OAuth request.",
    ]

    /// Construct an error from the constituent parts of an HTTP response.
    ///
    /// The message resolution order matches the JS SDK exactly:
    /// 1. `error_description` (OAuth) if present
    /// 2. else the mapped message for a known OAuth `error` code
    /// 3. else the `message` field from the body
    /// 4. else fall back to the HTTP `statusText`.
    public init(status: Int, statusText: String, data: [String: AnyCodable]?) {
        self.status = status
        self.body = data

        let message = data?["message"]?.stringValue
        let error = data?["error"]?.stringValue
        let errorDescription = data?["error_description"]?.stringValue

        if let errorDescription = errorDescription {
            self.message = errorDescription
        } else if let error = error, let mapped = AkahuErrorResponse.oAuthErrorCodeMap[error] {
            self.message = mapped
        } else {
            self.message = message ?? statusText
        }
    }

    public var errorDescription: String? { message }
    public var description: String { "AkahuErrorResponse(status: \(status), message: \"\(message)\")" }
}

/// Error thrown for client configuration / usage problems (e.g. an invalid
/// `appToken`, or using an endpoint that requires an `appSecret` without one).
public struct AkahuConfigurationError: AkahuError, LocalizedError, CustomStringConvertible {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var errorDescription: String? { message }
    public var description: String { "AkahuConfigurationError(message: \"\(message)\")" }
}

/// Error type for errors that occur during the webhook validation process.
///
/// Mirrors the JS SDK's `AkahuWebhookValidationError`.
public struct AkahuWebhookValidationError: AkahuError, LocalizedError, CustomStringConvertible {
    public let message: String

    public init(_ message: String) {
        self.message = message
    }

    public var errorDescription: String? { message }
    public var description: String { "AkahuWebhookValidationError(message: \"\(message)\")" }
}
