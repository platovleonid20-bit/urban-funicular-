import Foundation

/// planner — план на день, неделю, выходные или месяц.
@MainActor
final class PlannerSkill: JarvisSkill {
    var id: String { "planner" }
    var title: String { "План" }
    var icon: String { "calendar" }
    var summary: String { "составляет план на день, неделю или месяц" }
    var keywords: [String] {
        ["спланиру", "распланиру", "составь план", "план на", "организу", "распредели", "подготовк",
         "подготовься", "на неделю", "на месяц", "на выходные", "сократ"]
    }

    func execute(_ input: String, context: SkillContext) -> SkillOutput {
        let lower = input.lowercased()
        let goal = extractGoal(from: input)

        var plan: String
        var duration = "неделю"
        if lower.contains("месяц") || lower.contains("месяцев") {
            plan = monthPlan(goal: goal)
            duration = "месяц"
        } else if lower.contains("выходные") {
            plan = weekendPlan(goal: goal)
            duration = "выходные"
        } else if lower.contains("завтра") || lower.contains("день") || lower.contains("сегодня") || lower.contains("днём") {
            plan = dayPlan(goal: goal)
            duration = "день"
        } else if lower.contains("сократ") {
            plan = shortPlan(goal: goal)
            duration = "3 шага"
        } else {
            plan = weekPlan(goal: goal)
        }

        return SkillOutput(
            text: "📋 План на \(duration)\(goal.isEmpty ? "" : ": \(goal)")\n\n\(plan)\n\n💡 Совет: начинай с самого сложного шага, пока свежая голова.",
            suggestions: ["Поставить напоминания", "Сократить план", "План на месяц"]
        )
    }

    // MARK: - Шаблоны планов

    private func dayPlan(goal: String) -> String {
        "🌅 Утро (9:00–11:00)\n 1. Сформулировать главный результат дня\n 2. \(goal.isEmpty ? "Первый шаг к цели" : goal) — 30 минут\n\n☀️ День (12:00–17:00)\n 3. Глубокая работа без отвлечений (60–90 мин)\n 4. Разобрать сообщения и почту (2 раза по 15 мин)\n\n🌆 Вечер (18:00–21:00)\n 5. Подвести итог: что сделано, что переносится\n 6. Отдых и зарядка"
    }

    private func weekPlan(goal: String) -> String {
        "Понедельник — старт\n • Разбить \(goal.isEmpty ? "задачу" : goal) на 3–5 шагов\n • Начать первый шаг\n\nВторник — глубокая работа\n • 90 минут фокуса на главном\n\nСреда — проверка прогресса\n • Что уже сделано? Что буксует?\n\nЧетверг — самое сложное\n • Неприятный шаг — сегодня\n\nПятница — итог недели\n • Завершить шаги, зафиксировать результат\n\nСб–Вс — лёгкий режим\n • Догонялки + отдых"
    }

    private func weekendPlan(goal: String) -> String {
        "Суббота\n • Утро: спорт или прогулка\n • День: \(goal.isEmpty ? "основная задача" : goal) — 2 часа\n • Вечер: кино или встреча с друзьями\n\nВоскресенье\n • Утро: планирование следующей недели\n • День: лёгкие хвосты\n • Вечер: отдых и подготовка к неделе"
    }

    private func monthPlan(goal: String) -> String {
        "Неделя 1 — старт\n • Разбить \(goal.isEmpty ? "цель" : goal) на этапы, начать\n\nНеделя 2 — разгон\n • Глубокая работа, первые результаты\n\nНеделя 3 — пик\n • Самое сложное, половина пути\n\nНеделя 4 — финиш\n • Завершить, подвести итог, отпраздновать 🎉"
    }

    private func shortPlan(goal: String) -> String {
        "1. \(goal.isEmpty ? "Главный шаг" : goal) — сегодня\n2. Второй шаг — завтра утром\n3. Третий шаг — послезавтра\n\nМаленькие шаги = большие результаты."
    }

    private func extractGoal(from input: String) -> String {
        var text = input
        for trigger in ["спланируй", "спланируй мне", "распланируй", "составь план", "план", "организуй", "организу",
                        "распредели", "подготовь", "подготовку", "подготовка", "мой", "мою", "мои", "мне", "на", "за",
                        "сократи", "сократить", "составь"] {
            text = text.replacingOccurrences(of: trigger, with: " ", options: .caseInsensitive)
        }
        for word in ["неделю", "недели", "месяц", "месяцев", "день", "дней", "сегодня", "завтра", "выходные", "вечером", "утром", "план"] {
            text = text.replacingOccurrences(of: word, with: " ", options: .caseInsensitive)
        }
        let words = text.components(separatedBy: .whitespacesAndNewlines).filter { !$0.isEmpty && $0.count > 1 }
        return words.joined(separator: " ")
    }
}
