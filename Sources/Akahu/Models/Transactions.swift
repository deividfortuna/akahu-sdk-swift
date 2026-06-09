import Foundation

/// Foreign currency conversion details for a transaction.
public struct CurrencyConversion: Codable, Equatable {
    public let rate: Double
    public let amount: Double
    public let currency: String
}

/// Merchant enrichment data for a transaction.
public struct TransactionMerchant: Codable, Equatable {
    public let id: String
    public let name: String
    public let website: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, website
    }
}

/// Category enrichment data for a transaction.
public struct TransactionCategory: Codable, Equatable {
    public let id: String
    public let name: String
    public let groups: [String: CategoryGroup]

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, groups
    }
}

/// Additional enrichment metadata for a transaction.
public struct TransactionMeta: Codable, Equatable {
    public let particulars: String?
    public let code: String?
    public let reference: String?
    public let otherAccount: String?
    public let conversion: CurrencyConversion?
    public let logo: String?
    public let cardSuffix: String?

    enum CodingKeys: String, CodingKey {
        case particulars, code, reference, conversion, logo
        case otherAccount = "other_account"
        case cardSuffix = "card_suffix"
    }
}

/// A transaction belonging to a connected account.
///
/// Combines the JS `RawTransaction | EnrichedTransaction` union: the enrichment
/// fields (`merchant`, `category`, `meta`) are optional and present only on
/// enriched transactions.
public struct Transaction: Codable, Equatable {
    public let id: String
    public let user: String
    public let account: String
    public let connection: String
    public let migrated: String?
    public let migratedAccount: String?
    public let createdAt: String
    public let updatedAt: String
    public let date: String
    public let hash: String
    public let description: String
    public let amount: Double
    public let balance: Double?
    public let type: TransactionType
    // Enrichment (present on enriched transactions only)
    public let merchant: TransactionMerchant?
    public let category: TransactionCategory?
    public let meta: TransactionMeta?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case user = "_user"
        case account = "_account"
        case connection = "_connection"
        case migrated = "_migrated"
        case migratedAccount = "_migrated_account"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case date, hash, description, amount, balance, type, merchant, category, meta
    }
}

/// A pending transaction belonging to a connected account.
///
/// Combines the JS `RawPendingTransaction | EnrichedPendingTransaction` union.
public struct PendingTransaction: Codable, Equatable {
    public let user: String
    public let account: String
    public let connection: String
    public let updatedAt: String
    public let date: String
    public let description: String
    public let amount: Double
    public let type: TransactionType
    // Enrichment (present on enriched pending transactions only)
    public let meta: TransactionMeta?

    enum CodingKeys: String, CodingKey {
        case user = "_user"
        case account = "_account"
        case connection = "_connection"
        case updatedAt = "updated_at"
        case date, description, amount, type, meta
    }
}

/// Query parameters for listing transactions.
public struct TransactionQueryParams {
    /// Start of the date range (ISO 8601). Defaults server-side to 30 days ago.
    public var start: String?
    /// End of the date range (ISO 8601). Defaults server-side to today.
    public var end: String?
    /// Pagination cursor (the `next` value from a previous page).
    public var cursor: String?

    public init(start: String? = nil, end: String? = nil, cursor: String? = nil) {
        self.start = start
        self.end = end
        self.cursor = cursor
    }

    var queryItems: [String: String] {
        var items: [String: String] = [:]
        if let start = start { items["start"] = start }
        if let end = end { items["end"] = end }
        if let cursor = cursor { items["cursor"] = cursor }
        return items
    }
}
