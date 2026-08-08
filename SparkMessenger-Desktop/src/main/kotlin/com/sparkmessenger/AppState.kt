package com.sparkmessenger

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.sparkmessenger.net.ApiClient
import com.sparkmessenger.net.ApiException
import com.sparkmessenger.net.RMessage
import com.sparkmessenger.net.RUser
import com.sparkmessenger.net.WsClient
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * Центральное состояние мессенджера: авторизация, контакты, переписка,
 * WebSocket-соединение. Все данные — реальные, с сервера.
 */
class AppState() {

    private val prefs = KVStore("spark")
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)

    init {
        // Миграция: если раньше сохранился эмуляторный адрес Android — на ПК он не работает
        if (prefs.getString("serverUrl", null) == "http://10.0.2.2:8080") {
            prefs.putString("serverUrl", "http://localhost:8080")
        }
    }

    // ---- состояние (наблюдаемое Compose) ----
    // На ПК сервер по умолчанию localhost; если ранее сохранился эмуляторный адрес
    // Android (10.0.2.2) — заменяем его, иначе на реальном ПК будет timeout.
    var serverUrl by mutableStateOf(prefs.getString("serverUrl", "http://localhost:8080")!!)
        private set
    var token by mutableStateOf(prefs.getString("token", null))
        private set
    var me by mutableStateOf<RUser?>(null)
        private set
    var contacts by mutableStateOf<List<RUser>>(emptyList())
        private set
    var messagesByPeer by mutableStateOf<Map<String, List<RMessage>>>(emptyMap())
        private set
    var unread by mutableStateOf<Map<String, Int>>(emptyMap())
        private set
    var wsConnected by mutableStateOf(false)
        private set
    var busy by mutableStateOf(false)
        private set
    var error by mutableStateOf<String?>(null)
        private set

    /** Открытый в данный момент чат (peer username) — для mark-read. */
    var openPeer by mutableStateOf<String?>(null)
        private set

    private var ws: WsClient? = null
    private val api: ApiClient get() = ApiClient(serverUrl)

    // ===================== Авторизация =====================

    suspend fun register(username: String, displayName: String, bio: String): Boolean {
        busy = true; error = null
        return try {
            val o = api.register(username, displayName, bio)
            applyAuth(o.getString("token"), o.getJSONObject("user"))
            true
        } catch (e: ApiException) { error = e.message; false }
        catch (e: java.net.ConnectException) {
            error = "Не удалось подключиться к серверу ($serverUrl).\nПроверьте, что сервер запущен, и адрес верный."
            false
        }
        catch (e: java.net.SocketTimeoutException) {
            error = "Сервер не отвечает ($serverUrl).\nПроверьте адрес и что сервер запущен."
            false
        }
        catch (e: java.net.UnknownHostException) {
            error = "Неверный адрес сервера: $serverUrl"
            false
        }
        catch (e: Exception) { error = "Ошибка сети: ${e.message ?: e.javaClass.simpleName}"; false }
        finally { busy = false }
    }

    suspend fun login(username: String): Boolean {
        busy = true; error = null
        return try {
            val o = api.login(username)
            applyAuth(o.getString("token"), o.getJSONObject("user"))
            true
        } catch (e: ApiException) { error = e.message; false }
        catch (e: java.net.ConnectException) {
            error = "Не удалось подключиться к серверу ($serverUrl).\nПроверьте, что сервер запущен, и адрес верный."
            false
        }
        catch (e: java.net.SocketTimeoutException) {
            error = "Сервер не отвечает ($serverUrl).\nПроверьте адрес и что сервер запущен."
            false
        }
        catch (e: java.net.UnknownHostException) {
            error = "Неверный адрес сервера: $serverUrl"
            false
        }
        catch (e: Exception) { error = "Ошибка сети: ${e.message ?: e.javaClass.simpleName}"; false }
        finally { busy = false }
    }

    private fun applyAuth(newToken: String, userObj: org.json.JSONObject) {
        token = newToken
        prefs.putString("token", newToken)
        me = RUser(userObj.getString("username"), userObj.getString("displayName"),
            userObj.optString("bio"), userObj.optBoolean("online"), userObj.optLong("lastSeen"))
        connectWs()
        scope.launch { loadContacts(); refreshMe() }
    }

    /** Восстановление сессии при перезапуске приложения (токен уже сохранён). */
    fun restoreSession() {
        val t = token ?: return
        if (me != null) return
        connectWs()
        scope.launch { refreshMe(); loadContacts() }
    }

    fun logout() {
        ws?.close(); ws = null
        wsConnected = false
        token = null; me = null
        contacts = emptyList(); messagesByPeer = emptyMap(); unread = emptyMap()
        prefs.remove("token")
    }

    fun changeServerUrl(url: String) {
        var u = url.trim()
        // Нормализация: если пользователь ввёл без http:// — добавляем автоматически,
        // иначе OkHttp бросит IllegalArgumentException (краш приложения).
        if (u.isNotEmpty() && !u.startsWith("http://") && !u.startsWith("https://")) {
            u = "http://$u"
        }
        serverUrl = u.trimEnd('/')
        prefs.putString("serverUrl", serverUrl)
    }

    fun prefs() = prefs

    fun clearLocalMessages() {
        messagesByPeer = emptyMap()
        unread = emptyMap()
    }

    private suspend fun refreshMe() {
        runCatching {
            val o = api.requestMe(token!!)
            me = RUser(o.getString("username"), o.getString("displayName"),
                o.optString("bio"), o.optBoolean("online"), o.optLong("lastSeen"))
        }
    }

    // ===================== Контакты =====================

    suspend fun loadContacts() {
        val t = token ?: return
        runCatching { contacts = api.contacts(t) }
    }

    suspend fun searchUsers(q: String): List<RUser> {
        val t = token ?: return emptyList()
        return runCatching { api.search(t, q) }.getOrDefault(emptyList())
    }

    suspend fun addContact(username: String): Boolean {
        val t = token ?: return false
        return try { api.addContact(t, username); loadContacts(); true }
        catch (e: ApiException) { error = e.message; false }
    }

    suspend fun updateProfile(displayName: String? = null, bio: String? = null) {
        val t = token ?: return
        runCatching { api.updateMe(t, displayName, bio) }
        refreshMe()
    }

    // ===================== Переписка =====================

    suspend fun loadHistory(peer: String) {
        val t = token ?: return
        val list = runCatching { api.history(t, peer) }.getOrDefault(emptyList())
        messagesByPeer = messagesByPeer + (peer to list)
    }

    fun openChat(peer: String) {
        openPeer = peer
        unread = unread + (peer to 0)
        ws?.markRead(peer)
        markLocalRead(peer)
    }

    fun closeChat() { openPeer = null }

    fun sendMessage(peer: String, text: String) {
        val t = text.trim()
        if (t.isEmpty()) return
        ws?.sendMessage(peer, t)
        val mine = me?.username ?: return
        val msg = RMessage(id = "local-${System.currentTimeMillis()}", from = mine,
            to = peer, text = t, ts = System.currentTimeMillis(), status = "delivered")
        messagesByPeer = messagesByPeer + (peer to (messagesByPeer[peer] ?: emptyList()) + msg)
    }

    private fun markLocalRead(peer: String) {
        val list = messagesByPeer[peer] ?: return
        messagesByPeer = messagesByPeer + (peer to list.map {
            if (it.from != me?.username && it.status != "read") it.copy(status = "read") else it
        })
    }

    // ===================== WebSocket =====================

    private fun connectWs() {
        val t = token ?: return
        ws?.close()
        runCatching {
            val client = WsClient(serverUrl, t)
            ws = client
            client.connect(object : WsClient.Listener {
                override fun onConnected() { wsConnected = true }
                override fun onDisconnected(reason: String?) { wsConnected = false }
                override fun onMessage(m: RMessage) {
                scope.launch {
                    val peer = if (m.from == me?.username) m.to else m.from
                    val list = messagesByPeer[peer] ?: run {
                        loadHistory(peer); messagesByPeer[peer] ?: emptyList()
                    }
                    if (list.none { it.id == m.id }) {
                        messagesByPeer = messagesByPeer + (peer to list + m)
                    }
                    if (m.from != me?.username && peer != openPeer) {
                        unread = unread + (peer to (unread[peer] ?: 0) + 1)
                    }
                    if (m.from != me?.username && peer == openPeer) {
                        ws?.markRead(peer)
                        markLocalRead(peer)
                    }
                }
            }
            override fun onRead(by: String) {
                scope.launch {
                    val list = messagesByPeer[by] ?: return@launch
                    messagesByPeer = messagesByPeer + (by to list.map { it.copy(status = "read") })
                }
            }
            override fun onPresence(username: String, online: Boolean) {
                scope.launch {
                    contacts = contacts.map {
                        if (it.username == username) it.copy(online = online) else it
                    }
                }
            }
          })
          }
      }
  }
