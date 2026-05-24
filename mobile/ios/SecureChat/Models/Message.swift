import Foundation

struct Message: Codable, Identifiable {
    let id: String
    let chatId: String
    let senderId: String
    let ciphertext: String
    let messageType: MessageType
    let mediaRef: String?
    let encryptedFileKey: String?
    let ratchetKey: String?
    let replyToId: String?
    let forwardedFrom: String?
    let reactions: [String: [String]]
    let status: MessageStatus
    let disappearingTimer: Int?
    let serverTimestamp: String
    let createdAt: String

    enum CodingKeys: String, CodingKey {
        case id = "message_id"
        case chatId = "chat_id"
        case senderId = "sender_id"
        case ciphertext
        case messageType = "message_type"
        case mediaRef = "media_ref"
        case encryptedFileKey = "encrypted_file_key"
        case ratchetKey = "ratchet_key"
        case replyToId = "reply_to_id"
        case forwardedFrom = "forwarded_from"
        case reactions
        case status
        case disappearingTimer = "disappearing_timer"
        case serverTimestamp = "server_timestamp"
        case createdAt = "created_at"
    }
}

enum MessageType: String, Codable {
    case text, image, video, voice, file, link
}

enum MessageStatus: String, Codable {
    case sent, delivered, read
}

struct Chat: Codable, Identifiable {
    let id: String
    let type: ChatType
    let name: String?
    let icon: String?
    let lastMessage: MessagePreview?
    let unreadCount: Int
    let updatedAt: String

    enum CodingKeys: String, CodingKey {
        case id = "chat_id"
        case type
        case name
        case icon
        case lastMessage = "last_message"
        case unreadCount = "unread_count"
        case updatedAt = "updated_at"
    }
}

enum ChatType: String, Codable {
    case direct, group
}

struct MessagePreview: Codable {
    let preview: String
    let senderId: String
    let timestamp: String
    let status: MessageStatus

    enum CodingKeys: String, CodingKey {
        case preview
        case senderId = "sender_id"
        case timestamp
        case status
    }
}
