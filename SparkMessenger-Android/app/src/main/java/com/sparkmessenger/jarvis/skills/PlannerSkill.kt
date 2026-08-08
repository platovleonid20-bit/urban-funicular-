package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * planner — план на день, неделю, выходные или месяц.
 */
class PlannerSkill : JarvisSkill {
    override val id = "planner"
    override val title = "План"
    override val icon = "📅"
    override val summary = "составляет план на день, неделю или месяц"
    override val keywords = listOf(
        "спланиру", "распланиру", "составь план", "план на", "организу", "распредели", "подготовк",
        "подготовься", "на неделю", "на месяц", "на выходные", "сократ"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()
        val goal = extractGoal(input)

        val (plan, duration) = when {
            lower.contains("месяц") || lower.contains("месяцев") -> monthPlan(goal) to "месяц"
            lower.contains("выходные") -> weekendPlan(goal) to "выходные"
            lower.contains("завтра") || lower.contains("день") || lower.contains("сегодня") || lower.contains("днём") -> dayPlan(goal) to "день"
            lower.contains("сократ") -> shortPlan(goal) to "3 шага"
            else -> weekPlan(goal) to "неделю"
        }

        return SkillOutput(
            text = "📋 План на $duration${if (goal.isEmpty()) "" else ": $goal"}\n\n$plan\n\n💡 Совет: начинай с самого сложного шага, пока свежая голова.",
            suggestions = listOf("Поставить напоминания", "Сократить план", "План на месяц")
        )
    }

    // MARK: - Шаблоны планов

    private fun dayPlan(goal: String) = """
Утро (8:00–12:00):
1. Разминка и завтрак — 30 мин
2. Самый важный шаг по цели — 1.5 часа
3. Проверка почты и мессенджеров — 20 мин

День (12:00–18:00):
4. Работа над задачами (два блока по 90 мин)
5. Обед без телефона — 40 мин
6. Прогулка — 30 мин

Вечер (18:00–23:00):
7. Подведение итогов дня — 10 мин
8. План на завтра — 5 мин
9. Свободное время и отдых
""".trimIndent()

    private fun weekPlan(goal: String) = """
Пн: план недели, старт главной задачи
Вт: глубокий фокус — 2 часа без отвлечений
Ср: встреча/обсуждение, ответы на вопросы
Чт: доделать отложенное, убрать хвосты
Пт: итоги недели, подготовка отчёта
Сб: отдых и восстановление
Вс: планирование следующей недели
""".trimIndent()

    private fun monthPlan(goal: String) = """
Неделя 1: фундамент — собрать материалы, определить этапы
Неделя 2: основная работа — 70% объёма
Неделя 3: доводка и промежуточный контроль
Неделя 4: финал — проверка, упаковка, презентация результата
""".trimIndent()

    private fun weekendPlan(goal: String) = """
Суббота:
1. Утро — самое важное по цели (2 часа)
2. Днём — приятное: прогулка, хобби, встречи
3. Вечер — лёгкая подготовка к воскресенью

Воскресенье:
1. Утро — доделать незакрытое из субботы
2. День — отдых и зарядка на неделю
3. Вечер — план на неделю — послезавтра

Маленькие шаги = большие результаты.
""".trimIndent()

    private fun shortPlan(goal: String) = """
1. Первый шаг — сегодня, прямо сейчас (15 минут)
2. Второй шаг — завтра (30 минут)
3. Третий шаг — послезавтра
""".trimIndent()

    private fun extractGoal(input: String): String {
        var text = input
        for (trigger in listOf(
            "спланируй", "спланируй мне", "распланируй", "составь план", "план", "организуй", "организу",
            "распредели", "подготовь", "подготовку", "подготовка", "мой", "мою", "мои", "мне", "на", "за",
            "сократи", "сократить", "составь"
        )) {
            text = text.replace(trigger, " ", ignoreCase = true)
        }
        for (word in listOf("неделю", "недели", "месяц", "месяцев", "день", "дней", "сегодня", "завтра", "выходные", "вечером", "утром", "план")) {
            text = text.replace(word, " ", ignoreCase = true)
        }
        return text.split(Regex("\\s+")).filter { it.isNotEmpty() && it.length > 1 }.joinToString(" ")
    }
}
