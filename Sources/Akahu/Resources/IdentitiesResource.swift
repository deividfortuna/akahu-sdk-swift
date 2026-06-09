import Foundation

/// Utilities for requesting identity verification using OAuth2.
public struct IdentitiesResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Build the Identity OAuth Authorization URL.
    ///
    /// Delegates to ``AuthResource/buildAuthorizationUrl(redirectUri:redirectMode:responseType:scope:email:connection:state:protocol:host:port:path:)``
    /// with a default scope of `ONEOFF`.
    public func buildAuthorizationUrl(
        redirectUri: String,
        responseType: String = "code",
        scope: String = "ONEOFF",
        state: String? = nil,
        `protocol`: AkahuProtocol = .https,
        host: String = "oauth.akahu.nz",
        port: Int? = nil,
        path: String = ""
    ) -> String {
        client.auth.buildAuthorizationUrl(
            redirectUri: redirectUri,
            responseType: responseType,
            scope: scope,
            state: state,
            protocol: `protocol`,
            host: host,
            port: port,
            path: path
        )
    }

    /// Retrieve an identity result using the code/id returned after a successful
    /// OAuth identity verification flow.
    public func get(code: String) async throws -> IdentityResult {
        try await client.requestItem(IdentityResult.self, path: "/identity/\(code)", auth: .basic)
    }

    /// (**BETA**) Verify the user's name against an identity result.
    public func verifyName(code: String, query: IdentityVerifyNameQuery) async throws -> IdentityVerifyNameResult {
        try await client.requestItem(
            IdentityVerifyNameResult.self,
            method: .post,
            path: "/identity/\(code)/verify/name",
            body: query,
            auth: .basic
        )
    }
}
