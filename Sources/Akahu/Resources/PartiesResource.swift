import Foundation

/// Utilities for accessing party (identity) data for connected accounts.
public struct PartiesResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// List all parties related to the connected accounts for `token`.
    public func list(token: String) async throws -> [Party] {
        try await client.requestItems(Party.self, path: "/parties", auth: .token(token))
    }
}
