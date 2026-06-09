import Foundation

/// A category grouping (e.g. a personal-finance group a category belongs to).
public struct CategoryGroup: Codable, Equatable {
    public let id: String
    public let name: String

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name
    }
}

/// A transaction category.
public struct Category: Codable, Equatable {
    public let id: String
    public let name: String
    /// Groupings that this category belongs to, keyed by grouping scheme.
    public let groups: [String: CategoryGroup]

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, groups
    }
}
