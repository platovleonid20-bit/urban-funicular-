package com.sparkmessenger.jarvis

import com.sparkmessenger.KVStore
import com.sparkmessenger.jarvis.skills.SafetySkill
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/**
 * Оркестратор агента Jarvis: цикл Analyze → Plan → Act → Verify → Respond.
 *
 * Скиллы исполняются офлайн (без LLM), при нераспознанном запросе — фолбэк в LLM (F01).
 */
class JarvisAgent() {

    private val store = KVStore("jarvis")

    val agentContext: SkillContext = SkillContext(
        reminders = JarvisReminderStore(store),
        memory = JarvisMemoryStore(store),
        scheduler = MessageScheduler(store)
    )
    val registry: SkillRegistry = SkillRegistry.makeDefault(store)
    val llm: LLMClient = LLMClient()

    /** Точка входа: сырой текст пользователя → готовый ответ агента (офлайн, без LLM). */
    fun respond(input: String): JarvisResponse = offlineRespond(input).first

    /** Асинхронная точка входа (F01): офлайн-скиллы, а если запрос не распознан — LLM. */
    suspend fun respond(input: String, history: List<LLMMessage> = emptyList()): JarvisResponse =
        withContext(Dispatchers.Main) {
            val text = input.trim()
            val outcome = offlineRespond(text)

            if (outcome.second || text.isEmpty()) {
                return@withContext outcome.first
            }

            if (!llm.isConfigured) {
                return@withContext outcome.first
            }

            runCatching {
                llm.complete(messages = history, systemPrompt = JarvisSystemPrompt.text)
            }.getOrNull()?.let { llmText ->
                JarvisResponse(
                    text = llmText,
                    suggestions = emptyList(),
                    skillID = "llm"
                )
            } ?: outcome.first
        }

    // MARK: - Офлайн-цикл Analyze → Plan → Act → Verify → Respond

    private fun offlineRespond(input: String): Pair<JarvisResponse, Boolean> {
        val text = input.trim()

        if (text.isEmpty()) {
            return greetingResponse() to false
        }

        // 1. ANALYZE — приветствие и ожидающие подтверждения.
        if (isGreeting(text)) {
            return greetingResponse() to true
        }
        handlePendingConfirmation(text)?.let {
            return it to true
        }

        // 2. PLAN — выбор скилла по триггерам (intent routing).
        val skill = registry.bestSkill(text) ?: return fallbackResponse() to false

        // 3. ACT — выполнение скилла.
        val output = skill.execute(text, agentContext)

        // 4. VERIFY — форматирование под вид скилла.
        val response = format(skill = skill, output = output)

        // 5. RESPOND + учёт использования (для F33).
        agentContext.memory.recordUsage(skill.id)
        return response to true
    }

    // MARK: - ANALYZE: приветствие

    private val greetingWords = listOf("привет", "здравств", "здаров", "хай", "hello", "hi", "добрый", "доброе", "добрый день", "ку")

    private fun isGreeting(text: String): Boolean {
        val lower = text.lowercase()
        if (lower.length > 40) return false
        return greetingWords.any { lower.contains(it) }
    }

    private fun greetingResponse(): JarvisResponse =
        JarvisResponse(
            text = "Привет! Я Jarvis 👋 На связи. Умею искать по переписке, резюмировать чаты, писать сообщения, переводить, создавать напоминания, планировать день и заботиться о безопасности.",
            suggestions = listOf("Написать сообщение", "Создать напоминание", "Что ты умеешь?"),
            skillID = "greeting"
        )

    // MARK: - ANALYZE: подтверждения

    /** Если скилл оставил ожидающее подтверждение — обрабатываем «да» / «нет». */
    private fun handlePendingConfirmation(input: String): JarvisResponse? {
        val pending = agentContext.pendingConfirmation ?: return null

        val lower = input.lowercase()
        val words = lower.split(Regex("\\W+")).filter { it.isNotEmpty() }

        val cancels = listOf("нет", "отмена", "отменить")
        if (words.any { cancels.contains(it) } || lower.contains("не надо") || lower.contains("не нужно") || lower.contains("отменя")) {
            agentContext.pendingConfirmation = null
            return JarvisResponse(
                text = "Отменил. Ничего не менял.",
                suggestions = listOf("Что ты умеешь?"),
                skillID = "agent.cancel"
            )
        }

        val confirms = listOf("да", "ок", "окей", "ага", "угу", "согласен", "конечно", "подтверди", "подтверждаю", "примени", "применяй", "давай", "yes")
        if (words.any { confirms.contains(it) } || lower.contains("подтверд")) {
            agentContext.pendingConfirmation = null
            pending.apply()
            return JarvisResponse(
                text = "✅ Готово: ${pending.summary}",
                suggestions = listOf("Что дальше?"),
                skillID = "agent.confirm"
            )
        }
        return null
    }

    // MARK: - VERIFY + RESPOND

    private fun format(skill: JarvisSkill, output: SkillOutput): JarvisResponse =
        when (skill.id) {
            "assistant", "safety" -> JarvisResponse(output.text, output.suggestions, skill.id)
            else -> JarvisResponse(
                text = "✅ Сделано: ${skill.title}\n📌 Результат:\n${output.text}",
                suggestions = output.suggestions,
                skillID = skill.id
            )
        }

    private fun fallbackResponse(): JarvisResponse {
        val lines = registry.allSkills.joinToString("\n") { "• ${it.icon} ${it.title} — ${it.summary}" }
        return JarvisResponse(
            text = "Не уверен, что понял запрос. Вот что я умею:\n\n$lines\n\nУточни задачу — возьмусь сразу.",
            suggestions = listOf("Написать сообщение", "Создать напоминание", "Что ты умеешь?"),
            skillID = "assistant"
        )
    }
}
