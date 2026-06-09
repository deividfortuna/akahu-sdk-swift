import XCTest
@testable import Akahu

/// JSON round-trip tests for the models, including discriminated unions, the
/// dynamic account metadata, spaced-value enums and the unknown-enum fallback.
final class ModelCodableTests: XCTestCase {
    private let decoder = JSONDecoder()
    private let encoder = JSONEncoder()

    /// Decode, re-encode, decode again and assert stability.
    @discardableResult
    private func roundTrip<T: Codable & Equatable>(_ type: T.Type, _ json: String) throws -> T {
        let value = try decoder.decode(T.self, from: Data(json.utf8))
        let reencoded = try encoder.encode(value)
        let again = try decoder.decode(T.self, from: reencoded)
        XCTAssertEqual(value, again)
        return value
    }

    func testAccountWithBalanceLoanAndMeta() throws {
        let json = """
        {
          "_id": "acc_1", "_authorisation": "auth_1", "_credentials": "cred_1",
          "connection": {"_id": "conn_1", "name": "Bank", "logo": "https://logo", "connection_type": "official"},
          "name": "Home Loan", "status": "ACTIVE", "type": "LOAN", "attributes": ["TRANSACTIONS", "PAYMENT_FROM"],
          "balance": {"currency": "NZD", "current": -250000.0, "available": 0.0, "overdrawn": false},
          "meta": {
            "holder": "Jane Doe",
            "loan_details": {
              "purpose": "HOME", "type": "TABLE",
              "interest": {"rate": 6.5, "type": "FIXED", "expires_at": "2025-01-01T00:00:00.000Z"},
              "is_interest_only": false,
              "repayment": {"frequency": "MONTHLY", "next_amount": 1200.0}
            },
            "custom_field": "passthrough"
          }
        }
        """
        let account = try roundTrip(Account.self, json)
        XCTAssertEqual(account.type, .loan)
        XCTAssertEqual(account.attributes, [.transactions, .paymentFrom])
        XCTAssertEqual(account.balance?.current, -250000.0)
        XCTAssertEqual(account.meta?.holder, "Jane Doe")
        XCTAssertEqual(account.meta?.loanDetails?.purpose, "HOME")
        XCTAssertEqual(account.meta?.loanDetails?.interest.rate, 6.5)
        XCTAssertEqual(account.meta?.extras["custom_field"], .string("passthrough"))
    }

    func testEnrichedTransaction() throws {
        let json = """
        {
          "_id": "trans_1", "_user": "u", "_account": "a", "_connection": "c",
          "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
          "date": "2024-01-01T00:00:00.000Z", "hash": "h", "description": "Coffee", "amount": -5.5, "type": "EFTPOS",
          "merchant": {"_id": "merchant_1", "name": "Cafe", "website": "https://cafe"},
          "category": {"_id": "cat_1", "name": "Cafes", "groups": {"personal_finance": {"_id": "g1", "name": "Food"}}},
          "meta": {"particulars": "p", "card_suffix": "1234", "conversion": {"rate": 1.6, "amount": -3.4, "currency": "USD"}}
        }
        """
        let transaction = try roundTrip(Transaction.self, json)
        XCTAssertEqual(transaction.type, .eftpos)
        XCTAssertEqual(transaction.merchant?.name, "Cafe")
        XCTAssertEqual(transaction.category?.groups["personal_finance"]?.name, "Food")
        XCTAssertEqual(transaction.meta?.cardSuffix, "1234")
        XCTAssertEqual(transaction.meta?.conversion?.currency, "USD")
    }

    func testRawTransactionWithoutEnrichment() throws {
        let json = """
        {
          "_id": "trans_2", "_user": "u", "_account": "a", "_connection": "c",
          "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
          "date": "2024-01-01T00:00:00.000Z", "hash": "h", "description": "Salary", "amount": 1000.0, "type": "DIRECT CREDIT"
        }
        """
        let transaction = try roundTrip(Transaction.self, json)
        XCTAssertEqual(transaction.type, .directCredit) // spaced value
        XCTAssertNil(transaction.merchant)
    }

    func testSpacedAndUnknownTransactionTypes() throws {
        XCTAssertEqual(try decoder.decode(TransactionType.self, from: Data("\"CREDIT CARD\"".utf8)), .creditCard)
        XCTAssertEqual(try decoder.decode(TransactionType.self, from: Data("\"STANDING ORDER\"".utf8)), .standingOrder)
        let unknown = try decoder.decode(TransactionType.self, from: Data("\"BRAND_NEW_TYPE\"".utf8))
        XCTAssertEqual(unknown, .unknown("BRAND_NEW_TYPE"))
        // Unknown values round-trip with their original raw value preserved.
        let reencoded = try encoder.encode(unknown)
        XCTAssertEqual(String(data: reencoded, encoding: .utf8), "\"BRAND_NEW_TYPE\"")
    }

