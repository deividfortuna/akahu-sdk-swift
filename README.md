# Akahu Swift SDK

A Swift port of the official [Akahu JavaScript SDK](https://github.com/akahu-io/akahu-sdk-js)
(v2.5.1), built for iOS (and macOS/tvOS/watchOS) apps. It mirrors the JS SDK's
resources, models and behaviour using modern Swift: `async`/`await`,
`URLSession`, `Codable`, and Apple's Security framework for webhook signature
verification.

- **No third-party dependencies** — Foundation + Security only.
- **Webhook signature validation** (RSA-SHA256) ported to the Security framework.
- Platforms: iOS 15+, macOS 12+, tvOS 15+, watchOS 8+.

## Installation

### Swift Package Manager

In Xcode: **File → Add Package Dependencies…** and point at this repository, or
add it to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/deividfortuna/akahu-sdk-swift.git", from: "1.0.0")
],
targets: [
    .target(name: "YourApp", dependencies: [.product(name: "Akahu", package: "akahu-sdk-swift")])
]
```

## Getting started

```swift
import Akahu

let client = try AkahuClient(
    config: AkahuClientConfig(
        appToken: "app_token_...",
        // appSecret is only required for app-specific endpoints (connections,
        // categories, identity, webhook events/keys) and OAuth code exchange.
        // Do NOT ship an appSecret in a distributed client app.
        appSecret: "app_secret_..."
    )
)
```

The client validates that `appToken` begins with `app_token_` and throws
`AkahuConfigurationError` otherwise.

## Usage

All API calls are `async` and `throws`.

### Accounts & transactions

```swift
// List a user's connected accounts
let accounts = try await client.accounts.list(token: userToken)

// Page through all transactions
var transactions: [Transaction] = []
var cursor: String? = nil
repeat {
    let page = try await client.transactions.list(
        token: userToken,
        query: TransactionQueryParams(cursor: cursor)
    )
    transactions.append(contentsOf: page.items)
    cursor = page.cursor.next
} while cursor != nil
```

### Payments & transfers

```swift
let payment = try await client.payments.create(
    token: userToken,
    payment: PaymentCreateParams(
        from: "acc_...",
        amount: 12.34,
        to: PaymentDestination(name: "Jane Doe", accountNumber: "12-1234-1234567-12")
    )
)

let transfer = try await client.transfers.create(
    token: userToken,
    transfer: TransferCreateParams(from: "acc_a", to: "acc_b", amount: 50)
)
```

POST requests are automatically made idempotent with a generated
`Idempotency-Key`. Supply your own via `PostRequestOptions(idempotencyKey:)`.

### OAuth

```swift
// 1. Build the authorization URL and open it
let url = client.auth.buildAuthorizationUrl(
    redirectUri: "https://yourapp.example/callback",
    redirectMode: "deep_link",   // for iOS universal links
    state: "csrf-token"
)

// 2. Exchange the returned code for a user token (server-side; needs appSecret)
let token = try await client.auth.exchange(
    code: "oauth-code",
    redirectUri: "https://yourapp.example/callback"
)
print(token.accessToken)
```

### Webhooks

```swift
// Verify and decode an incoming webhook (requires appSecret to fetch the key)
let payload = try await client.webhooks.validateWebhook(
    keyId: keyIdFromHeader,
    signature: signatureFromHeader,
    body: rawRequestBodyString
)

switch payload {
case let .tokenDelete(p):       print("Token deleted: \(p.itemId)")
case let .transactionUpdate(p): print("\(p.newTransactions) new transactions")
default:                        break
}
```

Signing keys are cached in-memory by default; pass a custom
`WebhookSigningKeyCache` to share keys across processes.

## Error handling

```swift
do {
    let user = try await client.users.get(token: userToken)
} catch let error as AkahuErrorResponse {
    print("API error \(error.status): \(error.message)")
} catch let error as AkahuWebhookValidationError {
    print("Webhook validation failed: \(error.message)")
} catch {
    print("Network or other error: \(error)")
}
```

## Resources & methods

| Resource | Methods |
|---|---|
| `client.accounts` | `list`, `get`, `listTransactions`, `listPendingTransactions`, `revoke` (deprecated), `refresh`, `refreshAll` |
| `client.transactions` | `list`, `listPending`, `get`, `getMany` |
| `client.payments` | `get`, `list`, `create`, `createToIrd`, `cancel` |
| `client.transfers` | `get`, `list`, `create` |
| `client.users` | `get` |
| `client.identities` | `buildAuthorizationUrl`, `get`, `verifyName` |
| `client.connections` | `list`, `get`, `refresh` |
| `client.categories` | `list`, `get` |
| `client.authorisations` | `revoke` |
| `client.parties` | `list` |
| `client.webhooks` | `list`, `subscribe`, `unsubscribe`, `listEvents`, `getPublicKey`, `validateWebhook` |
| `client.auth` | `buildAuthorizationUrl`, `exchange`, `revoke` |

## Development

```bash
swift build      # build the library
swift test       # run the full test suite (72 tests)
```

The test suite ports the upstream JS tests (auth/idempotency headers, error
message resolution, webhook RSA validation + caching) and adds offline,
`URLProtocol`-mocked coverage of every resource method plus model JSON
round-trips.
