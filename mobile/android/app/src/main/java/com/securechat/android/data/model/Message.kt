package com.securechat.android.data.model

data class Message(
    val id: String,
    val chatId: String,
    val senderId: String,
    val ciphertext: String,
    val messageType: MessageType,
    val mediaRef: String?,
    val encryptedFileKey: String?,
    val ratchetKey: String?,
    val replyToId: String?,
    val forwardedFrom: String?,
    val reactions: Map<String, List<String>> = emptyMap(),
    val status: MessageStatus,
    val disappearingTimer: Int?,
    val serverTimestamp: String,
    val createdAt: String
)

enum class MessageType {
    TEXT, IMAGE, VIDEO, VOICE, FILE, LINK
}

enum class MessageStatus {
    SENT, DELIVERED, READ
}

data class Chat(
    val id: String,
    val type: ChatType,
    val name: String?,
    val icon: String?,
    val lastMessage: MessagePreview?,
    val unreadCount: Int,
    val participants: List<String>,
    val updatedAt: String
)

enum class ChatType { DIRECT, GROUP }

data class MessagePreview(
    val preview: String,
    val senderId: String,
    val timestamp: String,
    val status: MessageStatus
)
