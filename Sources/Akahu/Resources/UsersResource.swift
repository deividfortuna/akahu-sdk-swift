import Foundation

/// Utilities for accessing the authenticated user.
public struct UsersResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Get the user associated with the specified `token`.
    public func get(token: String) async throws -> User {
        try await client.requestItem(User.self, path: "/me", auth: .token(token))
    }
}
