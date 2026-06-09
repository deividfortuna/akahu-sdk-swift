import Foundation

/// A single entry in a transfer's status timeline.
public struct TransferTimelineEntry: Codable, Equatable {
    public let status: TransferStatus
    public let time: String
}

/// A transfer between two of a user's own connected accounts.
public struct Transfer: Codable, Equatable {
    public let id: String
    public let from: String
    public let to: String
    public let amount: Double
    public let sid: String
    public let status: TransferStatus
    public let statusText: String?
    public let final: Bool
    public let timeline: [TransferTimelineEntry]
    public let createdAt: String
    public let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case from, to, amount, sid, status, final, timeline
        case statusText = "status_text"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
    }
}

/// Parameters for creating a transfer between two of a user's accounts.
public struct TransferCreateParams: Codable, Equatable {
    /// The source account id (`acc_...`).
    public let from: String
    /// The destination account id (`acc_...`).
    public let to: String
    /// The amount to transfer (max 2 decimal places).
    public let amount: Double

    public init(from: String, to: String, amount: Double) {
        self.from = from
        self.to = to
        self.amount = amount
    }
}

/// Query parameters for listing transfers.
public struct TransferQueryParams {
    /// Start of the date range (ISO 8601). Defaults server-side to 30 days ago.
    public var start: String?
    /// End of the date range (ISO 8601). Defaults server-side to today.
    public var end: String?

    public init(start: String? = nil, end: String? = nil) {
        self.start = start
        self.end = end
    }

    var queryItems: [String: String] {
        var items: [String: String] = [:]
        if let start = start { items["start"] = start }
        if let end = end { items["end"] = end }
        return items
    }
}
