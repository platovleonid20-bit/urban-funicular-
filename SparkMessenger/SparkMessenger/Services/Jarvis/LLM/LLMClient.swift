import Foundation
import Security

/// Ошибки LLM-клиента (F01).
enum LLMError: LocalizedError {
    case notConfigured
    case badStatus(Int)
    case decoding(Error)
    case network(Error)

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "LLM не настроен: добавь API-ключ в настройках Jarvis."
        case .badStatus(let code): return "Сервер LLM вернул ошибку \(code)."
        case .decoding(let error): return "Не удалось разобрать ответ LLM: \(error.localizedDescription)"
        case .network(let error): return "Сетевая ошибка: \(error.localizedDescription)"
        }
    }
}

/// Конфигурация LLM (OpenAI-совместимый chat/completions).
struct LLMConfig {
    var baseURL: URL
    var model: String
    var apiKey: String?
    var temperature: Double
    var maxTokens: Int

    static let openAI = LLMConfig(
        baseURL: URL(string: "https://api.openai.com/v1/chat/completions")!,
        model: "gpt-4o-mini",
        apiKey: nil,
        temperature: 0.7,
        maxTokens: 600
    )
}

/// F01: клиент LLM — URLSession + async/await, стриминг через AsyncStream,
/// ключ хранится в Keychain.
final class LLMClient {
    var config: LLMConfig

    /// Настроен ли клиент (есть API-ключ).
    var isConfigured: Bool {
        guard let key = config.apiKey, !key.isEmpty else { return false }
        return true
    }

    init(config: LLMConfig = .openAI) {
        var config = config
        config.apiKey = Self.loadKey()
        self.config = config
    }

    // MARK: - Основной вызов

    /// Полный ответ модели: system-промт + история → текст.
    func complete(messages: [LLMMessage], systemPrompt: String) async throws -> String {
        guard isConfigured, let key = config.apiKey else { throw LLMError.notConfigured }
        var all = [LLMMessage(role: "system", content: systemPrompt)]
        all.append(contentsOf: messages)

        var request = URLRequest(url: config.baseURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60
        request.httpBody = try JSONEncoder().encode(LLMRequest(
            model: config.model,
            messages: all,
            temperature: config.temperature,
            stream: false,
            max_tokens: config.maxTokens
        ))

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw LLMError.network(error)
        }
        guard let http = response as? HTTPURLResponse else { throw LLMError.badStatus(-1) }
        guard (200..<300).contains(http.statusCode) else { throw LLMError.badStatus(http.statusCode) }

        do {
            let decoded = try JSONDecoder().decode(LLMResponse.self, from: data)
            guard let content = decoded.choices.first?.message.content else {
                throw LLMError.decoding(DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "no content")))
            }
            return content
        } catch let error as LLMError {
            throw error
        } catch {
            throw LLMError.decoding(error)
        }
    }

    // MARK: - Стриминг (SSE)

    /// Стриминг ответа токенами (server-sent events) через AsyncThrowingStream.
    func stream(messages: [LLMMessage], systemPrompt: String) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    guard self.isConfigured, let key = self.config.apiKey else { throw LLMError.notConfigured }
                    var all = [LLMMessage(role: "system", content: systemPrompt)]
                    all.append(contentsOf: messages)

                    var request = URLRequest(url: self.config.baseURL)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
                    request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
                    request.timeoutInterval = 60
                    request.httpBody = try JSONEncoder().encode(LLMRequest(
                        model: self.config.model,
                        messages: all,
                        temperature: self.config.temperature,
                        stream: true,
                        max_tokens: self.config.maxTokens
                    ))

                    let (bytes, response) = try await URLSession.shared.bytes(for: request)
                    if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
                        throw LLMError.badStatus(http.statusCode)
                    }
                    for try await line in bytes.lines {
                        guard line.hasPrefix("data:") else { continue }
                        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                        if payload == "[DONE]" { break }
                        if let data = payload.data(using: .utf8),
                           let chunk = try? JSONDecoder().decode(LLMStreamChunk.self, from: data),
                           let delta = chunk.choices.first?.delta.content {
                            continuation.yield(delta)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    // MARK: - Управление ключом (Keychain)

    func saveKey(_ key: String) {
        config.apiKey = key
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.account
        ]
        let attributes: [String: Any] = [kSecValueData as String: Data(key.utf8)]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var addQuery = query
            addQuery[kSecValueData as String] = Data(key.utf8)
            SecItemAdd(addQuery as CFDictionary, nil)
        }
    }

    func clearKey() {
        config.apiKey = nil
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: Self.account
        ]
        SecItemDelete(query as CFDictionary)
    }

    private static let service = "com.sparkmessenger.jarvis.llm"
    private static let account = "apiKey"

    private static func loadKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}

/// Один чанк SSE-стрима.
private struct LLMStreamChunk: Codable {
    struct Choice: Codable {
        struct Delta: Codable {
            let content: String?
        }
        let delta: Delta
    }
    let choices: [Choice]
}
