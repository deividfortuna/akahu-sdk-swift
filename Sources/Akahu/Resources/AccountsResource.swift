import Foundation

/// Utilities for managing Akahu accounts that have been linked by users.
public struct AccountsResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// List all accounts connected by the user associated with `token`.
    public func list(token: String) async throws -> [Account] {
        try await client.requestItems(Account.self, path: "/accounts", auth: .token(token))
    }

    /// Get a single connected account by id.
    public func get(token: String, accountId: String) async throws -> Account {
        try await client.requestItem(Account.self, path: "/accounts/\(accountId)", auth: .token(token))
    }

    /// List transactions for a specified account.
    public func listTransactions(
        token: String,
        accountId: String,
        query: TransactionQueryParams = TransactionQueryParams()
    ) async throws -> Paginated<Transaction> {
        try await client.requestPaginated(
            Transaction.self,
            path: "/accounts/\(accountId)/transactions",
            query: query.queryItems,
            auth: .token(token)
        )
    }

    /// List pending transactions for a specified account.
    public func listPendingTransactions(token: String, accountId: String) async throws -> [PendingTransaction] {
        try await client.requestItems(
            PendingTransaction.self,
            path: "/accounts/\(accountId)/transactions/pending",
            auth: .token(token)
        )
    }

    /// Revoke a single account from the specified `token`.
    ///
    /// - Note: Deprecated — use ``AuthorisationsResource/revoke(token:authorisationId:)`` instead.
    @available(*, deprecated, message: "Use authorisations.revoke instead.")
    public func revoke(token: String, accountId: String) async throws {
        try await client.requestVoid(method: .delete, path: "/accounts/\(accountId)", auth: .token(token))
    }

    /// Refresh a single connected account.
    public func refresh(token: String, accountId: String) async throws {
        try await client.requestVoid(method: .post, path: "/refresh/\(accountId)", auth: .token(token))
    }

    /// Refresh all accounts connected by the user associated with `token`.
    public func refreshAll(token: String) async throws {
        try await client.requestVoid(method: .post, path: "/refresh", auth: .token(token))
    }
}
