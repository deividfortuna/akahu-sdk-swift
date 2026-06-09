import XCTest
@testable import Akahu

/// Exercises every resource method through `MockURLProtocol`, asserting the
/// HTTP method, path, auth, query/body wiring and that the response envelope
/// decodes to the expected type. Goes beyond the upstream JS test suite.
final class ResourceTests: XCTestCase {
    private var client: AkahuClient!
    private let token = "user_token_x"

    // MARK: - Minimal model fixtures

    private static let account: [String: Any] = [
        "_id": "acc_1", "_authorisation": "auth_1", "_credentials": "cred_1",
        "connection": ["_id": "conn_1", "name": "Bank", "logo": "https://logo", "connection_type": "official"],
        "name": "Cheque", "status": "ACTIVE", "type": "CHECKING", "attributes": ["TRANSACTIONS"],
    ]
    private static let transaction: [String: Any] = [
        "_id": "trans_1", "_user": "user_1", "_account": "acc_1", "_connection": "conn_1",
        "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
        "date": "2024-01-01T00:00:00.000Z", "hash": "h", "description": "Coffee", "amount": -5.5, "type": "DEBIT",
    ]
    private static let pending: [String: Any] = [
        "_user": "user_1", "_account": "acc_1", "_connection": "conn_1",
        "updated_at": "2024-01-01T00:00:00.000Z", "date": "2024-01-01T00:00:00.000Z",
        "description": "Pending", "amount": -1.0, "type": "DEBIT",
    ]
    private static let payment: [String: Any] = [
        "_id": "payment_1", "from": "acc_1",
        "to": ["name": "John", "account_number": "12-1234-1234567-12"], "amount": 10.0,
        "meta": ["source": [:], "destination": [:]], "sid": "sid_1", "status": "SENT", "final": true,
        "timeline": [["status": "SENT", "time": "2024-01-01T00:00:00.000Z"]],
        "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
    ]
    private static let transfer: [String: Any] = [
        "_id": "transfer_1", "from": "acc_1", "to": "acc_2", "amount": 5.0, "sid": "sid_1",
        "status": "SENT", "final": true,
        "timeline": [["status": "SENT", "time": "2024-01-01T00:00:00.000Z"]],
        "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
    ]
    private static let user: [String: Any] = ["_id": "user_1", "access_granted_at": "2024-01-01T00:00:00.000Z"]
    private static let connection: [String: Any] = [
        "_id": "conn_1", "name": "Bank", "logo": "https://logo", "connection_type": "official",
        "new_connections_enabled": true,
    ]
    private static let category: [String: Any] = [
        "_id": "cat_1", "name": "Food", "groups": ["personal_finance": ["_id": "group_1", "name": "Lifestyle"]],
    ]
    private static let party: [String: Any] = [
        "_id": "party_1", "_authorisation": "auth_1", "_connection": "conn_1", "_user": "user_1", "type": "INDIVIDUAL",
    ]
    private static let webhook: [String: Any] = [
        "_id": "webhook_1", "type": "TRANSACTION", "state": "", "url": "https://hook",
        "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
        "last_called_at": "2024-01-01T00:00:00.000Z",
    ]
    private static let webhookEvent: [String: Any] = [
        "_id": "event_1", "_hook": "webhook_1", "status": "SENT",
        "payload": ["webhook_type": "TOKEN", "webhook_code": "DELETE", "state": "", "item_id": "user_token_1"],
        "created_at": "2024-01-01T00:00:00.000Z", "updated_at": "2024-01-01T00:00:00.000Z",
    ]
    private static let identityResult: [String: Any] = [
        "_id": "id_1", "status": "COMPLETE", "created_at": "2024-01-01T00:00:00.000Z",
        "updated_at": "2024-01-01T00:00:00.000Z", "expires_at": "2024-01-01T00:00:00.000Z", "source": [:],
    ]
    private static let identityVerify: [String: Any] = ["sources": []]

    // MARK: - Envelope builders

