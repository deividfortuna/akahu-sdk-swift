import Foundation

/// An OAuth access token returned from a successful authorization code exchange.
public struct AuthorizationToken: Codable, Equatable {
    public let accessToken: String
    /// Always `bearer`.
    public let tokenType: String
    /// Space-separated list of granted scopes.
    public let scope: String

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case scope
    }
}
