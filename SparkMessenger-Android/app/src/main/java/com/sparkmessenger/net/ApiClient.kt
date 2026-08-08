package com.sparkmessenger.net

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import org.json.JSONArray
import org.json.JSONObject

/** REST-клиент к серверу SparkMessenger. */
class ApiClient(private val serverUrl: String) {

    private val client = OkHttpClient()
    private val jsonType = "application/json; charset=utf-8".toMediaType()

    private fun request(method: String, path: String, token: String?, bodyObj: JSONObject?): JSONObject {
        val builder = Request.Builder().url(serverUrl.trimEnd('/') + path)
        if (bodyObj != null) builder.method(method, bodyObj.toString().toRequestBody(jsonType))
        else builder.method(method, null)
        if (token != null) builder.header("Authorization", "Bearer $token")
        client.newCall(builder.build()).execute().use { resp ->
            val text = resp.body?.string() ?: "{}"
            val obj = runCatching { JSONObject(text) }.getOrDefault(JSONObject())
            if (!resp.isSuccessful) throw ApiException(obj.optString("error", "Ошибка сети (${resp.code})"))
            return obj
        }
    }

    suspend fun register(username: String, displayName: String, bio: String = "") =
        withContext(Dispatchers.IO) {
            request("POST", "/api/register", null, JSONObject()
                .put("username", username).put("displayName", displayName).put("bio", bio))
        }

    suspend fun login(username: String) = withContext(Dispatchers.IO) {
        request("POST", "/api/login", null, JSONObject().put("username", username))
    }

    suspend fun requestMe(token: String) = withContext(Dispatchers.IO) {
        request("GET", "/api/me", token, null)
    }

    suspend fun updateMe(token: String, displayName: String? = null, bio: String? = null) =
        withContext(Dispatchers.IO) {
            val o = JSONObject()
            if (displayName != null) o.put("displayName", displayName)
            if (bio != null) o.put("bio", bio)
            request("POST", "/api/me", token, o)
        }

    suspend fun search(token: String, q: String): List<RUser> = withContext(Dispatchers.IO) {
        val o = request("GET", "/api/users/search?q=" + java.net.URLEncoder.encode(q, "UTF-8"), token, null)
        parseUsers(o.getJSONArray("users"))
    }

    suspend fun contacts(token: String): List<RUser> = withContext(Dispatchers.IO) {
        val o = request("GET", "/api/contacts", token, null)
        parseUsers(o.getJSONArray("users"))
    }

    suspend fun addContact(token: String, username: String): RUser = withContext(Dispatchers.IO) {
        val o = request("POST", "/api/contacts", token, JSONObject().put("username", username))
        val u = o.getJSONObject("user")
        RUser(u.getString("username"), u.getString("displayName"), u.optString("bio"), u.optBoolean("online"), u.optLong("lastSeen"))
    }

    suspend fun history(token: String, with: String): List<RMessage> = withContext(Dispatchers.IO) {
        val o = request("GET", "/api/history?with=" + java.net.URLEncoder.encode(with, "UTF-8"), token, null)
        val arr = o.getJSONArray("messages")
        (0 until arr.length()).map { i ->
            val m = arr.getJSONObject(i)
            RMessage(m.getString("id"), m.getString("from"), m.getString("to"),
                m.getString("text"), m.getLong("ts"), m.optString("status", "delivered"))
        }
    }

    private fun parseUsers(arr: JSONArray): List<RUser> = (0 until arr.length()).map { i ->
        val u = arr.getJSONObject(i)
        RUser(u.getString("username"), u.getString("displayName"), u.optString("bio"),
            u.optBoolean("online"), u.optLong("lastSeen"))
    }
}