    private func env(item: Any) -> Data { try! JSONSerialization.data(withJSONObject: ["success": true, "item": item]) }
    private func env(items: [Any]) -> Data { try! JSONSerialization.data(withJSONObject: ["success": true, "items": items]) }
    private func envItemId(_ id: String) -> Data { try! JSONSerialization.data(withJSONObject: ["success": true, "item_id": id]) }
    private func envVoid() -> Data { try! JSONSerialization.data(withJSONObject: ["success": true]) }
    private func raw(_ obj: [String: Any]) -> Data { try! JSONSerialization.data(withJSONObject: obj) }
    private func envPaginated(items: [Any], next: Any) -> Data {
        try! JSONSerialization.data(withJSONObject: ["success": true, "items": items, "cursor": ["next": next]])
    }

    override func setUp() {
        super.setUp()
        MockURLProtocol.reset()
        client = TestSupport.mockClient()

        MockURLProtocol.requestHandler = { [self] req in
            switch (req.method, req.path) {
            case ("GET", "/v1/accounts"): return (200, env(items: [Self.account]))
            case ("GET", "/v1/accounts/acc_1"): return (200, env(item: Self.account))
            case ("GET", "/v1/accounts/acc_1/transactions"):
                let next: Any = req.queryValue("cursor") == "page2" ? NSNull() : "page2"
                return (200, envPaginated(items: [Self.transaction], next: next))
            case ("GET", "/v1/accounts/acc_1/transactions/pending"): return (200, env(items: [Self.pending]))
            case ("DELETE", "/v1/accounts/acc_1"): return (200, envVoid())
            case ("POST", "/v1/refresh/acc_1"): return (200, envVoid())
            case ("POST", "/v1/refresh"): return (200, envVoid())
            case ("GET", "/v1/transactions"):
                let next: Any = req.queryValue("cursor") == "page2" ? NSNull() : "page2"
                return (200, envPaginated(items: [Self.transaction], next: next))
            case ("GET", "/v1/transactions/pending"): return (200, env(items: [Self.pending]))
            case ("GET", "/v1/transactions/trans_1"): return (200, env(item: Self.transaction))
            case ("POST", "/v1/transactions/ids"): return (200, env(items: [Self.transaction]))
            case ("GET", "/v1/payments/payment_1"): return (200, env(item: Self.payment))
            case ("GET", "/v1/payments"): return (200, env(items: [Self.payment]))
            case ("POST", "/v1/payments"): return (200, env(item: Self.payment))
            case ("POST", "/v1/payments/ird"): return (200, env(item: Self.payment))
            case ("PUT", "/v1/payments/payment_1"): return (200, envVoid())
            case ("GET", "/v1/transfers/transfer_1"): return (200, env(item: Self.transfer))
            case ("GET", "/v1/transfers"): return (200, env(items: [Self.transfer]))
            case ("POST", "/v1/transfers"): return (200, env(item: Self.transfer))
            case ("GET", "/v1/me"): return (200, env(item: Self.user))
            case ("GET", "/v1/identity/code_1"): return (200, env(item: Self.identityResult))
            case ("POST", "/v1/identity/code_1/verify/name"): return (200, env(item: Self.identityVerify))
            case ("GET", "/v1/connections"): return (200, env(items: [Self.connection]))
            case ("GET", "/v1/connections/conn_1"): return (200, env(item: Self.connection))
            case ("POST", "/v1/refresh/conn_1"): return (200, envVoid())
            case ("GET", "/v1/categories"): return (200, env(items: [Self.category]))
            case ("GET", "/v1/categories/cat_1"): return (200, env(item: Self.category))
            case ("DELETE", "/v1/authorisations/auth_1"): return (200, envVoid())
            case ("GET", "/v1/parties"): return (200, env(items: [Self.party]))
            case ("GET", "/v1/webhooks"): return (200, env(items: [Self.webhook]))
            case ("POST", "/v1/webhooks"): return (200, envItemId("webhook_new"))
            case ("DELETE", "/v1/webhooks/webhook_1"): return (200, envVoid())
            case ("GET", "/v1/webhook-events"): return (200, env(items: [Self.webhookEvent]))
            case ("GET", "/v1/keys/2"): return (200, raw(["success": true, "item": "pemkey"]))
            case ("POST", "/v1/token"):
                return (200, raw(["success": true, "access_token": "tok", "token_type": "bearer", "scope": "ENDURING_CONSENT"]))
            case ("DELETE", "/v1/token"): return (200, envVoid())
            default: return (404, raw(["success": false, "message": "unhandled \(req.method) \(req.path)"]))
            }
        }
    }

