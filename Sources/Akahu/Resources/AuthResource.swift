import Foundation

/// Utilities for authorizing users using OAuth2.
public struct AuthResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Build the OAuth Authorization URL.
    ///
    /// - Parameters:
    ///   - redirectUri: Where to redirect the user once they accept/reject the
    ///     request. Must match one of your app's Redirect URIs.
    ///   - redirectMode: Pass `deep_link` if the redirect activates a native
    ///     mobile app via universal/app link.
    public func buildAuthorizationUrl(
        redirectUri: String,
        redirectMode: String? = nil,
        responseType: String = "code",
        scope: String = "ENDURING_CONSENT",
        email: String? = nil,
        connection: String? = nil,
        state: String? = nil,
        `protocol`: AkahuProtocol = .https,
        host: String = "oauth.akahu.nz",
        port: Int? = nil,
        path: String = ""
    ) -> String {
        // Construct query params in the same order as the JS SDK.
        var query: [(String, String)] = [
            ("response_type", responseType),
            ("redirect_uri", redirectUri),
            ("scope", scope),
            ("client_id", client.appToken),
        ]
        if let email = email { query.append(("email", email)) }
        if let connection = connection { query.append(("connection", connection)) }
        if let state = state { query.append(("state", state)) }
        if let redirectMode = redirectMode { query.append(("redirect_mode", redirectMode)) }

        return buildURL(
            protocol: `protocol`.rawValue,
            host: host,
            port: port,
            path: path,
            query: query
        )
    }

    /// Exchange an OAuth authorization code for an access token.
    public func exchange(
        code: String,
        redirectUri: String,
        grantType: String = "authorization_code"
    ) async throws -> AuthorizationToken {
        guard let clientSecret = client.appSecret else {
            throw AkahuConfigurationError(
                "An appSecret is required to exchange an OAuth authorization code. " +
                "Include this using the `appSecret` option when initializing the AkahuClient."
            )
        }
        let body: [String: String] = [
            "code": code,
            "redirect_uri": redirectUri,
            "grant_type": grantType,
            "client_id": client.appToken,
            "client_secret": clientSecret,
        ]
        return try await client.requestPayload(
            AuthorizationToken.self,
            method: .post,
            path: "/token",
            body: body
        )
    }

    /// Revoke the specified user auth token.
    public func revoke(token: String) async throws {
        try await client.requestVoid(method: .delete, path: "/token", auth: .token(token))
    }
}
