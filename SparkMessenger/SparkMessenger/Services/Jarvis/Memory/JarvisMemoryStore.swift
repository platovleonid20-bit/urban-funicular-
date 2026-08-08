import Foundation

/// Факт из долговременной памяти Jarvis (F02).
struct MemoryFact: Identifiable, Codable, Equatable {
    let id: UUID
    let text: String
    let createdAt: Date
    /// Откуда факт: "пользователь", "чат: Аня" и т. п.
    let source: String
}

/// Долговременная память Jarvis (F02): факты о пользователе + счётчики вызовов скиллов.
/// Хранение — JSON в Application Support (локально, без облака).
@MainActor
final class JarvisMemoryStore: ObservableObject {
    private struct FileName {
        static let facts = "facts.json"
        static let usage = "usage.json"
    }

    @Published private(set) var facts: [MemoryFact] = []
    private var usageCounts: [String: Int] = [:]

    private var directoryURL: URL? {
        guard let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let dir = base.appendingPathComponent("JarvisMemory", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    init() {
        load()
    }

    // MARK: - Факты

    /// Сохранить факт. Возвращает сохранённый факт (с ID и датой).
    @discardableResult
    func remember(_ text: String, source: String = "пользователь") -> MemoryFact {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let fact = MemoryFact(id: UUID(), text: trimmed, createdAt: Date(), source: source)
        guard !trimmed.isEmpty else { return fact }
        // Не дублировать одинаковые факты.
        if facts.contains(where: { $0.text.lowercased() == trimmed.lowercased() }) {
            return facts.first { $0.text.lowercased() == trimmed.lowercased() } ?? fact
        }
        facts.append(fact)
        save()
        return fact
    }

    /// Поиск фактов по запросу: слова запроса (кроме стоп-слов) ищутся в тексте факта.
    func recall(query: String) -> [MemoryFact] {
        let words = Self.searchableWords(from: query)
        guard !words.isEmpty else { return [] }
        let ranked = facts
            .map { fact -> (fact: MemoryFact, score: Int) in
                let text = fact.text.lowercased()
                let score = words.filter { text.contains($0) }.count
                return (fact, score)
            }
            .filter { $0.score > 0 }
            .sorted { $0.score > $1.score }
        return Array(ranked.prefix(3).map(\.fact))
    }

    func allFacts() -> [MemoryFact] {
        facts.sorted { $0.createdAt < $1.createdAt }
    }

    /// Удалить факты, содержащие слова из запроса. Возвращает число удалённых.
    @discardableResult
    func forget(matching query: String) -> Int {
        let words = Self.searchableWords(from: query)
        let before = facts.count
        facts.removeAll { fact in
            let text = fact.text.lowercased()
            return words.isEmpty ? text.contains(query.lowercased()) : words.allSatisfy { text.contains($0) }
        }
        let removed = before - facts.count
        if removed > 0 { save() }
        return removed
    }

    func clear() {
        facts = []
        usageCounts = [:]
        save()
    }

    // MARK: - Счётчики вызовов (для экрана скиллов F33)

    func recordUsage(skillID: String) {
        usageCounts[skillID, default: 0] += 1
        save()
    }

    func usageCount(skillID: String) -> Int {
        usageCounts[skillID] ?? 0
    }

    // MARK: - Слова для поиска

    private static let stopWords: Set<String> = [
        "как", "что", "кто", "где", "когда", "почему", "зачем", "мой", "моя", "моё", "мою",
        "мои", "твой", "твоя", "твоё", "твои", "его", "её", "их", "меня", "тебя", "нас", "вас",
        "зовут", "зовешь", "знаешь", "помнишь", "называется", "это", "то", "мне", "мной", "у",
        "в", "на", "о", "об", "про", "из", "с", "со", "к", "ко", "по", "за", "от", "до", "ты", "вы"
    ]

    static func searchableWords(from query: String) -> [String] {
        query
            .lowercased()
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { $0.count >= 3 && !stopWords.contains($0) }
    }

    // MARK: - Персистентность

    private func load() {
        guard let dir = directoryURL else { return }
        if let data = try? Data(contentsOf: dir.appendingPathComponent(FileName.facts)),
           let saved = try? JSONDecoder().decode([MemoryFact].self, from: data) {
            facts = saved
        }
        if let data = try? Data(contentsOf: dir.appendingPathComponent(FileName.usage)),
           let saved = try? JSONDecoder().decode([String: Int].self, from: data) {
            usageCounts = saved
        }
    }

    private func save() {
        guard let dir = directoryURL else { return }
        if let data = try? JSONEncoder().encode(facts) {
            try? data.write(to: dir.appendingPathComponent(FileName.facts))
        }
        if let data = try? JSONEncoder().encode(usageCounts) {
            try? data.write(to: dir.appendingPathComponent(FileName.usage))
        }
    }
}
