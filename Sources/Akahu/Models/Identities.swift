import Foundation

/// The result of an OAuth identity verification flow.
public struct IdentityResult: Codable, Equatable {
    public let id: String
    /// `PROCESSING` | `COMPLETE` | `ERROR`.
    public let status: String
    public let createdAt: String
    public let updatedAt: String
    public let expiresAt: String
    /// Dynamic source data describing where the identity data came from.
    public let source: [String: AnyCodable]
    public let errors: [String]?
    public let identities: [[String: AnyCodable]]?
    public let addresses: [[String: AnyCodable]]?
    public let accounts: [[String: AnyCodable]]?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case status, source, errors, identities, addresses, accounts
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case expiresAt = "expires_at"
    }
}

/// Parameters for verifying a user's name against an identity result.
public struct IdentityVerifyNameQuery: Codable, Equatable {
    public let givenName: String?
    /// Space-separated if there are multiple middle names.
    public let middleName: String?
    public let familyName: String

    enum CodingKeys: String, CodingKey {
        case givenName = "given_name"
        case middleName = "middle_name"
        case familyName = "family_name"
    }

    public init(givenName: String? = nil, middleName: String? = nil, familyName: String) {
        self.givenName = givenName
        self.middleName = middleName
        self.familyName = familyName
    }
}

/// The per-component results of a name verification.
public struct NameVerificationChecks: Codable, Equatable {
    public let givenName: Bool
    public let givenInitial: Bool
    public let middleName: Bool
    public let middleInitial: Bool
    public let familyName: Bool

    enum CodingKeys: String, CodingKey {
        case givenName = "given_name"
        case givenInitial = "given_initial"
        case middleName = "middle_name"
        case middleInitial = "middle_initial"
        case familyName = "family_name"
    }
}

/// The address of a bank branch.
public struct BranchAddress: Codable, Equatable {
    public let line1: String
    public let line2: String?
    public let line3: String?
    public let city: String
    /// Always "New Zealand".
    public let country: String
    public let postcode: String
}

/// Details of a bank branch.
public struct AccountHolderNameBranch: Codable, Equatable {
    public let id: String
    public let description: String
    public let phone: String
    public let address: BranchAddress

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case description, phone, address
    }
}

/// Metadata for an account-holder name verification source.
public struct AccountHolderNameMeta: Codable, Equatable {
    public let name: String
    public let holder: String
    public let accountNumber: String
    public let address: String?
    public let bank: String
    public let branch: AccountHolderNameBranch?

    enum CodingKeys: String, CodingKey {
        case name, holder, address, bank, branch
        case accountNumber = "account_number"
    }
}

/// A name verification source derived from an account holder name.
public struct AccountHolderNameVerificationSource: Codable, Equatable {
    /// Always `HOLDER_NAME`.
    public let type: String
    /// `MATCH` | `PARTIAL_MATCH`.
    public let matchResult: String
    public let meta: AccountHolderNameMeta
    public let verification: NameVerificationChecks

    enum CodingKeys: String, CodingKey {
        case type, meta, verification
        case matchResult = "match_result"
    }
}

/// Metadata for a party name verification source.
public struct PartyNameMeta: Codable, Equatable {
    /// `INDIVIDUAL` | `JOINT` | `TRUST` | `LLC`.
    public let type: String
    public let initials: [String]?
    public let givenName: String?
    public let middleName: String?
    public let familyName: String
    public let fullName: String
    public let prefix: String?
    public let gender: String?

    enum CodingKeys: String, CodingKey {
        case type, initials, prefix, gender
        case givenName = "given_name"
        case middleName = "middle_name"
        case familyName = "family_name"
        case fullName = "full_name"
    }
}

/// A name verification source derived from party data.
public struct PartyNameVerificationSource: Codable, Equatable {
    /// Always `PARTY_NAME`.
    public let type: String
    /// `MATCH` | `PARTIAL_MATCH`.
    public let matchResult: String
    public let meta: PartyNameMeta
    public let verification: NameVerificationChecks

    enum CodingKeys: String, CodingKey {
        case type, meta, verification
        case matchResult = "match_result"
    }
}

/// A single source in a name verification result. Discriminated on `type`.
public enum NameVerificationSource: Codable, Equatable {
    case accountHolderName(AccountHolderNameVerificationSource)
    case partyName(PartyNameVerificationSource)
    /// Fallback for unrecognised source types.
    case unknown([String: AnyCodable])

    private enum DiscriminatorKeys: String, CodingKey {
        case type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DiscriminatorKeys.self)
        let type = try container.decodeIfPresent(String.self, forKey: .type)
        switch type {
        case "HOLDER_NAME":
            self = .accountHolderName(try AccountHolderNameVerificationSource(from: decoder))
        case "PARTY_NAME":
            self = .partyName(try PartyNameVerificationSource(from: decoder))
        default:
            self = .unknown(try [String: AnyCodable](from: decoder))
        }
    }

    public func encode(to encoder: Encoder) throws {
        switch self {
        case let .accountHolderName(value): try value.encode(to: encoder)
        case let .partyName(value): try value.encode(to: encoder)
        case let .unknown(value): try value.encode(to: encoder)
        }
    }
}

/// The result of a name verification request.
public struct IdentityVerifyNameResult: Codable, Equatable {
    public let sources: [NameVerificationSource]
}
