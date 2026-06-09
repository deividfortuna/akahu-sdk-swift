import Foundation

/// Utilities for managing user authorisations.
public struct AuthorisationsResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Revoke an authorisation, removing access to all associated accounts/data.
    public func revoke(token: String, authorisationId: String) async throws {
        try await client.requestVoid(method: .delete, path: "/authorisations/\(authorisationId)", auth: .token(token))
    }
}
