import Foundation
import SwiftUI
import Combine

struct JarvisMessage: Identifiable {
    let id = UUID()
    let content: String
    let isFromUser: Bool
    let timestamp: Date
    var suggestions: [String]

    init(_ content: String, isFromUser: Bool, suggestions: [String] = []) {
        self.content = content
        self.isFromUser = isFromUser
        self.timestamp = Date()
        self.suggestions = suggestions
    }
}

@MainActor
class JarvisViewModel: ObservableObject {
    @Published var messages: [JarvisMessage] = []
    @Published var isListening = false
    @Published var isThinking = false
    @Published var statusText = "Готов помочь"

    private var cancellables = Set<AnyCancellable>()

    /// Ядро агента: реестр скиллов + цикл Analyze → Plan → Act → Verify → Respond.
    private let agent = JarvisAgent()

    /// Реестр скиллов и память — для экрана «Скиллы Jarvis» (F33).
    var registry: SkillRegistry { agent.registry }
    var memory: JarvisMemoryStore { agent.context.memory }

    /// Настроен ли LLM (F01).
    var isLLMConfigured: Bool { agent.llm.isConfigured }

    /// Сохранить/очистить API-ключ LLM (F01). Пустая строка — удалить ключ.
    func setLLMKey(_ key: String) {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            agent.llm.clearKey()
        } else {
            agent.llm.saveKey(trimmed)
        }
    }

    struct QuickAction: Identifiable {
        let id = UUID()
        let icon: String
        let title: String
        let prompt: String
    }

    static let quickActions: [QuickAction] = [
        QuickAction(icon: "pencil.and.outline", title: "Написать сообщение", prompt: "Помоги написать вежливое сообщение"),
        QuickAction(icon: "bell.fill", title: "Создать напоминание", prompt: "Создай напоминание на завтра"),
        QuickAction(icon: "magnifyingglass", title: "Поиск информации", prompt: "Найди информацию о"),
        QuickAction(icon: "gear", title: "Настройки", prompt: "Помоги настроить приватность"),
        QuickAction(icon: "face.smiling.fill", title: "Подобрать стикер", prompt: "Предложи стикер для хорошего настроения"),
        QuickAction(icon: "translate", title: "Перевод", prompt: "Переведи на английский:")
    ]

    func sendMessage(_ text: String) {
        messages.append(JarvisMessage(text, isFromUser: true))
        isThinking = true
        statusText = "Думаю..."

        Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 0.8...1.8) * 1_000_000_000))
            let response = await self.generateResponse(for: text)
            self.isThinking = false
            self.statusText = "Готов помочь"
            self.messages.append(response)
        }
    }

    func toggleVoice() {
        if isListening {
            isListening = false
            statusText = "Готов помочь"
        } else {
            isListening = true
            statusText = "Слушаю..."
            DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
                guard let self, self.isListening else { return }
                self.isListening = false
                self.statusText = "Готов помочь"
                self.sendMessage("Голосовой запрос")
            }
        }
    }

    private func generateResponse(for input: String) async -> JarvisMessage {
        let response = await agent.respond(to: input, history: messages)
        return JarvisMessage(response.text, isFromUser: false, suggestions: response.suggestions)
    }
}
