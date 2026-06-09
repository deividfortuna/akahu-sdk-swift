import Foundation

#if canImport(Security)
import Security
#endif

/// RSA signature verification for webhook payloads.
///
/// Mirrors the JS SDK's use of Node `crypto.createVerify("sha256").verify(pem,
/// signature, "base64")` — i.e. RSASSA-PKCS1-v1_5 with SHA-256. Implemented
/// using Apple's Security framework so it works on iOS and macOS.
enum RSAVerifier {

    /// Verify a base64-encoded signature over `body` against a PEM public key.
    ///
    /// - Returns: `true` if the signature is valid, `false` if it does not match.
    /// - Throws: ``AkahuWebhookValidationError`` if the key or signature cannot
    ///   be parsed, or if the platform does not support verification.
    static func verify(body: String, base64Signature: String, publicKeyPEM: String) throws -> Bool {
        #if canImport(Security)
        let key = try publicKey(fromPEM: publicKeyPEM)

        guard let signature = Data(base64Encoded: base64Signature, options: [.ignoreUnknownCharacters]) else {
            throw AkahuWebhookValidationError("Webhook signature is not valid base64.")
        }

        let bodyData = Data(body.utf8)
        var error: Unmanaged<CFError>?
        let isValid = SecKeyVerifySignature(
            key,
            .rsaSignatureMessagePKCS1v15SHA256,
            bodyData as CFData,
            signature as CFData,
            &error
        )
        // A `false` result with an error indicates a signature mismatch, which we
        // surface as `false` (not a thrown error) so the caller can report the
        // standard "verification failed" message.
        error?.release()
        return isValid
        #else
        throw AkahuWebhookValidationError(
            "Webhook validation is not supported on this platform (requires Apple's Security framework)."
        )
        #endif
    }

    #if canImport(Security)
    /// Parse a PEM-encoded RSA public key into a `SecKey`.
    ///
    /// Supports both PKCS#1 (`BEGIN RSA PUBLIC KEY`, used by Akahu) and SPKI /
    /// X.509 (`BEGIN PUBLIC KEY`) formats. `SecKeyCreateWithData` expects PKCS#1
    /// DER for RSA, so SPKI keys are unwrapped first.
    static func publicKey(fromPEM pem: String) throws -> SecKey {
        let (der, isSPKI) = try derBytes(fromPEM: pem)
        let pkcs1 = isSPKI ? try pkcs1Bytes(fromSPKI: der) : der

        let attributes: [String: Any] = [
            kSecAttrKeyType as String: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass as String: kSecAttrKeyClassPublic,
        ]

        var error: Unmanaged<CFError>?
        guard let key = SecKeyCreateWithData(pkcs1 as CFData, attributes as CFDictionary, &error) else {
            let message = (error?.takeRetainedValue()).map { CFErrorCopyDescription($0) as String } ?? "unknown error"
            throw AkahuWebhookValidationError("Failed to parse webhook signing key: \(message)")
        }
        return key
    }

    /// Extract DER bytes from a PEM string, reporting whether it is SPKI format.
    private static func derBytes(fromPEM pem: String) throws -> (der: Data, isSPKI: Bool) {
        let isSPKI = pem.contains("BEGIN PUBLIC KEY")
        let base64 = pem
            .split(whereSeparator: \.isNewline)
            .filter { !$0.hasPrefix("-----") }
            .joined()
        guard let der = Data(base64Encoded: base64, options: [.ignoreUnknownCharacters]) else {
            throw AkahuWebhookValidationError("Webhook signing key is not valid PEM.")
        }
        return (der, isSPKI)
    }

    /// Convert a SubjectPublicKeyInfo (SPKI) DER blob to a raw PKCS#1 key by
    /// walking the minimal ASN.1 structure:
    /// `SEQUENCE { SEQUENCE { OID, NULL }, BIT STRING { RSAPublicKey } }`.
    private static func pkcs1Bytes(fromSPKI der: Data) throws -> Data {
        var reader = ASN1Reader(data: der)
        try reader.expect(tag: 0x30)          // outer SEQUENCE
        try reader.skipElement()              // AlgorithmIdentifier SEQUENCE
        let bitString = try reader.read(tag: 0x03) // BIT STRING
        guard let first = bitString.first, first == 0x00 else {
            throw AkahuWebhookValidationError("Unexpected SPKI BIT STRING padding in webhook signing key.")
        }
        return Data(bitString.dropFirst()) // drop the unused-bits byte
    }
    #endif
}

/// A minimal DER / ASN.1 reader, sufficient for unwrapping an RSA SPKI key.
private struct ASN1Reader {
    private let data: Data
    private var index: Int

    init(data: Data) {
        self.data = data
        self.index = data.startIndex
    }

    /// Read a length-prefixed element with the given tag and return its contents.
    mutating func read(tag expectedTag: UInt8) throws -> Data {
        guard index < data.endIndex else { throw ASN1Error.truncated }
        let tag = data[index]
        guard tag == expectedTag else { throw ASN1Error.unexpectedTag }
        index += 1
        let length = try readLength()
        guard index + length <= data.endIndex else { throw ASN1Error.truncated }
        let contents = data.subdata(in: index ..< index + length)
        index += length
        return contents
    }

    /// Consume an element with the given tag, discarding its contents.
    mutating func expect(tag: UInt8) throws {
        _ = try read(tag: tag)
    }

    /// Skip the next element entirely (any tag).
    mutating func skipElement() throws {
        guard index < data.endIndex else { throw ASN1Error.truncated }
        index += 1 // tag
        let length = try readLength()
        guard index + length <= data.endIndex else { throw ASN1Error.truncated }
        index += length
    }

    private mutating func readLength() throws -> Int {
        guard index < data.endIndex else { throw ASN1Error.truncated }
        let first = data[index]
        index += 1
        if first & 0x80 == 0 {
            return Int(first)
        }
        let byteCount = Int(first & 0x7F)
        guard byteCount > 0, index + byteCount <= data.endIndex else { throw ASN1Error.truncated }
        var length = 0
        for _ in 0 ..< byteCount {
            length = (length << 8) | Int(data[index])
            index += 1
        }
        return length
    }

    enum ASN1Error: Error {
        case truncated
        case unexpectedTag
    }
}
