import Foundation

/// Utilities for retrieving transactions across a user's connected accounts.
public struct TransactionsResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// List transactions across all of a user's connected accounts (paginated).
    public func list(
        token: String,
        query: TransactionQueryParams = TransactionQueryParams()
    ) async throws -> Paginated<Transaction> {
        try await client.requestPaginated(
            Transaction.self,
            path: "/transactions",
            query: query.queryItems,
            auth: .token(token)
        )
    }

    /// List all pending transactions across a user's connected accounts.
    public func listPending(token: String) async throws -> [PendingTransaction] {
        try await client.requestItems(PendingTransaction.self, path: "/transactions/pending", auth: .token(token))
    }

    /// Get a single transaction by id.
    public func get(token: String, transactionId: String) async throws -> Transaction {
        try await client.requestItem(Transaction.self, path: "/transactions/\(transactionId)", auth: .token(token))
    }

    /// Fetch multiple transactions by id.
    public func getMany(token: String, transactionIds: [String]) async throws -> [Transaction] {
        try await client.requestItems(
            Transaction.self,
            method: .post,
            path: "/transactions/ids",
            body: transactionIds,
            auth: .token(token)
        )
    }
}
