import Foundation

/// An active webhook subscription.
public struct Webhook: Codable, Equatable {
    public let id: String
    public let type: WebhookType
    public let state: String
    public let url: String
    public let createdAt: String
    public let updatedAt: String
    public let lastCalledAt: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case type, state, url
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case lastCalledAt = "last_called_at"
    }
}

/// Parameters for subscribing to a webhook.
public struct WebhookCreateParams: Codable, Equatable {
    public let webhookType: WebhookType
    /// Optional value to uniquely identify this webhook subscription.
    public let state: String?

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case state
    }

    public init(webhookType: WebhookType, state: String? = nil) {
        self.webhookType = webhookType
        self.state = state
    }
}

// MARK: - Webhook payloads

/// A webhook signalling that a webhook subscription was cancelled.
public struct WebhookCancelledPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
    }
}

/// A TOKEN/DELETE webhook payload.
public struct TokenDeletePayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    /// The id of the deleted user token.
    public let itemId: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
    }
}

/// An ACCOUNT CREATE/DELETE webhook payload.
public struct AccountWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    /// The id of the affected account.
    public let itemId: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
    }
}

/// An ACCOUNT/UPDATE webhook payload.
public struct AccountUpdateWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let updatedFields: [String]

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case updatedFields = "updated_fields"
    }
}

/// An ACCOUNT/MIGRATE webhook payload.
public struct AccountMigrateWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let previousItemId: String
    public let newItemId: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case previousItemId = "previous_item_id"
        case newItemId = "new_item_id"
    }
}

/// A TRANSACTION update webhook payload (DEFAULT_UPDATE / INITIAL_UPDATE).
public struct TransactionUpdateWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    /// The id of the account the transactions belong to.
    public let itemId: String
    public let newTransactions: Int
    public let newTransactionIds: [String]

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case newTransactions = "new_transactions"
        case newTransactionIds = "new_transaction_ids"
    }
}

/// A TRANSACTION/DELETE webhook payload.
public struct TransactionDeleteWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let removedTransactions: [String]

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case removedTransactions = "removed_transactions"
    }
}

/// A TRANSFER/RECEIVED webhook payload.
public struct TransferReceivedWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let receivedAt: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case receivedAt = "received_at"
    }
}

/// A TRANSFER/UPDATE webhook payload.
public struct TransferUpdateWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let status: TransferStatus
    public let statusText: String?

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case status
        case statusText = "status_text"
    }
}

/// A PAYMENT/RECEIVED webhook payload.
public struct PaymentReceivedWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let receivedAt: String

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case receivedAt = "received_at"
    }
}

/// A PAYMENT/UPDATE webhook payload.
public struct PaymentUpdateWebhookPayload: Codable, Equatable {
    public let webhookType: WebhookType
    public let webhookCode: String
    public let state: String
    public let itemId: String
    public let status: TransferStatus
    public let statusText: String?
    public let statusCode: String?

    enum CodingKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
        case state
        case itemId = "item_id"
        case status
        case statusText = "status_text"
        case statusCode = "status_code"
    }
}

/// The deserialized payload of a webhook request. Discriminated on
/// `webhook_type` + `webhook_code` (mirroring the JS `WebhookPayload` union).
public enum WebhookPayload: Codable, Equatable {
    case cancelled(WebhookCancelledPayload)
    case tokenDelete(TokenDeletePayload)
    case accountCreate(AccountWebhookPayload)
    case accountDelete(AccountWebhookPayload)
    case accountUpdate(AccountUpdateWebhookPayload)
    case accountMigrate(AccountMigrateWebhookPayload)
    case transactionUpdate(TransactionUpdateWebhookPayload)
    case transactionDelete(TransactionDeleteWebhookPayload)
    case transferReceived(TransferReceivedWebhookPayload)
    case transferUpdate(TransferUpdateWebhookPayload)
    case paymentReceived(PaymentReceivedWebhookPayload)
    case paymentUpdate(PaymentUpdateWebhookPayload)
    /// Fallback for unrecognised webhook payloads.
    case unknown([String: AnyCodable])

