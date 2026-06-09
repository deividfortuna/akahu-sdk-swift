import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A captured request, with its (possibly streamed) body resolved to `Data`.
struct CapturedRequest {
    let request: URLRequest
    let body: Data?

    var method: String { request.httpMethod ?? "" }
    var path: String { request.url?.path ?? "" }
    var url: URL? { request.url }

    func header(_ name: String) -> String? {
        request.value(forHTTPHeaderField: name)
    }

    func queryValue(_ name: String) -> String? {
        guard let url = request.url,
              let components = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        return components.queryItems?.first(where: { $0.name == name })?.value
    }
}

/// A `URLProtocol` that intercepts requests so tests can run fully offline,
/// replacing the JS SDK's axios-mock-adapter.
final class MockURLProtocol: URLProtocol {
    /// Returns the (status code, response body) for a given captured request.
    nonisolated(unsafe) static var requestHandler: ((CapturedRequest) throws -> (Int, Data))?
    /// All requests captured since the last `reset()`.
    nonisolated(unsafe) static var captured: [CapturedRequest] = []

    static func reset() {
        requestHandler = nil
        captured = []
    }

    /// Requests captured whose path equals `path`.
    static func requests(path: String) -> [CapturedRequest] {
        captured.filter { $0.path == path }
    }

    static func resolveBody(_ request: URLRequest) -> Data? {
        if let body = request.httpBody { return body }
        guard let stream = request.httpBodyStream else { return nil }
        stream.open()
        defer { stream.close() }
        var data = Data()
        let bufferSize = 4096
        let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: bufferSize)
        defer { buffer.deallocate() }
        while stream.hasBytesAvailable {
            let read = stream.read(buffer, maxLength: bufferSize)
            if read <= 0 { break }
            data.append(buffer, count: read)
        }
        return data.isEmpty ? nil : data
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let captured = CapturedRequest(request: request, body: MockURLProtocol.resolveBody(request))
        MockURLProtocol.captured.append(captured)

        guard let handler = MockURLProtocol.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }

        do {
            let (status, data) = try handler(captured)
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: status,
                httpVersion: "HTTP/1.1",
                headerFields: ["Content-Type": "application/json"]
            )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