    private func last() -> CapturedRequest { MockURLProtocol.captured.last! }

    private func assertBearer(_ token: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(last().header("Authorization"), "Bearer \(token)", file: file, line: line)
    }

    private func assertBasic(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(last().header("Authorization")?.hasPrefix("Basic ") ?? false, file: file, line: line)
    }

    // MARK: - Accounts

    func testAccountsList() async throws {
        let accounts = try await client.accounts.list(token: token)
        XCTAssertEqual(accounts.first?.id, "acc_1")
        XCTAssertEqual(last().method, "GET")
        XCTAssertEqual(last().path, "/v1/accounts")
        assertBearer(token)
        // common headers present
        XCTAssertEqual(last().header("X-Akahu-Id"), "app_token_123")
        XCTAssertEqual(last().header("X-Akahu-Sdk"), "akahu-sdk-js/2.5.1")
    }

    func testAccountsGet() async throws {
        let account = try await client.accounts.get(token: token, accountId: "acc_1")
        XCTAssertEqual(account.id, "acc_1")
        XCTAssertEqual(account.type, .checking)
        XCTAssertEqual(account.connection.connectionType, .official)
        XCTAssertEqual(last().path, "/v1/accounts/acc_1")
    }

    func testAccountsListTransactions() async throws {
        let page = try await client.accounts.listTransactions(
            token: token, accountId: "acc_1",
            query: TransactionQueryParams(start: "2024-01-01", end: "2024-02-01")
        )
        XCTAssertEqual(page.items.first?.id, "trans_1")
        XCTAssertEqual(page.cursor.next, "page2")
        XCTAssertEqual(last().path, "/v1/accounts/acc_1/transactions")
        XCTAssertEqual(last().queryValue("start"), "2024-01-01")
        XCTAssertEqual(last().queryValue("end"), "2024-02-01")
    }

    func testAccountsListPendingTransactions() async throws {
        let pending = try await client.accounts.listPendingTransactions(token: token, accountId: "acc_1")
        XCTAssertEqual(pending.first?.account, "acc_1")
        XCTAssertEqual(last().path, "/v1/accounts/acc_1/transactions/pending")
    }

    func testAccountsRefresh() async throws {
        try await client.accounts.refresh(token: token, accountId: "acc_1")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/refresh/acc_1")
        XCTAssertNotNil(last().header("Idempotency-Key"))
    }

    func testAccountsRefreshAll() async throws {
        try await client.accounts.refreshAll(token: token)
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/refresh")
    }

    // MARK: - Transactions

    func testTransactionsList() async throws {
        let page = try await client.transactions.list(token: token)
        XCTAssertEqual(page.items.first?.id, "trans_1")
        XCTAssertEqual(page.items.first?.type, .debit)
        XCTAssertEqual(last().path, "/v1/transactions")
    }

    func testTransactionsListPaginationWalk() async throws {
        var ids: [String] = []
        var cursor: String? = nil
        repeat {
            let page = try await client.transactions.list(token: token, query: TransactionQueryParams(cursor: cursor))
            ids.append(contentsOf: page.items.map { $0.id })
            cursor = page.cursor.next
        } while cursor != nil
        // Two pages walked: page1 (cursor=page2) then page2 (cursor=null).
        XCTAssertEqual(ids, ["trans_1", "trans_1"])
        XCTAssertEqual(MockURLProtocol.requests(path: "/v1/transactions").count, 2)
    }