    private enum DiscriminatorKeys: String, CodingKey {
        case webhookType = "webhook_type"
        case webhookCode = "webhook_code"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminatorKeys.self)
        let type = try container.decodeIfPresent(WebhookType.self, forKey: .webhookType)
        let code = try container.decodeIfPresent(String.self, forKey: .webhookCode)

        if code == "WEBHOOK_CANCELLED" {
            self = .cancelled(try WebhookCancelledPayload(from: decoder))
            return
        }

        switch (type, code) {
        case (.token, "DELETE"):
            self = .tokenDelete(try TokenDeletePayload(from: decoder))
        case (.account, "CREATE"):
            self = .accountCreate(try AccountWebhookPayload(from: decoder))
        case (.account, "DELETE"):
            self = .accountDelete(try AccountWebhookPayload(from: decoder))
        case (.account, "UPDATE"):
            self = .accountUpdate(try AccountUpdateWebhookPayload(from: decoder))
        case (.account, "MIGRATE"):
            self = .accountMigrate(try AccountMigrateWebhookPayload(from: decoder))
        case (.transaction, "DEFAULT_UPDATE"), (.transaction, "INITIAL_UPDATE"):
            self = .transactionUpdate(try TransactionUpdateWebhookPayload(from: decoder))
        case (.transaction, "DELETE"):
            self = .transactionDelete(try TransactionDeleteWebhookPayload(from: decoder))
        case (.transfer, "RECEIVED"):
            self = .transferReceived(try TransferReceivedWebhookPayload(from: decoder))
        case (.transfer, "UPDATE"):
            self = .transferUpdate(try TransferUpdateWebhookPayload(from: decoder))
        case (.payment, "RECEIVED"):
            self = .paymentReceived(try PaymentReceivedWebhookPayload(from: decoder))
        case (.payment, "UPDATE"):
            self = .paymentUpdate(try PaymentUpdateWebhookPayload(from: decoder))
        default:
            self = .unknown(try [String: AnyCodable](from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case let .cancelled(value): try value.encode(to: encoder)
        case let .tokenDelete(value): try value.encode(to: encoder)
        case let .accountCreate(value): try value.encode(to: encoder)
        case let .accountDelete(value): try value.encode(to: encoder)
        case let .accountUpdate(value): try value.encode(to: encoder)
        case let .accountMigrate(value): try value.encode(to: encoder)
        case let .transactionUpdate(value): try value.encode(to: encoder)
        case let .transactionDelete(value): try value.encode(to: encoder)
        case let .transferReceived(value): try value.encode(to: encoder)
        case let .transferUpdate(value): try value.encode(to: encoder)
        case let .paymentReceived(value): try value.encode(to: encoder)
        case let .paymentUpdate(value): try value.encode(to: encoder)
        case let .unknown(value): try value.encode(to: encoder)
        }
    }
}

/// A delivered (or attempted) webhook event.
public struct WebhookEvent: Codable, Equatable {
    public let id: String
    public let hook: String
    public let status: WebhookStatus
    public let payload: WebhookPayload
    public let createdAt: String
    public let updatedAt: String
    public let lastFailedAt: String?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case hook = "_hook"
        case status, payload
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case lastFailedAt = "last_failed_at"
    }
}

/// Query parameters for listing webhook events.
public struct WebhookEventQueryParams {
    /// The delivery status to filter by (required).
    public var status: WebhookStatus
    /// Start of the date range (ISO 8601). Defaults server-side to 30 days ago.
    public var start: String?
    /// End of the date range (ISO 8601). Defaults server-side to today.
    public var end: String?

    public init(status: WebhookStatus, start: String? = nil, end: String? = nil) {
        self.status = status
        self.start = start
        self.end = end
    }

    var queryItems: [String: String] {
        var items: [String: String] = ["status": status.rawValue]
        if let start = start { items["start"] = start }
        if let end = end { items["end"] = end }
        return items
    }
}
