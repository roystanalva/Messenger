import Foundation

struct User: Codable, Identifiable {
    let id: String
    let phoneHash: String
    let identityKey: String
    let signedPreKey: SignedPreKey
    let oneTimePreKeys: [OneTimePreKey]
    let profileName: String?
    let profilePicture: String?
    let status: String?
    let privacySettings: PrivacySettings
    let lastSeen: String?
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id = "user_id"
        case phoneHash = "phone_hash"
        case identityKey = "identity_key"
        case signedPreKey = "signed_pre_key"
        case oneTimePreKeys = "one_time_pre_keys"
        case profileName = "name"
        case profilePicture = "profile_picture"
        case status
        case privacySettings = "privacy_settings"
        case lastSeen = "last_seen"
        case createdAt = "created_at"
    }
}

struct SignedPreKey: Codable {
    let keyId: Int
    let key: String
    let signature: String
}

struct OneTimePreKey: Codable {
    let id: Int
    let key: String
}

struct PrivacySettings: Codable {
    var lastSeen: String = "everyone"
    var profilePhoto: String = "everyone"
    var status: String = "everyone"

    enum CodingKeys: String, CodingKey {
        case lastSeen = "last_seen"
        case profilePhoto = "profile_photo"
        case status
    }
}
