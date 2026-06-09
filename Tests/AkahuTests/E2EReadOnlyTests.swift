import XCTest
import Akahu

/// Live, end-to-end tests that exercise the SDK against the **real** Akahu API.
///
/// These tests are **strictly read-only**. They only ever call `list`/`get`
/// style methods — they never create, refresh, revoke, cancel, subscribe,
/// unsubscribe or otherwise mutate any data on the account. It is therefore
/// safe to point them at a real (even production) developer app.
///
/// ## Running
///
/// The suite is skipped unless credentials are present in the environment, so
/// it is a no-op during the normal mocked `swift test` run and in CI without
/// secrets. Provide a personal/developer app's credentials from the Akahu
/// dashboard (https://my.akahu.nz → your app):
///
/// ```sh
/// export AKAHU_APP_TOKEN=app_token_...    # required (X-Akahu-Id header)
/// export AKAHU_USER_TOKEN=user_token_...  # enables user-scoped reads
/// export AKAHU_APP_SECRET=app_secret_...  # enables app-scoped reads
/// swift test --filter E2EReadOnlyTests
/// ```
///
/// - `AKAHU_APP_TOKEN` is required; without it the whole suite skips.
/// - User-scoped reads (accounts, transactions, parties, payments, transfers,
///   webhooks, /me) additionally require `AKAHU_USER_TOKEN`.
/// - App-scoped reads (connections, categories, webhook-events) additionally
///   require `AKAHU_APP_SECRET`.
///
/// Tests degrade gracefully: when a list comes back empty there is no id to
/// fetch, so the dependent `get` is skipped rather than failed.
final class E2EReadOnlyTests: XCTestCase {

    // MARK: - Environment

    private static func env(_ key: String) -> String? {
        guard let value = ProcessInfo.processInfo.environment[key], !value.isEmpty else {
            return nil
        }
        return value
    }

    /// Build a live-network client. Skips the calling test if the required
    /// credential(s) are missing.
    ///
    /// - Parameter requireSecret: set for app-scoped (basic-auth) endpoints.
    private func makeClient(requireSecret: Bool = false) throws -> AkahuClient {
        guard let appToken = Self.env("AKAHU_APP_TOKEN") else {
            throw XCTSkip("Set AKAHU_APP_TOKEN to run the live read-only e2e tests.")
        }
        let appSecret = Self.env("AKAHU_APP_SECRET")
        if requireSecret && appSecret == nil {
            throw XCTSkip("Set AKAHU_APP_SECRET to run app-scoped read e2e tests.")
        }
        let config = AkahuClientConfig(
            appToken: appToken,
            appSecret: appSecret,
            timeout: 30,
            retries: 2
        )
        return try AkahuClient(config: config)
    }

    /// The user access token used for user-scoped endpoints. Skips otherwise.
    private func requireUserToken() throws -> String {
        guard let token = Self.env("AKAHU_USER_TOKEN") else {
            throw XCTSkip("Set AKAHU_USER_TOKEN to run user-scoped read e2e tests.")
        }
        return token
    }

    // MARK: - User-scoped reads (Bearer user token)

    func testGetMe() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let user = try await client.users.get(token: token)