    func testPayment() throws {
        let json = """
        {
          "_id": "payment_1", "from": "acc_1", "to": {"name": "John", "account_number": "12-1234-1234567-12"},
          "amount": 10.0, "meta": {"source": {"code": "c"}, "destination": {"reference": "r"}}, "sid": "sid_1",
          "status": "DECLINED", "status_code": "INSUFFICIENT_FUNDS", "approval_type": "USER", "final": true,
          "timeline": [{"status": "READY", "time": "2024-01-01T00:00:00.000Z"}, {"status": "DECLINED", "time": "2024-01-01T00:01:00.000Z"}],
          "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:01:00.000Z"
        }
        """
        let payment = try roundTrip(Payment.self, json)
        XCTAssertEqual(payment.status, .declined)
        XCTAssertEqual(payment.statusCode, .insufficientFunds)
        XCTAssertEqual(payment.timeline.count, 2)
        XCTAssertEqual(payment.meta.destination.reference, "r")
    }

    func testTransfer() throws {
        let json = """
        {
          "_id": "transfer_1", "from": "acc_1", "to": "acc_2", "amount": 5.0, "sid": "s",
          "status": "SENT", "final": true,
          "timeline": [{"status": "SENT", "time": "2024-01-01T00:00:00.000Z"}],
          "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z"
        }
        """
        let transfer = try roundTrip(Transfer.self, json)
        XCTAssertEqual(transfer.status, .sent)
    }

    func testConnectionWithMigrationMode() throws {
        let json = """
        {"_id": "conn_1", "name": "Bank", "logo": "https://logo", "connection_type": "classic",
         "new_connections_enabled": false, "mode": "side_by_side", "deadline": "2025-01-01"}
        """
        let connection = try roundTrip(Connection.self, json)
        XCTAssertEqual(connection.connectionType, .classic)
        XCTAssertEqual(connection.mode, .sideBySide)
    }

    func testParty() throws {
        let json = """
        {
          "_id": "party_1", "_authorisation": "auth_1", "_connection": "conn_1", "_user": "user_1", "type": "INDIVIDUAL",
          "name": {"value": "Jane Doe"}, "dob": {"value": "1990-01-01"}, "tax_number": {"value": "123-456-789"},
          "phone_numbers": [{"subtype": "MOBILE", "verified": true, "value": "+64211234567"}],
          "email_addresses": [{"subtype": "PRIMARY", "verified": false, "value": "jane@example.com"}],
          "addresses": [{
            "subtype": "RESIDENTIAL", "value": "1 Queen St", "formatted": "1 Queen Street, Auckland",
            "components": {"street": "1 Queen St", "suburb": "CBD", "city": "Auckland", "region": "Auckland", "postal_code": "1010", "country": "New Zealand"},
            "google_maps_place_id": "place_1"
          }]
        }
        """
        let party = try roundTrip(Party.self, json)
        XCTAssertEqual(party.name?.value, "Jane Doe")
        XCTAssertEqual(party.phoneNumbers?.first?.subtype, "MOBILE")
        XCTAssertEqual(party.addresses?.first?.components.postalCode, "1010")
    }

