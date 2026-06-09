import Foundation

/// Balance information for an account.
public struct AccountBalance: Codable, Equatable {
    /// ISO 4217 currency code.
    public let currency: String
    /// The current balance of the account.
    public let current: Double
    /// The available balance of the account.
    public let available: Double?
    /// The credit/overdraft limit of the account.
    public let limit: Double?
    /// Whether the account is currently overdrawn.
    public let overdrawn: Bool?
}

/// Interest details for a loan account.
public struct AccountLoanInterest: Codable, Equatable {
    public let rate: Double
    /// `FIXED` or `FLOATING`.
    public let type: String
    public let expiresAt: String?

    enum CodingKeys: String, CodingKey {
        case rate, type
        case expiresAt = "expires_at"
    }
}

/// The term of a loan, in years and/or months.
public struct AccountLoanTerm: Codable, Equatable {
    public let years: Int?
    public let months: Int?
}

/// The repayment schedule of a loan.
public struct AccountLoanRepayment: Codable, Equatable {
    /// `WEEKLY` | `FORTNIGHTLY` | `MONTHLY` | `QUARTERLY` | `BIANNUALLY` | `ANNUALLY`.
    public let frequency: String?
    public let nextDate: String?
    public let nextAmount: Double?

    enum CodingKeys: String, CodingKey {
        case frequency
        case nextDate = "next_date"
        case nextAmount = "next_amount"
    }
}

/// Extended details for loan-type accounts.
public struct AccountLoanDetails: Codable, Equatable {
    /// `HOME` | `PERSONAL` | `BUSINESS` | `UNKNOWN`.
    public let purpose: String
    /// `TABLE` | `REDUCING` | `REVOLVING` | `UNKNOWN`.
    public let type: String
    public let interest: AccountLoanInterest
    public let isInterestOnly: Bool
    public let interestOnlyExpiresAt: String?
    public let term: AccountLoanTerm?
    public let maturesAt: String?
    public let initialPrincipal: Double?
    public let repayment: AccountLoanRepayment?

    enum CodingKeys: String, CodingKey {
        case purpose, type, interest, term, repayment
        case isInterestOnly = "is_interest_only"
        case interestOnlyExpiresAt = "interest_only_expires_at"
        case maturesAt = "matures_at"
        case initialPrincipal = "initial_principal"
    }
}

/// Timestamps recording when various parts of an account were last refreshed.
public struct AccountRefreshState: Codable, Equatable {
    public let balance: String?
    public let meta: String?
    public let transactions: String?
    public let party: String?
}

/// Account metadata. Contains a few well-known fields plus a dynamic bag of any
/// other attributes returned by the API (mirroring the JS `[k: string]: any`).
public struct AccountMeta: Codable, Equatable {
    public var holder: String?
    public var loanDetails: AccountLoanDetails?
    /// Any additional metadata keys not covered by the typed fields above.
    public var extras: [String: AnyCodable]

    private static let knownKeys: Set<String> = ["holder", "loan_details"]

    public init(holder: String? = nil, loanDetails: AccountLoanDetails? = nil, extras: [String: AnyCodable] = [:]) {
        self.holder = holder
        self.loanDetails = loanDetails
        self.extras = extras
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKey.self)
        self.holder = try container.decodeIfPresent(String.self, forKey: DynamicCodingKey("holder"))
        self.loanDetails = try container.decodeIfPresent(AccountLoanDetails.self, forKey: DynamicCodingKey("loan_details"))
        var extras: [String: AnyCodable] = [:]
        for key in container.allKeys where !AccountMeta.knownKeys.contains(key.stringValue) {
            extras[key.stringValue] = try container.decode(AnyCodable.self, forKey: key)
        }
        self.extras = extras
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: DynamicCodingKey.self)
        try container.encodeIfPresent(holder, forKey: DynamicCodingKey("holder"))
        try container.encodeIfPresent(loanDetails, forKey: DynamicCodingKey("loan_details"))
        for (key, value) in extras {
            try container.encode(value, forKey: DynamicCodingKey(key))
        }
    }
}

/// A periodic (time-windowed) limit for a payment consent.
public struct PaymentConsentPeriodicLimit: Codable, Equatable {
    public let amount: Double
    public let frequency: PaymentPeriodFrequency
}

/// Payment consent details attached to an account.
public struct AccountPaymentConsent: Codable, Equatable {
    public let singleLimit: Double
    public let periodicLimit: PaymentConsentPeriodicLimit
    public let payees: [PaymentConsentPayee]

    enum CodingKeys: String, CodingKey {
        case payees
        case singleLimit = "single_limit"
        case periodicLimit = "periodic_limit"
    }
}

/// Summary of the institution connection that an account belongs to.
public struct ConnectionInfo: Codable, Equatable {
    public let id: String
    public let name: String
    public let logo: String
    public let connectionType: ConnectionType

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case name, logo
        case connectionType = "connection_type"
    }
}

/// A bank account that has been connected by a user.
public struct Account: Codable, Equatable {
    public let id: String
    public let migrated: String?
    public let authorisation: String
    public let credentials: String
    public let connection: ConnectionInfo
    public let name: String
    /// `ACTIVE` | `INACTIVE`.
    public let status: String
    public let formattedAccount: String?
    public let type: AccountType
    public let attributes: [AccountAttribute]
    public let balance: AccountBalance?
    public let paymentConsents: [AccountPaymentConsent]?
    public let refreshed: AccountRefreshState?
    public let meta: AccountMeta?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case migrated = "_migrated"
        case authorisation = "_authorisation"
        case credentials = "_credentials"
        case connection, name, status, type, attributes, balance, refreshed, meta
        case formattedAccount = "formatted_account"
        case paymentConsents = "payment_consents"
    }
}
