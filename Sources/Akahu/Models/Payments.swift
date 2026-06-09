import Foundation

/// An approved payee for a payment consent.
public struct PaymentConsentPayee: Codable, Equatable {
    /// The name of the payee account holder.
    public let name: String
    /// The BECS-formatted account number of the payee.
    public let accountNumber: String

    enum CodingKeys: String, CodingKey {
        case name
        case accountNumber = "account_number"
    }

    public init(name: String, accountNumber: String) {
        self.name = name
        self.accountNumber = accountNumber
    }
}

/// The destination (payee) of a payment.
public struct PaymentDestination: Codable, Equatable {
    public let name: String
    public let accountNumber: String

    enum CodingKeys: String, CodingKey {
        case name
        case accountNumber = "account_number"
    }

    public init(name: String, accountNumber: String) {
        self.name = name
        self.accountNumber = accountNumber
    }
}

/// Source-side metadata for a payment.
public struct PaymentMetaSource: Codable, Equatable {
    public let code: String?
    public let reference: String?

    public init(code: String? = nil, reference: String? = nil) {
        self.code = code
        self.reference = reference
    }
}

/// Destination-side metadata for a payment.
public struct PaymentMetaDestination: Codable, Equatable {
    public let particulars: String?
    public let code: String?
    public let reference: String?

    public init(particulars: String? = nil, code: String? = nil, reference: String? = nil) {
        self.particulars = particulars
        self.code = code
        self.reference = reference
    }
}

/// Metadata attached to a payment.
public struct PaymentMeta: Codable, Equatable {
    public let source: PaymentMetaSource
    public let destination: PaymentMetaDestination
}

/// A single entry in a payment's status timeline.
public struct PaymentTimelineEntry: Codable, Equatable {
    public let status: PaymentStatus
    public let time: String
    public let eta: String?
}

/// A payment from a connected account to an external bank account.
public struct Payment: Codable, Equatable {
    public let id: String
    public let from: String
    public let to: PaymentDestination
    public let amount: Double
    public let meta: PaymentMeta
    public let sid: String
    public let status: PaymentStatus
    public let statusCode: PaymentStatusCode?
    public let statusText: String?
    /// `BANK` | `USER`.
    public let approvalType: String?
    public let final: Bool
    public let timeline: [PaymentTimelineEntry]
    public let createdAt: String
    public let updatedAt: String
    public let receivedAt: String?
    public let timeoutAt: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case from, to, amount, meta, sid, status, final, timeline
        case statusCode = "status_code"
        case statusText = "status_text"
        case approvalType = "approval_type"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case receivedAt = "received_at"
        case timeoutAt = "timeout_at"
    }
}

/// Metadata for creating a payment.
public struct PaymentCreateMeta: Codable, Equatable {
    public let source: PaymentMetaSource?
    public let destination: PaymentMetaDestination?

    public init(source: PaymentMetaSource? = nil, destination: PaymentMetaDestination? = nil) {
        self.source = source
        self.destination = destination
    }
}

/// Parameters for creating a payment to an external bank account.
public struct PaymentCreateParams: Codable, Equatable {
    /// The source account id (`acc_...`).
    public let from: String
    /// The amount to pay (max 2 decimal places).
    public let amount: Double
    /// The payee.
    public let to: PaymentDestination
    public let meta: PaymentCreateMeta?

    public init(from: String, amount: Double, to: PaymentDestination, meta: PaymentCreateMeta? = nil) {
        self.from = from
        self.amount = amount
        self.to = to
        self.meta = meta
    }
}

/// Metadata for creating an IRD payment.
public struct IrdPaymentMeta: Codable, Equatable {
    /// The IRD/GST number.
    public let taxNumber: String
    /// The 3-character IRD tax type code.
    public let taxType: String
    /// The tax period (ISO 8601 date). Required for most tax types.
    public let taxPeriod: String?

    enum CodingKeys: String, CodingKey {
        case taxNumber = "tax_number"
        case taxType = "tax_type"
        case taxPeriod = "tax_period"
    }

    public init(taxNumber: String, taxType: String, taxPeriod: String? = nil) {
        self.taxNumber = taxNumber
        self.taxType = taxType
        self.taxPeriod = taxPeriod
    }
}

/// Parameters for creating a payment to the Inland Revenue Department.
public struct IrdPaymentCreateParams: Codable, Equatable {
    /// The source account id (`acc_...`).
    public let from: String
    /// The amount to pay (max 2 decimal places).
    public let amount: Double
    public let meta: IrdPaymentMeta

    public init(from: String, amount: Double, meta: IrdPaymentMeta) {
        self.from = from
        self.amount = amount
        self.meta = meta
    }
}

/// Query parameters for listing payments.
public struct PaymentQueryParams {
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
