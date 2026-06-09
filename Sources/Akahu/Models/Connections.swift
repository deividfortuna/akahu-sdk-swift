import Foundation

/// An institution connection that the app has access to.
public struct Connection: Codable, Equatable {
    public let id: String
    /// The id of the equivalent classic connection, if any.
    public let classic: String?
    /// The institution name.
    public let name: String
    /// A URL to the institution's logo.
    public let logo: String
    public let connectionType: ConnectionType
    public let newConnectionsEnabled: Bool
    public let mode: ConnectionMigrationMode?
    /// ISO 8601 date.
    public let deadline: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case classic = "_classic"
        case name, logo, mode, deadline
        case connectionType = "connection_type"
        case newConnectionsEnabled = "new_connections_enabled"
    }
}
