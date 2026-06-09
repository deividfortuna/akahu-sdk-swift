import Foundation

/// Utilities for creating and managing payments.
public struct PaymentsResource {
    let client: AkahuClient

    init(client: AkahuClient) {
        self.client = client
    }

    /// Get a single payment by id.
    public func get(token: String, paymentId: String) async throws -> Payment {
        try await client.requestItem(Payment.self, path: "/payments/\(paymentId)", auth: .token(token))
    }

    /// List payments (defaults server-side to the last 30 days).
    public func list(
        token: String,
        query: PaymentQueryParams = PaymentQueryParams()
    ) async throws -> [Payment] {
        try await client.requestItems(Payment.self, path: "/payments", query: query.queryItems, auth: .token(token))
    }

    /// Create a payment to an external bank account.
    public func create(
        token: String,
        payment: PaymentCreateParams,
        requestOptions: PostRequestOptions = PostRequestOptions()
    ) async throws -> Payment {
        try await client.requestItem(
            Payment.self,
            method: .post,
            path: "/payments",
            body: payment,
            auth: .token(token),
            options: requestOptions
        )
    }

    /// Create a payment to the Inland Revenue Department.
    public func createToIrd(
        token: String,
        payment: IrdPaymentCreateParams,
        requestOptions: PostRequestOptions = PostRequestOptions()
    ) async throws -> Payment {
        try await client.requestItem(
            Payment.self,
            method: .post,
            path: "/payments/ird",
            body: payment,
            auth: .token(token),
            options: requestOptions
        )
    }

    /// Cancel a payment with status `PENDING_APPROVAL`.
    public func cancel(token: String, paymentId: String) async throws {
        try await client.requestVoid(method: .put, path: "/payments/\(paymentId)", auth: .token(token))
    }
}
