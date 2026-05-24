package com.securechat.android.service

import android.app.Service
import android.content.Intent
import android.os.Binder
import android.os.IBinder
import kotlinx.coroutines.*
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import org.json.JSONObject

class WebSocketService : Service() {
    private val binder = LocalBinder()
    private var webSocket: WebSocket? = null
    private val scope = CoroutineScope(Dispatchers.IO + SupervisorJob())
    private val listeners = mutableListOf<WsListener>()
    private val client = OkHttpClient()

    interface WsListener {
        fun onMessageReceived(type: String, payload: JSONObject)
        fun onConnectionStateChanged(connected: Boolean)
    }

    inner class LocalBinder : Binder() {
        fun getService(): WebSocketService = this@WebSocketService
    }

    override fun onBind(intent: Intent?): IBinder = binder

    fun connect(token: String) {
        scope.launch {
            try {
                val request = Request.Builder()
                    .url("wss://ws.securechat.io/v1?token=$token")
                    .build()

                webSocket = client.newWebSocket(request, object : okhttp3.WebSocketListener() {
                    override fun onOpen(webSocket: WebSocket, response: Response) {
                        listeners.forEach { it.onConnectionStateChanged(true) }
                    }

                    override fun onMessage(webSocket: WebSocket, text: String) {
                        val json = JSONObject(text)
                        val type = json.getString("type")
                        val payload = json.optJSONObject("payload") ?: JSONObject()
                        listeners.forEach { it.onMessageReceived(type, payload) }
                    }

                    override fun onClosing(webSocket: WebSocket, code: Int, reason: String) {
                        webSocket.close(code, reason)
                    }

                    override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                        listeners.forEach { it.onConnectionStateChanged(false) }
                    }

                    override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                        listeners.forEach { it.onConnectionStateChanged(false) }
                    }
                })
            } catch (e: Exception) {
                listeners.forEach { it.onConnectionStateChanged(false) }
            }
        }
    }

    fun sendTyping(chatId: String) {
        send(JSONObject().apply {
            put("type", "typing.start")
            put("payload", JSONObject().apply { put("chat_id", chatId) })
        }.toString())
    }

    fun sendStopTyping(chatId: String) {
        send(JSONObject().apply {
            put("type", "typing.stop")
            put("payload", JSONObject().apply { put("chat_id", chatId) })
        }.toString())
    }

    fun addListener(listener: WsListener) {
        listeners.add(listener)
    }

    fun removeListener(listener: WsListener) {
        listeners.remove(listener)
    }

    private fun send(data: String) {
        webSocket?.send(data)
    }

    fun disconnect() {
        webSocket?.close(1000, "Client closing")
        webSocket = null
    }

    override fun onDestroy() {
        scope.cancel()
        disconnect()
        super.onDestroy()
    }
}
