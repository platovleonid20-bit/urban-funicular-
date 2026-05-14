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

        DispatchQueue.main.asyncAfter(deadline: .now() + Double.random(in: 0.8...1.8)) { [weak self] in
            guard let self else { return }
            self.isThinking = false
            self.statusText = "Готов помочь"
            let response = self.generateResponse(for: text)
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

    private func generateResponse(for input: String) -> JarvisMessage {
        let lower = input.lowercased()

        if lower.contains("сообщени") || lower.contains("написа") {
            return JarvisMessage(
                "Конечно! Вот несколько вариантов:\n\n1. «Привет! Как дела? Давно не общались, хотел узнать как ты.»\n2. «Добрый день! Хотел уточнить насчёт нашей встречи.»\n3. «Привет! Есть минута поговорить?»",
                isFromUser: false,
                suggestions: ["Более формально", "Неформально", "Короче"]
            )
        } else if lower.contains("напоминани") || lower.contains("напомни") {
            return JarvisMessage(
                "Хорошо! На когда создать напоминание?\n\nПопулярные варианты: сегодня вечером, завтра утром, в понедельник.",
                isFromUser: false,
                suggestions: ["Сегодня в 18:00", "Завтра в 9:00", "В понедельник", "Выбрать время"]
            )
        } else if lower.contains("стикер") || lower.contains("смайл") {
            return JarvisMessage(
                "Для хорошего настроения подойдут:\n\n😎 «Spark Vibes» — уже у вас!\n🐱 «Neon Cats» — 80 Spark\n🎌 «Anime Moods» — 120 Spark\n\nХотите открыть магазин стикеров?",
                isFromUser: false,
                suggestions: ["Открыть магазин", "Использовать бесплатные"]
            )
        } else if lower.contains("перевед") || lower.contains("перевод") {
            return JarvisMessage(
                "Напишите текст для перевода, и я переведу его на нужный язык. Доступно 50+ языков!",
                isFromUser: false,
                suggestions: ["Английский", "Немецкий", "Китайский", "Французский"]
            )
        } else if lower.contains("настрой") || lower.contains("привать") || lower.contains("безопасн") {
            return JarvisMessage(
                "Рекомендую следующие настройки приватности:\n\n🔒 Включите двухфакторную аутентификацию\n👁 Скройте статус «онлайн» от незнакомцев\n🔐 Включите исчезающие сообщения\n\nОткрыть настройки?",
                isFromUser: false,
                suggestions: ["Открыть настройки", "Подробнее о 2FA"]
            )
        } else if lower.contains("spark") || lower.contains("баланс") {
            return JarvisMessage(
                "Ваш баланс Spark: 250 ⚡️\n\nSpark — внутренняя валюта SparkMessenger. Используйте для:\n• Стикерпаков\n• Тем оформления\n• Premium-функций\n\nПополнить баланс?",
                isFromUser: false,
                suggestions: ["Пополнить", "В магазин", "История операций"]
            )
        } else {
            let responses = [
                ("Понял ваш запрос! Могу помочь с написанием сообщений, напоминаниями, поиском стикеров или настройками. Что хотите сделать?",
                 ["Написать сообщение", "Напоминание", "Стикеры"]),
                ("Отличный вопрос! Давайте разберёмся вместе. Уточните подробности, и я постараюсь помочь.",
                 ["Уточнить запрос", "Другой вопрос"]),
                ("Я изучил ваш запрос. Вот что могу предложить: помощь с текстами, напоминания, настройки конфиденциальности или поиск контента.",
                 ["Подробнее", "Начать заново"])
            ]
            let (text, suggestions) = responses.randomElement()!
            return JarvisMessage(text, isFromUser: false, suggestions: suggestions)
        }
    }
}
