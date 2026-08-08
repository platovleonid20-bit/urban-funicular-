import Foundation

/// Сообщение для LLM (OpenAI-совместимый формат chat/completions).
struct LLMMessage: Codable, Equatable {
    let role: String   // "system" | "user" | "assistant"
    let content: String
}

/// Тело запроса к chat/completions.
struct LLMRequest: Codable {
    let model: String
    let messages: [LLMMessage]
    let temperature: Double
    let stream: Bool
    let max_tokens: Int
}

/// Ответ chat/completions (не-стриминговый).
struct LLMResponse: Codable {
    struct Choice: Codable {
        struct Message: Codable {
            let content: String?
        }
        let message: Message
    }
    let choices: [Choice]
}
