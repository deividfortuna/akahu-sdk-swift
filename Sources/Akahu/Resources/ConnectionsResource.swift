import Foundation

/// Utilities for accessing institution connections.
public struct ConnectionsResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// List all connections that the app has access to.
    public func list() async throws -> [Connection] {
        try await client.requestItems(Connection.self, path: "/connections", auth: .basic)
    }

    /// Get an individual connection by id.
    public func get(connectionId: String) async throws -> Connection {
        try await client.requestItem(Connection.self, path: "/connections/\(connectionId)", auth: .basic)
    }

    /// Refresh all accounts using the given connection for the authenticated user.
    public func refresh(token: String, connectionId: String) async throws {
        try await client.requestVoid(method: .post, path: "/refresh/\(connectionId)", auth: .token(token))
    }
}
