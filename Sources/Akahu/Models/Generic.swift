import Foundation

/// The cursor pointing to the next page of results in a paginated response.
///
/// If there are no further results available, `next` will be `nil`.
/// Mirrors the inline `{ next: string | null }` shape in the JS SDK.
public struct NextCursor: Codable, Equatable {
    /// Cursor pointing to the next page of results, or `nil` if this is the last page.
    public let next: String?

    public init(next: String?) {
        self.next = next
    }
}

/// A "page" of results returned by paginated API endpoints.
///
/// Each page contains an array of zero-or-more returned objects under `items`.
/// Even if `items` is empty there may still be further pages available, so it is
/// important to always check `cursor.next`.
///
/// Mirrors the JS SDK's `Paginated<T>`.
public struct Paginated<T: Decodable>: Decodable {
    /// The items in this page of results.
    public let items: [T]
    /// The cursor for fetching the next page of results.
    public let cursor: NextCursor

    public init(items: [T], cursor: NextCursor) {
        self.items = items
        self.cursor = cursor
    }
}

extension Paginated: Equatable where T: Equatable {}
