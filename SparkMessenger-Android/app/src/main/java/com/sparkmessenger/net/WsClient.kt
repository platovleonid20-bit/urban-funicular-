package com.sparkmessenger.net

import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.Response
import okhttp3.WebSocket
import okhttp3.WebSocketListener
import org.json.JSONObject

/** WebSocket-клиент: реальное время — входящие сообщения, статусы, онлайн. */
class WsClient(private val serverUrl: String, private val token: String) {

    interface Listener {
        fun onMessage(m: RMessage)
        fun onRead(by: String)
        fun onPresence(username: String, online: Boolean)
        fun onConnected()
        fun onDisconnected(reason: String?)
    }

    private var ws: WebSocket? = null
    private val client = OkHttpClient()

    fun connect(listener: Listener) {
        val base = serverUrl.trimEnd('/').replaceFirst("http", "ws")
        val req = Request.Builder().url("$base/?token=$token").build()
        ws = client.newWebSocket(req, object : WebSocketListener() {
            override fun onOpen(webSocket: WebSocket, response: Response) {
                listener.onConnected()
            }
            override fun onMessage(webSocket: WebSocket, text: String) {
                runCatching { JSONObject(text) }.onSuccess { o ->
                    when (o.optString("type")) {
                        "msg" -> listener.onMessage(RMessage(
                            o.getString("id"), o.getString("from"), o.getString("to"),
                            o.getString("text"), o.getLong("ts"), "read"))
                        "read" -> listener.onRead(o.optString("by"))
                        "presence" -> listener.onPresence(o.getString("username"), o.getBoolean("online"))
                        "error" -> listener.onDisconnected(o.optString("message"))
                    }
                }
            }
            override fun onFailure(webSocket: WebSocket, t: Throwable, response: Response?) {
                listener.onDisconnected(t.message ?: "Соединение потеряно")
            }
            override fun onClosed(webSocket: WebSocket, code: Int, reason: String) {
                listener.onDisconnected(reason)
            }
        })
    }

    fun sendMessage(to: String, text: String) {
        ws?.send(JSONObject().put("type", "msg").put("to", to).put("text", text).toString())
    }

    fun markRead(from: String) {
        ws?.send(JSONObject().put("type", "read").put("from", from).toString())
    }

    fun close() {
        runCatching { ws?.close(1000, null) }
        ws = null
    }
}