        XCTAssertFalse(user.id.isEmpty, "Expected a non-empty user id")
        print("e2e /me → user \(user.id)")
    }

    func testListAccountsThenGetAndListTransactions() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let accounts = try await client.accounts.list(token: token)
        print("e2e /accounts → \(accounts.count) account(s)")
        for account in accounts {
            XCTAssertFalse(account.id.isEmpty, "Account id should not be empty")
        }

        guard let first = accounts.first else {
            throw XCTSkip("No connected accounts to fetch — skipping account get/transactions reads.")
        }

        // get(account) — id round-trips.
        let fetched = try await client.accounts.get(token: token, accountId: first.id)
        XCTAssertEqual(fetched.id, first.id)

        // listTransactions(account) — paginated read.
        let page = try await client.accounts.listTransactions(token: token, accountId: first.id)
        print("e2e /accounts/\(first.id)/transactions → \(page.items.count) item(s), next=\(page.cursor.next ?? "nil")")
        for txn in page.items {
            XCTAssertEqual(txn.account, first.id, "Transaction should belong to the requested account")
        }

        // listPendingTransactions(account) — read.
        let pending = try await client.accounts.listPendingTransactions(token: token, accountId: first.id)
        print("e2e /accounts/\(first.id)/transactions/pending → \(pending.count) pending")
    }

    func testListTransactionsThenGetAndGetMany() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let page = try await client.transactions.list(token: token)
        print("e2e /transactions → \(page.items.count) item(s), next=\(page.cursor.next ?? "nil")")
        for txn in page.items {
            XCTAssertFalse(txn.id.isEmpty, "Transaction id should not be empty")
        }

        guard let first = page.items.first else {
            throw XCTSkip("No transactions to fetch — skipping transaction get/getMany reads.")
        }

        // get(transaction) — id round-trips.
        let fetched = try await client.transactions.get(token: token, transactionId: first.id)
        XCTAssertEqual(fetched.id, first.id)

        // getMany — read-only batch fetch (POST /transactions/ids, no mutation).
        let ids = Array(page.items.prefix(5).map(\.id))
        let many = try await client.transactions.getMany(token: token, transactionIds: ids)
        XCTAssertEqual(Set(many.map(\.id)), Set(ids), "getMany should return exactly the requested ids")
    }

    func testListPendingTransactions() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let pending = try await client.transactions.listPending(token: token)
        print("e2e /transactions/pending → \(pending.count) pending")
    }

    func testListParties() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let parties = try await client.parties.list(token: token)
        print("e2e /parties → \(parties.count) part(ies)")
        for party in parties {
            XCTAssertFalse(party.id.isEmpty, "Party id should not be empty")
        }
    }

    func testListPaymentsThenGet() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        // Defaults server-side to the last 30 days.
        let payments = try await client.payments.list(token: token)
        print("e2e /payments → \(payments.count) payment(s)")

        guard let first = payments.first else {
            throw XCTSkip("No payments in the last 30 days — skipping payment get read.")
        }
        let fetched = try await client.payments.get(token: token, paymentId: first.id)
        XCTAssertEqual(fetched.id, first.id)
    }

    func testListTransfersThenGet() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        // Defaults server-side to the last 30 days.
        let transfers = try await client.transfers.list(token: token)
        print("e2e /transfers → \(transfers.count) transfer(s)")

        guard let first = transfers.first else {
            throw XCTSkip("No transfers in the last 30 days — skipping transfer get read.")
        }
        let fetched = try await client.transfers.get(token: token, transferId: first.id)
        XCTAssertEqual(fetched.id, first.id)
    }

    func testListWebhooks() async throws {
        let client = try makeClient()
        let token = try requireUserToken()

        let webhooks = try await client.webhooks.list(token: token)
        print("e2e /webhooks → \(webhooks.count) active webhook(s)")
        for webhook in webhooks {
            XCTAssertFalse(webhook.id.isEmpty, "Webhook id should not be empty")
        }
    }

    // MARK: - App-scoped reads (Basic auth, requires appSecret)

    func testListConnectionsThenGet() async throws {
        let client = try makeClient(requireSecret: true)

        let connections = try await client.connections.list()
        print("e2e /connections → \(connections.count) connection(s)")
        XCTAssertFalse(connections.isEmpty, "Akahu always exposes at least one connection")
        for connection in connections {
            XCTAssertFalse(connection.id.isEmpty, "Connection id should not be empty")
        }

        let first = connections[0]
        let fetched = try await client.connections.get(connectionId: first.id)
        XCTAssertEqual(fetched.id, first.id)
    }

    func testListCategoriesThenGet() async throws {
        let client = try makeClient(requireSecret: true)

        let categories = try await client.categories.list()
        print("e2e /categories → \(categories.count) categor(ies)")
        XCTAssertFalse(categories.isEmpty, "Akahu exposes a fixed set of categories")
        for category in categories {
            XCTAssertFalse(category.id.isEmpty, "Category id should not be empty")
        }

        let first = categories[0]
        let fetched = try await client.categories.get(categoryId: first.id)
        XCTAssertEqual(fetched.id, first.id)
    }

    func testListWebhookEvents() async throws {
        let client = try makeClient(requireSecret: true)

        // Read sent webhook events for the (server-default) last 30 days.
        let events = try await client.webhooks.listEvents(
            query: WebhookEventQueryParams(status: .sent)
        )
        print("e2e /webhook-events?status=SENT → \(events.count) event(s)")
    }
}