    func testTransactionsListPending() async throws {
        let pending = try await client.transactions.listPending(token: token)
        XCTAssertEqual(pending.count, 1)
        XCTAssertEqual(last().path, "/v1/transactions/pending")
    }

    func testTransactionsGet() async throws {
        let transaction = try await client.transactions.get(token: token, transactionId: "trans_1")
        XCTAssertEqual(transaction.id, "trans_1")
        XCTAssertEqual(last().path, "/v1/transactions/trans_1")
    }

    func testTransactionsGetMany() async throws {
        let transactions = try await client.transactions.getMany(token: token, transactionIds: ["trans_1"])
        XCTAssertEqual(transactions.first?.id, "trans_1")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/transactions/ids")
        let body = try JSONDecoder().decode([String].self, from: last().body ?? Data())
        XCTAssertEqual(body, ["trans_1"])
    }

    // MARK: - Payments

    func testPaymentsGet() async throws {
        let payment = try await client.payments.get(token: token, paymentId: "payment_1")
        XCTAssertEqual(payment.id, "payment_1")
        XCTAssertEqual(payment.status, .sent)
        XCTAssertEqual(last().path, "/v1/payments/payment_1")
    }

    func testPaymentsList() async throws {
        let payments = try await client.payments.list(token: token, query: PaymentQueryParams(start: "2024-01-01"))
        XCTAssertEqual(payments.count, 1)
        XCTAssertEqual(last().path, "/v1/payments")
        XCTAssertEqual(last().queryValue("start"), "2024-01-01")
    }

    func testPaymentsCreate() async throws {
        let params = PaymentCreateParams(
            from: "acc_1", amount: 10.0,
            to: PaymentDestination(name: "John", accountNumber: "12-1234-1234567-12")
        )
        let payment = try await client.payments.create(token: token, payment: params)
        XCTAssertEqual(payment.id, "payment_1")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/payments")
        XCTAssertNotNil(last().header("Idempotency-Key"))
        let body = try JSONDecoder().decode(PaymentCreateParams.self, from: last().body ?? Data())
        XCTAssertEqual(body.from, "acc_1")
        XCTAssertEqual(body.amount, 10.0)
    }

    func testPaymentsCreateWithIdempotencyKey() async throws {
        let params = PaymentCreateParams(from: "acc_1", amount: 1.0, to: PaymentDestination(name: "J", accountNumber: "x"))
        _ = try await client.payments.create(token: token, payment: params, requestOptions: PostRequestOptions(idempotencyKey: "key-123"))
        XCTAssertEqual(last().header("Idempotency-Key"), "key-123")
    }

    func testPaymentsCreateToIrd() async throws {
        let params = IrdPaymentCreateParams(from: "acc_1", amount: 50.0, meta: IrdPaymentMeta(taxNumber: "123-456-789", taxType: "GST"))
        let payment = try await client.payments.createToIrd(token: token, payment: params)
        XCTAssertEqual(payment.id, "payment_1")
        XCTAssertEqual(last().path, "/v1/payments/ird")
    }

    func testPaymentsCancel() async throws {
        try await client.payments.cancel(token: token, paymentId: "payment_1")
        XCTAssertEqual(last().method, "PUT")
        XCTAssertEqual(last().path, "/v1/payments/payment_1")
    }

    // MARK: - Transfers

    func testTransfersGet() async throws {
        let transfer = try await client.transfers.get(token: token, transferId: "transfer_1")
        XCTAssertEqual(transfer.id, "transfer_1")
        XCTAssertEqual(last().path, "/v1/transfers/transfer_1")
    }

    func testTransfersList() async throws {
        let transfers = try await client.transfers.list(token: token)
        XCTAssertEqual(transfers.count, 1)
        XCTAssertEqual(last().path, "/v1/transfers")
    }

