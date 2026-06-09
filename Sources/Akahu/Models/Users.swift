import Foundation

/// An Akahu user.
public struct User: Codable, Equatable {
    public let id: String
    /// The user's email. Requires the `AKAHU` scope.
    public let email: String?
    /// The user's preferred name (from their my.akahu.nz profile).
    public let preferredName: String?
    public let accessGrantedAt: String
    /// Deprecated — use Party data instead.
    public let firstName: String?
    /// Deprecated — use Party data instead.
    public let lastName: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case email
        case preferredName = "preferred_name"
        case accessGrantedAt = "access_granted_at"
        case firstName = "first_name"
        case lastName = "last_name"
    }
}
