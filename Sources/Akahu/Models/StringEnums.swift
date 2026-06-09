import Foundation

/// A string-backed enum that decodes unknown values into an `.unknown(String)`
/// case instead of throwing. This matches the JS SDK, where these types are
/// erased at runtime and unexpected server values flow through unchanged. The
/// original raw value is preserved so encoding round-trips correctly.
public protocol AkahuStringEnum: Codable, Equatable {
    var rawValue: String { get }
    init(rawValue: String)
}

public extension AkahuStringEnum {
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.init(rawValue: try container.decode(String.self))
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }
}

/// The type of an account.
public enum AccountType: AkahuStringEnum {
    case checking, savings, creditCard, loan, kiwisaver, investment
    case termDeposit, foreign, tax, rewards, wallet
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "CHECKING": self = .checking
        case "SAVINGS": self = .savings
        case "CREDITCARD": self = .creditCard
        case "LOAN": self = .loan
        case "KIWISAVER": self = .kiwisaver
        case "INVESTMENT": self = .investment
        case "TERMDEPOSIT": self = .termDeposit
        case "FOREIGN": self = .foreign
        case "TAX": self = .tax
        case "REWARDS": self = .rewards
        case "WALLET": self = .wallet
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .checking: return "CHECKING"
        case .savings: return "SAVINGS"
        case .creditCard: return "CREDITCARD"
        case .loan: return "LOAN"
        case .kiwisaver: return "KIWISAVER"
        case .investment: return "INVESTMENT"
        case .termDeposit: return "TERMDEPOSIT"
        case .foreign: return "FOREIGN"
        case .tax: return "TAX"
        case .rewards: return "REWARDS"
        case .wallet: return "WALLET"
        case let .unknown(value): return value
        }
    }
}

/// Capabilities/attributes of an account.
public enum AccountAttribute: AkahuStringEnum {
    case paymentTo, paymentFrom, transferTo, transferFrom, transactions
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "PAYMENT_TO": self = .paymentTo
        case "PAYMENT_FROM": self = .paymentFrom
        case "TRANSFER_TO": self = .transferTo
        case "TRANSFER_FROM": self = .transferFrom
        case "TRANSACTIONS": self = .transactions
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .paymentTo: return "PAYMENT_TO"
        case .paymentFrom: return "PAYMENT_FROM"
        case .transferTo: return "TRANSFER_TO"
        case .transferFrom: return "TRANSFER_FROM"
        case .transactions: return "TRANSACTIONS"
        case let .unknown(value): return value
        }
    }
}

/// The type of a transaction.
public enum TransactionType: AkahuStringEnum {
    case credit, debit, payment, transfer, standingOrder, eftpos, interest
    case fee, creditCard, tax, directDebit, directCredit, atm, loan
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "CREDIT": self = .credit
        case "DEBIT": self = .debit
        case "PAYMENT": self = .payment
        case "TRANSFER": self = .transfer
        case "STANDING ORDER": self = .standingOrder
        case "EFTPOS": self = .eftpos
        case "INTEREST": self = .interest
        case "FEE": self = .fee
        case "CREDIT CARD": self = .creditCard
        case "TAX": self = .tax
        case "DIRECT DEBIT": self = .directDebit
        case "DIRECT CREDIT": self = .directCredit
        case "ATM": self = .atm
        case "LOAN": self = .loan
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .credit: return "CREDIT"
        case .debit: return "DEBIT"
        case .payment: return "PAYMENT"
        case .transfer: return "TRANSFER"
        case .standingOrder: return "STANDING ORDER"
        case .eftpos: return "EFTPOS"
        case .interest: return "INTEREST"
        case .fee: return "FEE"
        case .creditCard: return "CREDIT CARD"
        case .tax: return "TAX"
        case .directDebit: return "DIRECT DEBIT"
        case .directCredit: return "DIRECT CREDIT"
        case .atm: return "ATM"
        case .loan: return "LOAN"
        case let .unknown(value): return value
        }
    }
}

/// The status of a payment.
public enum PaymentStatus: AkahuStringEnum {
    case ready, pendingApproval, paused, sent, declined, error, cancelled
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "READY": self = .ready
        case "PENDING_APPROVAL": self = .pendingApproval
        case "PAUSED": self = .paused
        case "SENT": self = .sent
        case "DECLINED": self = .declined
        case "ERROR": self = .error
        case "CANCELLED": self = .cancelled
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .ready: return "READY"
        case .pendingApproval: return "PENDING_APPROVAL"
        case .paused: return "PAUSED"
        case .sent: return "SENT"
        case .declined: return "DECLINED"
        case .error: return "ERROR"
        case .cancelled: return "CANCELLED"
        case let .unknown(value): return value
        }
    }
}