    func testTransfersCreate() async throws {
        let transfer = try await client.transfers.create(token: token, transfer: TransferCreateParams(from: "acc_1", to: "acc_2", amount: 5.0))
        XCTAssertEqual(transfer.id, "transfer_1")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/transfers")
    }

    // MARK: - Users

    func testUsersGet() async throws {
        let user = try await client.users.get(token: token)
        XCTAssertEqual(user.id, "user_1")
        XCTAssertEqual(last().path, "/v1/me")
        assertBearer(token)
    }

    // MARK: - Identities

    func testIdentitiesGet() async throws {
        let result = try await client.identities.get(code: "code_1")
        XCTAssertEqual(result.id, "id_1")
        XCTAssertEqual(last().path, "/v1/identity/code_1")
        assertBasic()
    }

    func testIdentitiesVerifyName() async throws {
        let result = try await client.identities.verifyName(code: "code_1", query: IdentityVerifyNameQuery(familyName: "Smith"))
        XCTAssertEqual(result.sources.count, 0)
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/identity/code_1/verify/name")
        assertBasic()
    }

    func testIdentitiesBuildAuthorizationUrl() {
        let url = client.identities.buildAuthorizationUrl(redirectUri: "https://app/cb", state: "xyz")
        XCTAssertTrue(url.hasPrefix("https://oauth.akahu.nz/?"))
        XCTAssertTrue(url.contains("scope=ONEOFF"))
        XCTAssertTrue(url.contains("client_id=app_token_123"))
        XCTAssertTrue(url.contains("state=xyz"))
    }

    // MARK: - Connections

    func testConnectionsList() async throws {
        let connections = try await client.connections.list()
        XCTAssertEqual(connections.first?.id, "conn_1")
        XCTAssertEqual(last().path, "/v1/connections")
        assertBasic()
    }

    func testConnectionsGet() async throws {
        let connection = try await client.connections.get(connectionId: "conn_1")
        XCTAssertEqual(connection.id, "conn_1")
        XCTAssertEqual(last().path, "/v1/connections/conn_1")
        assertBasic()
    }

    func testConnectionsRefresh() async throws {
        try await client.connections.refresh(token: token, connectionId: "conn_1")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/refresh/conn_1")
        assertBearer(token)
    }

    // MARK: - Categories

    func testCategoriesList() async throws {
        let categories = try await client.categories.list()
        XCTAssertEqual(categories.first?.id, "cat_1")
        XCTAssertEqual(categories.first?.groups["personal_finance"]?.name, "Lifestyle")
        XCTAssertEqual(last().path, "/v1/categories")
        assertBasic()
    }

    func testCategoriesGet() async throws {
        let category = try await client.categories.get(categoryId: "cat_1")
        XCTAssertEqual(category.id, "cat_1")
        XCTAssertEqual(last().path, "/v1/categories/cat_1")
    }

    // MARK: - Authorisations

    func testAuthorisationsRevoke() async throws {
        try await client.authorisations.revoke(token: token, authorisationId: "auth_1")
        XCTAssertEqual(last().method, "DELETE")
        XCTAssertEqual(last().path, "/v1/authorisations/auth_1")
        assertBearer(token)
    }

    // MARK: - Parties

    func testPartiesList() async throws {
        let parties = try await client.parties.list(token: token)
        XCTAssertEqual(parties.first?.id, "party_1")
        XCTAssertEqual(parties.first?.type, "INDIVIDUAL")
        XCTAssertEqual(last().path, "/v1/parties")
    }

    // MARK: - Webhooks

    func testWebhooksList() async throws {
        let webhooks = try await client.webhooks.list(token: token)
        XCTAssertEqual(webhooks.first?.id, "webhook_1")
        XCTAssertEqual(webhooks.first?.type, .transaction)
        XCTAssertEqual(last().path, "/v1/webhooks")
    }

