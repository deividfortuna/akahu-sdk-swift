import Foundation

/// Utilities for accessing transaction categories.
public struct CategoriesResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// List all categories that the app has access to.
    public func list() async throws -> [Category] {
        try await client.requestItems(Category.self, path: "/categories", auth: .basic)
    }

    /// Get an individual category by id.
    public func get(categoryId: String) async throws -> Category {
        try await client.requestItem(Category.self, path: "/categories/\(categoryId)", auth: .basic)
    }
}
