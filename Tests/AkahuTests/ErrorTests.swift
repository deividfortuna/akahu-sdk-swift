import XCTest
@testable import Akahu

/// Port of the JS SDK's `__tests__/errors.ts`.
final class ErrorTests: XCTestCase {
    private func makeError(status: Int = 400, statusText: String = "Bad request", data: [String: AnyCodable]?) -> AkahuErrorResponse {
        AkahuErrorResponse(status: status, statusText: statusText, data: data)
    }

    func testHandlesOAuthErrorsWithDescription() {
        let error = makeError(data: [
            "error": .string("invalid_grant"),
            "error_description": .string("This code has already been used."),
        ])
        XCTAssertEqual(error.message, "This code has already been used.")
    }

    func testHandlesOAuthErrorsWithoutDescription() {
        let error = makeError(data: ["error": .string("invalid_request")])
        XCTAssertEqual(error.message, "Invalid OAuth request.")
    }

    func testHandlesGenericErrorResponses() {
        let error = makeError(data: ["message": .string("Something went wrong.")])
        XCTAssertEqual(error.message, "Something went wrong.")
    }

    func testFallsBackToStatusText() {
        let error = makeError(statusText: "Not found.", data: nil)
        XCTAssertEqual(error.message, "Not found.")
    }
}