    func testWebhooksSubscribe() async throws {
        let id = try await client.webhooks.subscribe(token: token, webhook: WebhookCreateParams(webhookType: .transaction, state: "s"))
        XCTAssertEqual(id, "webhook_new")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/webhooks")
        let body = try JSONDecoder().decode(WebhookCreateParams.self, from: last().body ?? Data())
        XCTAssertEqual(body.webhookType, .transaction)
        XCTAssertEqual(body.state, "s")
    }

    func testWebhooksUnsubscribe() async throws {
        try await client.webhooks.unsubscribe(token: token, webhookId: "webhook_1")
        XCTAssertEqual(last().method, "DELETE")
        XCTAssertEqual(last().path, "/v1/webhooks/webhook_1")
    }

    func testWebhooksListEvents() async throws {
        let events = try await client.webhooks.listEvents(query: WebhookEventQueryParams(status: .sent))
        XCTAssertEqual(events.first?.id, "event_1")
        XCTAssertEqual(events.first?.payload, .tokenDelete(TokenDeletePayload(webhookType: .token, webhookCode: "DELETE", state: "", itemId: "user_token_1")))
        XCTAssertEqual(last().path, "/v1/webhook-events")
        XCTAssertEqual(last().queryValue("status"), "SENT")
        assertBasic()
    }

    func testWebhooksGetPublicKey() async throws {
        let key = try await client.webhooks.getPublicKey(keyId: 2)
        XCTAssertEqual(key, "pemkey")
        XCTAssertEqual(last().path, "/v1/keys/2")
        assertBasic()
    }

    // MARK: - Auth

    func testAuthExchange() async throws {
        let token = try await client.auth.exchange(code: "code_1", redirectUri: "https://app/cb")
        XCTAssertEqual(token.accessToken, "tok")
        XCTAssertEqual(token.tokenType, "bearer")
        XCTAssertEqual(last().method, "POST")
        XCTAssertEqual(last().path, "/v1/token")
        let body = try JSONDecoder().decode([String: String].self, from: last().body ?? Data())
        XCTAssertEqual(body["code"], "code_1")
        XCTAssertEqual(body["client_id"], "app_token_123")
        XCTAssertEqual(body["client_secret"], "hunter2")
        XCTAssertEqual(body["grant_type"], "authorization_code")
    }

    func testAuthRevoke() async throws {
        try await client.auth.revoke(token: token)
        XCTAssertEqual(last().method, "DELETE")
        XCTAssertEqual(last().path, "/v1/token")
        assertBearer(token)
    }

    func testAuthBuildAuthorizationUrl() {
        let url = client.auth.buildAuthorizationUrl(
            redirectUri: "https://app/cb",
            email: "a@b.com",
            state: "xyz"
        )
        XCTAssertTrue(url.hasPrefix("https://oauth.akahu.nz/?"))
        XCTAssertTrue(url.contains("response_type=code"))
        XCTAssertTrue(url.contains("scope=ENDURING_CONSENT"))
        XCTAssertTrue(url.contains("client_id=app_token_123"))
        XCTAssertTrue(url.contains("email=a%40b.com"))
        XCTAssertTrue(url.contains("state=xyz"))
        // redirect_uri is form-url-encoded (URLSearchParams style).
        XCTAssertTrue(url.contains("redirect_uri=https%3A%2F%2Fapp%2Fcb"))
    }

    func testBasicAuthEndpointRequiresAppSecret() async {
        let noSecret = TestSupport.mockClient(appSecret: nil)
        do {
            _ = try await noSecret.connections.list()
            XCTFail("Expected configuration error")
        } catch is AkahuConfigurationError {
            // expected
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }

    func testErrorResponseIsThrownOnNon2xx() async {
        do {
            _ = try await client.accounts.get(token: token, accountId: "missing")
            XCTFail("Expected an API error")
        } catch let error as AkahuErrorResponse {
            XCTAssertEqual(error.status, 404)
            XCTAssertEqual(error.message, "unhandled GET /v1/accounts/missing")
        } catch {
            XCTFail("Unexpected error: \(error)")
        }
    }
}
