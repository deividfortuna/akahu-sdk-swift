import Foundation

/// A party name as provided by an institution.
public struct PartyName: Codable, Equatable {
    public let value: String
}

/// A party date of birth (YYYY-MM-DD).
public struct PartyDob: Codable, Equatable {
    public let value: String
}

/// A party tax number (XXX-XXX-XXX).
public struct PartyTaxNumber: Codable, Equatable {
    public let value: String
}

/// A party phone number.
public struct PartyPhoneNumber: Codable, Equatable {
    /// `MOBILE` | `HOME` | `WORK`.
    public let subtype: String
    public let verified: Bool
    public let value: String
}

/// A party email address.
public struct PartyEmail: Codable, Equatable {
    /// `PRIMARY`.
    public let subtype: String
    public let verified: Bool
    public let value: String
}

/// The structured components of a party address.
public struct PartyAddressComponents: Codable, Equatable {
    public let street: String
    public let suburb: String
    public let city: String
    public let region: String
    public let postalCode: String
    public let country: String

    enum CodingKeys: String, CodingKey {
        case street, suburb, city, region, country
        case postalCode = "postal_code"
    }
}

/// A party address.
public struct PartyAddress: Codable, Equatable {
    /// `RESIDENTIAL` | `POSTAL`.
    public let subtype: String
    /// The raw address as provided by the institution.
    public let value: String
    /// The normalized/formatted address.
    public let formatted: String
    public let components: PartyAddressComponents
    public let googleMapsPlaceId: String

    enum CodingKeys: String, CodingKey {
        case subtype, value, formatted, components
        case googleMapsPlaceId = "google_maps_place_id"
    }
}

/// A party (an individual or entity) related to a connected account.
public struct Party: Codable, Equatable {
    public let id: String
    public let authorisation: String
    public let connection: String
    public let user: String
    /// `INDIVIDUAL` | `JOINT` | `TRUST` | `LLC`.
    public let type: String
    public let name: PartyName?
    public let dob: PartyDob?
    public let taxNumber: PartyTaxNumber?
    public let phoneNumbers: [PartyPhoneNumber]?
    public let emailAddresses: [PartyEmail]?
    public let addresses: [PartyAddress]?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case authorisation = "_authorisation"
        case connection = "_connection"
        case user = "_user"
        case type, name, dob, addresses
        case taxNumber = "tax_number"
        case phoneNumbers = "phone_numbers"
        case emailAddresses = "email_addresses"
    }
}