/// A status code giving more detail about a payment's status.
public enum PaymentStatusCode: AkahuStringEnum {
    case internalError, bankError, unavailable, invalidAccount, insufficientFunds
    case singleLimitExceeded, dailyLimitExceeded, akahuLimitExceeded, mfaUnsupported
    case multisigUnsupported, authenticationFailed, mfaFailed, afterHours
    case userCancelled, appCancelled, akahuCancelled
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "INTERNAL_ERROR": self = .internalError
        case "BANK_ERROR": self = .bankError
        case "UNAVAILABLE": self = .unavailable
        case "INVALID_ACCOUNT": self = .invalidAccount
        case "INSUFFICIENT_FUNDS": self = .insufficientFunds
        case "SINGLE_LIMIT_EXCEEDED": self = .singleLimitExceeded
        case "DAILY_LIMIT_EXCEEDED": self = .dailyLimitExceeded
        case "AKAHU_LIMIT_EXCEEDED": self = .akahuLimitExceeded
        case "MFA_UNSUPPORTED": self = .mfaUnsupported
        case "MULTISIG_UNSUPPORTED": self = .multisigUnsupported
        case "AUTHENTICATION_FAILED": self = .authenticationFailed
        case "MFA_FAILED": self = .mfaFailed
        case "AFTER_HOURS": self = .afterHours
        case "USER_CANCELLED": self = .userCancelled
        case "APP_CANCELLED": self = .appCancelled
        case "AKAHU_CANCELLED": self = .akahuCancelled
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .internalError: return "INTERNAL_ERROR"
        case .bankError: return "BANK_ERROR"
        case .unavailable: return "UNAVAILABLE"
        case .invalidAccount: return "INVALID_ACCOUNT"
        case .insufficientFunds: return "INSUFFICIENT_FUNDS"
        case .singleLimitExceeded: return "SINGLE_LIMIT_EXCEEDED"
        case .dailyLimitExceeded: return "DAILY_LIMIT_EXCEEDED"
        case .akahuLimitExceeded: return "AKAHU_LIMIT_EXCEEDED"
        case .mfaUnsupported: return "MFA_UNSUPPORTED"
        case .multisigUnsupported: return "MULTISIG_UNSUPPORTED"
        case .authenticationFailed: return "AUTHENTICATION_FAILED"
        case .mfaFailed: return "MFA_FAILED"
        case .afterHours: return "AFTER_HOURS"
        case .userCancelled: return "USER_CANCELLED"
        case .appCancelled: return "APP_CANCELLED"
        case .akahuCancelled: return "AKAHU_CANCELLED"
        case let .unknown(value): return value
        }
    }
}

/// Frequency for a periodic payment consent limit.
public enum PaymentPeriodFrequency: AkahuStringEnum {
    case daily, weekly, fortnightly, monthly, annually
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "DAILY": self = .daily
        case "WEEKLY": self = .weekly
        case "FORTNIGHTLY": self = .fortnightly
        case "MONTHLY": self = .monthly
        case "ANNUALLY": self = .annually
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .daily: return "DAILY"
        case .weekly: return "WEEKLY"
        case .fortnightly: return "FORTNIGHTLY"
        case .monthly: return "MONTHLY"
        case .annually: return "ANNUALLY"
        case let .unknown(value): return value
        }
    }
}

/// The status of a transfer.
public enum TransferStatus: AkahuStringEnum {
    case ready, pendingApproval, sent, declined, error, paused, cancelled
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "READY": self = .ready
        case "PENDING_APPROVAL": self = .pendingApproval
        case "SENT": self = .sent
        case "DECLINED": self = .declined
        case "ERROR": self = .error
        case "PAUSED": self = .paused
        case "CANCELLED": self = .cancelled
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .ready: return "READY"
        case .pendingApproval: return "PENDING_APPROVAL"
        case .sent: return "SENT"
        case .declined: return "DECLINED"
        case .error: return "ERROR"
        case .paused: return "PAUSED"
        case .cancelled: return "CANCELLED"
        case let .unknown(value): return value
        }
    }
}

/// The type of event a webhook subscribes to / reports.
public enum WebhookType: AkahuStringEnum {
    case token, account, transaction, transfer, payment
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "TOKEN": self = .token
        case "ACCOUNT": self = .account
        case "TRANSACTION": self = .transaction
        case "TRANSFER": self = .transfer
        case "PAYMENT": self = .payment
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .token: return "TOKEN"
        case .account: return "ACCOUNT"
        case .transaction: return "TRANSACTION"
        case .transfer: return "TRANSFER"
        case .payment: return "PAYMENT"
        case let .unknown(value): return value
        }
    }
}

/// The delivery status of a webhook event.
public enum WebhookStatus: AkahuStringEnum {
    case sent, failed, retry
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "SENT": self = .sent
        case "FAILED": self = .failed
        case "RETRY": self = .retry
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .sent: return "SENT"
        case .failed: return "FAILED"
        case .retry: return "RETRY"
        case let .unknown(value): return value
        }
    }
}

/// The type of an institution connection.
public enum ConnectionType: AkahuStringEnum {
    case classic, official
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "classic": self = .classic
        case "official": self = .official
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .classic: return "classic"
        case .official: return "official"
        case let .unknown(value): return value
        }
    }
}

/// The migration mode of a connection.
public enum ConnectionMigrationMode: AkahuStringEnum {
    case strict, migration, sideBySide, developer
    case unknown(String)

    public init(rawValue: String) {
        switch rawValue {
        case "strict": self = .strict
        case "migration": self = .migration
        case "side_by_side": self = .sideBySide
        case "developer": self = .developer
        default: self = .unknown(rawValue)
        }
    }

    public var rawValue: String {
        switch self {
        case .strict: return "strict"
        case .migration: return "migration"
        case .sideBySide: return "side_by_side"
        case .developer: return "developer"
        case let .unknown(value): return value
        }
    }
}
