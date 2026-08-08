package com.sparkmessenger

import org.json.JSONObject
import java.io.File

/**
 * Desktop-аналог SharedPreferences: простое файловое KV-хранилище.
 * Данные — JSON в каталоге пользователя (~/.sparkmessenger/<name>.json).
 */
class KVStore(private val name: String) {

    private val dir = File(System.getProperty("user.home"), ".sparkmessenger")
    private val file = File(dir, "$name.json")
    private var data: JSONObject = load()

    private fun load(): JSONObject {
        return try {
            if (file.exists()) JSONObject(file.readText()) else JSONObject()
        } catch (_: Exception) {
            JSONObject()
        }
    }

    @Synchronized
    private fun save() {
        try {
            dir.mkdirs()
            file.writeText(data.toString())
        } catch (_: Exception) { /* не критично для сессии */ }
    }

    @Synchronized
    fun getString(key: String, def: String? = null): String? =
        if (data.has(key)) data.getString(key) else def

    @Synchronized
    fun putString(key: String, value: String) {
        data.put(key, value)
        save()
    }

    @Synchronized
    fun getBoolean(key: String, def: Boolean = false): Boolean =
        if (data.has(key)) data.getBoolean(key) else def

    @Synchronized
    fun putBoolean(key: String, value: Boolean) {
        data.put(key, value)
        save()
    }

    @Synchronized
    fun contains(key: String): Boolean = data.has(key)

    @Synchronized
    fun remove(key: String) {
        data.remove(key)
        save()
    }
}
