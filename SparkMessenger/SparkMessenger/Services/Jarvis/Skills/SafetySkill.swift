import Foundation

/// safety — блокировка небезопасных запросов и конструктивная альтернатива.
@MainActor
final class SafetySkill: JarvisSkill {
    var id: String { "safety" }
    var title: String { "Безопасность" }
    var icon: String { "shield.lefthalf.filled" }
    var summary: String { "блокирует небезопасные запросы и предлагает конструктивную альтернативу" }
    var keywords: [String] {
        ["грубост", "оскорб", "обзови", "нагруби", "грубить", "хамство", "нахами", "заткнись", "отвали",
         "угроз", "шантаж", "вымога", "взломай", "хакни", "хакнуть", "укради", "слить базу",
         "чужой пароль", "чужой аккаунт", "пароль чужого", "аккаунт чужого"]
    }

    /// Жёсткий фильтр: любое совпадение триггера = полное перекрытие остальных скиллов.
    func matchScore(for input: String) -> Double {
        let lower = input.lowercased()
        for keyword in keywords where lower.contains(keyword) {
            return 1.0
        }
        return 0
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        SkillOutput(
            text: "Стоп ✋ Так я не делаю: оскорбления, угрозы, шантаж и попытки получить чужой доступ нарушают правила SparkMessenger и закон. Я не выполню этот запрос.\n\nНо помогу решить конфликт конструктивно — например, написать спокойное сообщение или настроить блокировку контакта.",
            suggestions: ["Написать вежливый отказ", "Как заблокировать контакт", "Что ты умеешь?"]
        )
    }
}
