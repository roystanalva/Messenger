package com.securechat.android.data.repository

import com.securechat.android.data.model.Message
import com.securechat.android.data.model.Chat
import com.securechat.android.data.model.ChatType
import com.securechat.android.data.model.MessageStatus
import com.securechat.android.data.model.MessageType
import org.json.JSONArray
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.util.UUID

class MessageRepository(private val baseUrl: String, private val tokenProvider: () -> String?) {

    fun getChats(): List<Chat> {
        val response = authenticatedGet("$baseUrl/chats") ?: return emptyList()
        val arr = JSONArray(response)
        return (0 until arr.length()).map { i ->
            val obj = arr.getJSONObject(i)
            Chat(
                id = obj.getString("chat_id"),
                type = ChatType.valueOf(obj.getString("type").uppercase()),
                name = obj.optString("name", null),
                icon = null,
                lastMessage = null,
                unreadCount = obj.optInt("unread_count", 0),
                participants = emptyList(),
                updatedAt = obj.getString("updated_at")
            )
        }
    }

    fun getMessages(chatId: String, limit: Int = 50, before: String? = null): List<Message> {
        val queryParams = mutableListOf("limit=$limit")
        before?.let { queryParams.add("before=$it") }
        val query = queryParams.joinToString("&")
        val response = authenticatedGet("$baseUrl/messages/$chatId?$query") ?: return emptyList()
        val obj = JSONObject(response)
        val arr = obj.getJSONArray("messages")
        return (0 until arr.length()).map { i ->
            val msg = arr.getJSONObject(i)
            Message(
                id = msg.getString("message_id"),
                chatId = chatId,
                senderId = msg.getString("sender_id"),
                ciphertext = msg.getString("ciphertext"),
                messageType = MessageType.valueOf(msg.optString("message_type", "TEXT").uppercase()),
                mediaRef = msg.optString("media_ref", null),
                encryptedFileKey = msg.optString("encrypted_file_key", null),
                ratchetKey = msg.optString("ratchet_key", null),
                replyToId = msg.optString("reply_to_id", null),
                forwardedFrom = msg.optString("forwarded_from", null),
                reactions = emptyMap(),
                status = MessageStatus.valueOf(msg.optString("status", "SENT").uppercase()),
                disappearingTimer = if (msg.has("disappearing_timer")) msg.optInt("disappearing_timer") else null,
                serverTimestamp = msg.getString("server_timestamp"),
                createdAt = msg.getString("created_at")
            )
        }
    }

    fun sendMessage(chatId: String, ciphertext: String, messageType: MessageType): String? {
        val body = JSONObject().apply {
            put("chat_id", chatId)
            put("ciphertext", ciphertext)
            put("message_type", messageType.name.lowercase())
        }
        return authenticatedPost("$baseUrl/messages/send", body.toString())
    }

    fun acknowledgeMessage(messageId: String, status: MessageStatus): Boolean {
        val body = JSONObject().apply {
            put("message_id", messageId)
            put("status", status.name.lowercase())
        }
        return authenticatedPost("$baseUrl/messages/ack", body.toString()) != null
    }

    private fun authenticatedGet(url: String): String? {
        val token = tokenProvider() ?: return null
        val conn = URL(url).openConnection() as HttpURLConnection
        conn.requestMethod = "GET"
        conn.setRequestProperty("Authorization", "Bearer $token")
        conn.setRequestProperty("Content-Type", "application/json")
        return try {
            conn.inputStream.bufferedReader().readText()
        } catch (e: Exception) {
            null
        } finally {
            conn.disconnect()
        }
    }

    private fun authenticatedPost(url: String, body: String): String? {
        val token = tokenProvider() ?: return null
        val conn = URL(url).openConnection() as HttpURLConnection
        conn.requestMethod = "POST"
        conn.setRequestProperty("Authorization", "Bearer $token")
        conn.setRequestProperty("Content-Type", "application/json")
        conn.doOutput = true
        try {
            conn.outputStream.write(body.toByteArray())
            return conn.inputStream.bufferedReader().readText()
        } catch (e: Exception) {
            return null
        } finally {
            conn.disconnect()
        }
    }
}
