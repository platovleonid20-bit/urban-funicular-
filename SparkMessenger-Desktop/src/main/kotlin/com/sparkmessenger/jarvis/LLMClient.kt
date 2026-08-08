package com.sparkmessenger.jarvis

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * F01: клиент LLM — OpenAI-совместимый chat/completions.
 * Ключ хранится в SharedPreferences (демо); в проде — Android Keystore.
 */
class LLMClient {

    var baseURL: String = "https://api.openai.com/v1/chat/completions"
    var model: String = "gpt-4o-mini"
    var apiKey: String? = null
    var temperature: Double = 0.7
    var maxTokens: Int = 600

    val isConfigured: Boolean get() = !apiKey.isNullOrEmpty()

    fun setKey(key: String) { apiKey = key }

    /** Полный ответ модели: system-промт + история → текст. */
    suspend fun complete(messages: List<LLMMessage>, systemPrompt: String): String =
        withContext(Dispatchers.IO) {
            val all = listOf(LLMMessage("system", systemPrompt)) + messages
            val request = LLMRequest(model, all, temperature, false, maxTokens)
            val body = request.toJson()

            val conn = java.net.URL(baseURL).openConnection() as java.net.HttpURLConnection
            try {
                conn.requestMethod = "POST"
                conn.setRequestProperty("Content-Type", "application/json")
                conn.setRequestProperty("Accept", "application/json")
                conn.setRequestProperty("Authorization", "Bearer ${apiKey.orEmpty()}")
                conn.doOutput = true
                conn.connectTimeout = 20_000
                conn.readTimeout = 60_000
                conn.outputStream.use { it.write(body.toByteArray(Charsets.UTF_8)) }

                val code = conn.responseCode
                val stream = if (code in 200..299) conn.inputStream else conn.errorStream
                val raw = stream?.bufferedReader(Charsets.UTF_8)?.use { it.readText() }.orEmpty()

                if (code !in 200..299) {
                    throw IllegalStateException("Сервер LLM вернул ошибку $code: $raw")
                }
                parseContent(raw) ?: throw IllegalStateException("Пустой ответ LLM")
            } finally {
                conn.disconnect()
            }
        }

    private fun parseContent(raw: String): String? {
        val json = org.json.JSONObject(raw)
        val choices = json.optJSONArray("choices") ?: return null
        if (choices.length() == 0) return null
        val msg = choices.getJSONObject(0).optJSONObject("message") ?: return null
        return msg.optString("content").takeIf { it.isNotEmpty() }
    }
}

/** Сообщение для LLM (OpenAI-совместимый формат chat/completions). */
data class LLMMessage(val role: String, val content: String)

/** Тело запроса к chat/completions. */
data class LLMRequest(
    val model: String,
    val messages: List<LLMMessage>,
    val temperature: Double,
    val stream: Boolean,
    val max_tokens: Int
) {
    fun toJson(): String {
        val msgs = org.json.JSONArray()
        messages.forEach { m -> msgs.put(org.json.JSONObject().put("role", m.role).put("content", m.content)) }
        return org.json.JSONObject()
            .put("model", model)
            .put("messages", msgs)
            .put("temperature", temperature)
            .put("stream", stream)
            .put("max_tokens", max_tokens)
            .toString()
    }
}