    func testWebhookPayloadVariants() throws {
        let token = try roundTrip(WebhookPayload.self, #"{"webhook_type":"TOKEN","webhook_code":"DELETE","state":"","item_id":"ut_1"}"#)
        if case let .tokenDelete(payload) = token { XCTAssertEqual(payload.itemId, "ut_1") } else { XCTFail("expected tokenDelete") }

        let accountUpdate = try roundTrip(WebhookPayload.self, #"{"webhook_type":"ACCOUNT","webhook_code":"UPDATE","state":"s","item_id":"acc_1","updated_fields":["balance"]}"#)
        if case let .accountUpdate(payload) = accountUpdate { XCTAssertEqual(payload.updatedFields, ["balance"]) } else { XCTFail("expected accountUpdate") }

        let accountMigrate = try roundTrip(WebhookPayload.self, #"{"webhook_type":"ACCOUNT","webhook_code":"MIGRATE","state":"","previous_item_id":"acc_1","new_item_id":"acc_2"}"#)
        if case let .accountMigrate(payload) = accountMigrate { XCTAssertEqual(payload.newItemId, "acc_2") } else { XCTFail("expected accountMigrate") }

        let txUpdate = try roundTrip(WebhookPayload.self, #"{"webhook_type":"TRANSACTION","webhook_code":"INITIAL_UPDATE","state":"","item_id":"acc_1","new_transactions":3,"new_transaction_ids":["t1","t2","t3"]}"#)
        if case let .transactionUpdate(payload) = txUpdate { XCTAssertEqual(payload.newTransactions, 3) } else { XCTFail("expected transactionUpdate") }

        let paymentUpdate = try roundTrip(WebhookPayload.self, #"{"webhook_type":"PAYMENT","webhook_code":"UPDATE","state":"","item_id":"p1","status":"SENT","status_code":"OK"}"#)
        if case let .paymentUpdate(payload) = paymentUpdate { XCTAssertEqual(payload.status, .sent) } else { XCTFail("expected paymentUpdate") }

        let cancelled = try roundTrip(WebhookPayload.self, #"{"webhook_type":"PAYMENT","webhook_code":"WEBHOOK_CANCELLED","state":"s"}"#)
        if case let .cancelled(payload) = cancelled { XCTAssertEqual(payload.webhookType, .payment) } else { XCTFail("expected cancelled") }

        let unknown = try roundTrip(WebhookPayload.self, #"{"webhook_type":"SOMETHING","webhook_code":"NEW"}"#)
        if case .unknown = unknown {} else { XCTFail("expected unknown") }
    }

    func testWebhookEvent() throws {
        let json = #"""
        {"_id":"event_1","_hook":"hook_1","status":"RETRY",
         "payload":{"webhook_type":"TRANSFER","webhook_code":"RECEIVED","state":"","item_id":"tr_1","received_at":"2024-01-01T00:00:00.000Z"},
         "created_at":"2024-01-01T00:00:00.000Z","updated_at":"2024-01-01T00:00:00.000Z","last_failed_at":"2024-01-01T00:00:00.000Z"}
        """#
        let event = try roundTrip(WebhookEvent.self, json)
        XCTAssertEqual(event.status, .retry)
        if case let .transferReceived(payload) = event.payload {
            XCTAssertEqual(payload.itemId, "tr_1")
        } else {
            XCTFail("expected transferReceived")
        }
    }

    func testIdentityVerifyNameResultUnion() throws {
        let json = """
        {
          "sources": [
            {
              "type": "HOLDER_NAME", "match_result": "MATCH",
              "meta": {"name": "Jane Doe", "holder": "J DOE", "account_number": "12-1234-1234567-12", "bank": "Bank"},
              "verification": {"given_name": true, "given_initial": true, "middle_name": false, "middle_initial": false, "family_name": true}
            },
            {
              "type": "PARTY_NAME", "match_result": "PARTIAL_MATCH",
              "meta": {"type": "INDIVIDUAL", "family_name": "Doe", "full_name": "Jane Doe"},
              "verification": {"given_name": true, "given_initial": true, "middle_name": false, "middle_initial": false, "family_name": true}
            }
          ]
        }
        """
        let result = try roundTrip(IdentityVerifyNameResult.self, json)
        XCTAssertEqual(result.sources.count, 2)
        if case let .accountHolderName(source) = result.sources[0] {
            XCTAssertEqual(source.matchResult, "MATCH")
            XCTAssertEqual(source.meta.bank, "Bank")
        } else {
            XCTFail("expected accountHolderName source")
        }
        if case let .partyName(source) = result.sources[1] {
            XCTAssertEqual(source.meta.fullName, "Jane Doe")
        } else {
            XCTFail("expected partyName source")
        }
    }

    func testAuthorizationToken() throws {
        let json = #"{"access_token":"tok","token_type":"bearer","scope":"ENDURING_CONSENT AKAHU"}"#
        let token = try roundTrip(AuthorizationToken.self, json)
        XCTAssertEqual(token.accessToken, "tok")
        XCTAssertEqual(token.scope, "ENDURING_CONSENT AKAHU")
    }

    func testUnknownAccountTypeFallback() throws {
        let json = """
        {"_id": "acc_1", "_authorisation": "a", "_credentials": "c",
         "connection": {"_id": "conn_1", "name": "Bank", "logo": "l", "connection_type": "brand_new"},
         "name": "X", "status": "ACTIVE", "type": "SPACE_ACCOUNT", "attributes": []}
        """
        let account = try roundTrip(Account.self, json)
        XCTAssertEqual(account.type, .unknown("SPACE_ACCOUNT"))
        XCTAssertEqual(account.connection.connectionType, .unknown("brand_new"))
    }
}
