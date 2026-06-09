import Foundation

/// Utilities for creating and managing transfers between a user's accounts.
public struct TransfersResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Get a single transfer by id.
    public func get(token: String, transferId: String) async throws -> Transfer {
        try await client.requestItem(Transfer.self, path: "/transfers/\(transferId)", auth: .token(token))
    }

    /// List transfers (defaults server-side to the last 30 days).
    public func list(
        token: String,
        query: TransferQueryParams = TransferQueryParams()
    ) async throws -> [Transfer] {
        try await client.requestItems(Transfer.self, path: "/transfers", query: query.queryItems, auth: .token(token))
    }

    /// Create a transfer between two of a user's connected accounts.
    public func create(
        token: String,
        transfer: TransferCreateParams,
        requestOptions: PostRequestOptions = PostRequestOptions()
    ) async throws -> Transfer {
        try await client.requestItem(
            Transfer.self,
            method: .post,
            path: "/transfers",
            body: transfer,
            auth: .token(token),
            options: requestOptions
        )
    }
}
