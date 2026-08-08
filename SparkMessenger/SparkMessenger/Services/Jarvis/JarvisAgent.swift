import Foundation

/// Оркестратор агента Jarvis: цикл Analyze → Plan → Act → Verify → Respond.
///
/// Сейчас скиллы исполняются офлайн (без LLM), но интерфейс тот же, что и у
/// function calling: при подключении живой модели этот класс станет тонким
/// диспетчером между ответом LLM и вызовами скиллов (см. Jarvis-Master-Prompt.md).
@MainActor
final class JarvisAgent {
    let context: SkillContext
    let registry: SkillRegistry
    /// LLM-клиент (F01): подключается, когда офлайн-скиллы не распознали запрос.
    let llm: LLMClient

    init(context: SkillContext = SkillContext(), registry: SkillRegistry? = nil, llm: LLMClient = LLMClient()) {
        self.context = context
        self.registry = registry ?? .makeDefault()
        self.llm = llm
    }

    /// Точка входа: сырой текст пользователя → готовый ответ агента (офлайн, без LLM).
    func respond(to input: String) -> JarvisResponse {
        offlineRespond(to: input).response
    }

    /// Асинхронная точка входа (F01): офлайн-скиллы, а если запрос не распознан —
    /// запрос уходит в LLM. `history` — последние сообщения диалога для контекста модели.
    func respond(to input: String, history: [JarvisMessage] = []) async -> JarvisResponse {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let outcome = offlineRespond(to: text)

        // Скилл справился сам (или ввод пустой) — возвращаем офлайн-ответ.
        if outcome.handled || text.isEmpty {
            return outcome.response
        }

        // Запрос не распознан: пробуем LLM (F01). Без ключа — обычный fallback.
        guard llm.isConfigured else {
            return outcome.response
        }

        var llmMessages = history
            .suffix(10)
            .map { LLMMessage(role: $0.isFromUser ? "user" : "assistant", content: $0.content) }
        llmMessages.append(LLMMessage(role: "user", content: text))

        do {
            let answer = try await llm.complete(messages: llmMessages, systemPrompt: JarvisSystemPrompt.text)
            let cleaned = answer.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { return outcome.response }
            context.memory.recordUsage(skillID: "llm")
            return JarvisResponse(text: cleaned, suggestions: [], skillID: "llm")
        } catch {
            return outcome.response
        }
    }

    /// Офлайн-цикл Analyze → Plan → Act → Verify → Respond.
    /// Возвращает ответ и флаг: запрос обработан скиллом или это fallback.
    private func offlineRespond(to input: String) -> (response: JarvisResponse, handled: Bool) {
        let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            return (JarvisResponse(
                text: "Слушаю. Что нужно сделать?",
                suggestions: ["Что ты умеешь?", "Написать сообщение", "Напоминание"],
                skillID: "assistant"
            ), false)
        }

        // 1. ANALYZE — приветствие и ожидающие подтверждения.
        if isGreeting(text) {
            return (greetingResponse(text), true)
        }
        if let outcome = handlePendingConfirmation(text) {
            return (outcome, true)
        }

        // 2. PLAN — выбор скилла по триггерам (intent routing).
        guard let skill = registry.bestSkill(for: text) else {
            return (fallbackResponse(), false)
        }

        // 3. ACT — выполнение скилла.
        let output = skill.execute(text, context: context)

        // 4. VERIFY — результат не должен быть пустым.
        guard !output.text.isEmpty else {
            return (fallbackResponse(), false)
        }

        // Учёт вызова для экрана «Скиллы Jarvis» (F33).
        context.memory.recordUsage(skillID: skill.id)

        // 5. RESPOND — оформление по формату мастер-промта (✅ / 📌 / 💡).
        return (format(skill: skill, output: output), true)
    }

    // MARK: - Отдельные сценарии

    private func isGreeting(_ text: String) -> Bool {
        let lower = text.lowercased()
        let words = Set(lower.components(separatedBy: .alphanumerics.inverted).filter { !$0.isEmpty })
        for short in ["ку", "хай", "hi", "hello", "здорово", "салют"] where words.contains(short) {
            return true
        }
        for phrase in ["привет", "здравствуй", "здравствуйте", "добрый день", "добрый вечер", "доброе утро"] where lower.contains(phrase) {
            return true
        }
        return false
    }

    private func greetingResponse(_ text: String) -> JarvisResponse {
        let lower = text.lowercased()
        if lower.contains("как дела") || lower.contains("как ты") {
            return JarvisResponse(
                text: "Привет! У меня всё отлично 💪 А у тебя как?",
                suggestions: ["Отлично!", "Есть задача", "Что ты умеешь?"],
                skillID: "greeting"
            )
        }
        return JarvisResponse(
            text: "Привет! Я Jarvis 👋 На связи.",
            suggestions: ["Написать сообщение", "Создать напоминание", "Что ты умеешь?"],
            skillID: "greeting"
        )
    }

    /// Если скилл оставил ожидающее подтверждение — обрабатываем «да» / «нет».
    private func handlePendingConfirmation(_ input: String) -> JarvisResponse? {
        guard let pending = context.pendingConfirmation else { return nil }

        let lower = input.lowercased()
        let words = lower.components(separatedBy: .alphanumerics.inverted).filter { !$0.isEmpty }

        let cancels = ["нет", "отмена", "отменить"]
        if words.contains(where: { cancels.contains($0) }) || lower.contains("не надо") || lower.contains("не нужно") || lower.contains("отменя") {
            context.pendingConfirmation = nil
            return JarvisResponse(
                text: "Отменил. Ничего не менял.",
                suggestions: ["Что ты умеешь?"],
                skillID: "agent.cancel"
            )
        }

        let confirms = ["да", "ок", "окей", "ага", "угу", "согласен", "конечно", "подтверди", "подтверждаю", "примени", "применяй", "давай", "yes"]
        if words.contains(where: { confirms.contains($0) }) || lower.contains("подтверд") {
            context.pendingConfirmation = nil
            pending.apply()
            return JarvisResponse(
                text: "✅ Готово: \(pending.summary)",
                suggestions: ["Что дальше?"],
                skillID: "agent.confirm"
            )
        }
        return nil
    }

    private func fallbackResponse() -> JarvisResponse {
        let lines = registry.allSkills
            .map { "• \($0.icon) \($0.title) — \($0.summary)" }
            .joined(separator: "\n")
        return JarvisResponse(
            text: "Не уверен, что понял запрос. Вот что я умею:\n\n\(lines)\n\nУточни задачу — возьмусь сразу.",
            suggestions: ["Написать сообщение", "Создать напоминание", "Что ты умеешь?"],
            skillID: "assistant"
        )
    }

    private func format(skill: JarvisSkill, output: SkillOutput) -> JarvisResponse {
        switch skill.id {
        case "assistant", "safety":
            return JarvisResponse(text: output.text, suggestions: output.suggestions, skillID: skill.id)
        default:
            return JarvisResponse(
                text: "✅ Сделано: \(skill.title)\n📌 Результат:\n\(output.text)",
                suggestions: output.suggestions,
                skillID: skill.id
            )
        }
    }
}
