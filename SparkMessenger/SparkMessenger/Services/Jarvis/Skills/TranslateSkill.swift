import Foundation

/// translate — перевод распространённых фраз (офлайн-словарь RU⇄EN).
@MainActor
final class TranslateSkill: JarvisSkill {
    var id: String { "translate" }
    var title: String { "Перевод" }
    var icon: String { "translate" }
    var summary: String { "переводит распространённые фразы (офлайн-словарь)" }
    var keywords: [String] {
        ["перевед", "перевод", "как будет", "по-английски", "по-русски", "на английский", "на русский",
         "translate", "на английском", "на русском", "на немецкий", "на французский", "на испанский"]
    }

    private let ruToEn: [String: String] = [
        "привет как дела": "hi, how are you?",
        "как дела": "how are you?",
        "доброе утро": "good morning",
        "добрый день": "good afternoon",
        "спокойной ночи": "good night",
        "до встречи": "see you",
        "увидимся позже": "see you later",
        "созвонимся завтра": "let's talk tomorrow",
        "спасибо большое": "thank you very much",
        "спасибо": "thank you",
        "пожалуйста": "you're welcome",
        "как добраться": "how do I get there?",
        "во сколько встреча": "what time is the meeting?",
        "что нового": "what's new?",
        "я опаздываю": "I'm running late",
        "я на месте": "I'm here",
        "люблю тебя": "I love you",
        "поздравляю": "congratulations",
        "как тебя зовут": "what's your name?",
        "не забудь про встречу": "don't forget the meeting"
    ]

    private let enToRu: [String: String] = [
        "good morning": "доброе утро",
        "good night": "спокойной ночи",
        "thank you": "спасибо",
        "see you tomorrow": "до завтра",
        "what time": "во сколько",
        "how are you": "как дела",
        "i love you": "я тебя люблю",
        "see you later": "увидимся позже",
        "what's new": "что нового",
        "i'm late": "я опаздываю",
        "congratulations": "поздравляю",
        "don't forget": "не забудь"
    ]

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()
        let toEnglish = lower.contains("на английск") || lower.contains("по-английски") || lower.contains("английский")
        let toRussian = lower.contains("на русск") || lower.contains("по-русски") || lower.contains("русский")

        let phrase = extractPhrase(from: input).lowercased()
        guard !phrase.isEmpty else {
            return SkillOutput(
                text: "Напиши, что перевести: например, «переведи на английский: спасибо».",
                suggestions: ["Переведи «спасибо»", "Переведи «good morning»"]
            )
        }

        let isCyrillic = phrase.rangeOfCharacter(from: CharacterSet(charactersIn: "абвгдеёжзийклмнопрстуфхцчшщъыьэюя")) != nil
        let directionIsRuToEn = toEnglish || (!toRussian && isCyrillic)

        let result = directionIsRuToEn ? ruToEn[phrase] : enToRu[phrase]
        guard let result else {
            return SkillOutput(
                text: "Пока я работаю с офлайн-словарём, и этой фразы в нём нет: «\(phrase)».\n\nКогда подключится живая модель — переведу что угодно. А пока можно выбрать фразу из словаря.",
                suggestions: ["Переведи «спасибо»", "Переведи «good morning»", "Что ты умеешь?"]
            )
        }
        return SkillOutput(
            text: "«\(phrase)» → «\(result)»",
            suggestions: ["Перевести ещё", "Что ты умеешь?"]
        )
    }

    private func extractPhrase(from input: String) -> String {
        var text = input
        for separator in [":", "—", "–", "-"] {
            if let range = text.range(of: separator) {
                text = String(text[range.upperBound...])
                break
            }
        }
        for trigger in ["переведи на английский", "переведи на русский", "переведи", "переведите", "перевести",
                        "перевод", "как будет", "на английском", "на русском", "по-английски", "по-русски",
                        "на английский", "на русский", "translate", "на немецкий", "на французский", "на испанский"] {
            text = text.replacingOccurrences(of: trigger, with: " ", options: .caseInsensitive)
        }
        text = text.replacingOccurrences(of: "«", with: "").replacingOccurrences(of: "»", with: "")
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty }
        return words.joined(separator: " ")
    }
}
