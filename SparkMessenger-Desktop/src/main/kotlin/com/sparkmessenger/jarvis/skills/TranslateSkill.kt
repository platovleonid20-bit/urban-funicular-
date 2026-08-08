package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * translate — перевод распространённых фраз (офлайн-словарь RU⇄EN).
 */
class TranslateSkill : JarvisSkill {
    override val id = "translate"
    override val title = "Перевод"
    override val icon = "🌐"
    override val summary = "переводит распространённые фразы (офлайн-словарь)"
    override val keywords = listOf(
        "перевед", "перевод", "как будет", "по-английски", "по-русски", "на английский", "на русский",
        "translate", "на английском", "на русском", "на немецкий", "на французский", "на испанский"
    )

    private val ruToEn = mapOf(
        "привет как дела" to "hi, how are you?",
        "как дела" to "how are you?",
        "доброе утро" to "good morning",
        "добрый день" to "good afternoon",
        "спокойной ночи" to "good night",
        "до встречи" to "see you",
        "увидимся позже" to "see you later",
        "созвонимся завтра" to "let's talk tomorrow",
        "спасибо большое" to "thank you very much",
        "спасибо" to "thank you",
        "пожалуйста" to "you're welcome",
        "как добраться" to "how do I get there?",
        "во сколько встреча" to "what time is the meeting?",
        "что нового" to "what's new?",
        "я опаздываю" to "I'm running late",
        "я на месте" to "I'm here",
        "люблю тебя" to "I love you",
        "поздравляю" to "congratulations",
        "как тебя зовут" to "what's your name?",
        "не забудь про встречу" to "don't forget the meeting"
    )

    private val enToRu = mapOf(
        "good morning" to "доброе утро",
        "good afternoon" to "добрый день",
        "good night" to "спокойной ночи",
        "thank you very much" to "спасибо большое",
        "thank you" to "спасибо",
        "you're welcome" to "пожалуйста",
        "see you tomorrow" to "до завтра",
        "see you later" to "увидимся позже",
        "see you" to "до встречи",
        "what time is the meeting" to "во сколько встреча",
        "what's new" to "что нового",
        "i'm running late" to "я опаздываю",
        "i'm here" to "я на месте",
        "i love you" to "люблю тебя",
        "congratulations" to "поздравляю",
        "what's your name" to "как тебя зовут",
        "how are you" to "как дела",
        "how do i get there" to "как добраться",
        "don't forget the meeting" to "не забудь про встречу",
        "hi, how are you" to "привет, как дела"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()
        val toEn = lower.contains("английск") || lower.contains("translate") || lower.contains("по-английски")
        val phrase = extractPhrase(input)

        if (phrase.isEmpty()) {
            return SkillOutput(
                text = "Что перевести? Например: «Переведи на английский: как дела?»",
                suggestions = listOf("Переведи: как дела?", "Переведи: good morning")
            )
        }

        val dict = if (toEn) ruToEn else enToRu
        val result = dict.entries
            .firstOrNull { phrase.lowercase().contains(it.key) || it.key.contains(phrase.lowercase()) }
            ?.value

        if (result == null) {
            return SkillOutput(
                text = "Этой фразы нет в моём офлайн-словаре. Попробуй одну из распространённых: «доброе утро», «как дела», «спасибо».",
                suggestions = listOf("Переведи: как дела?", "Переведи: доброе утро")
            )
        }

        val lang = if (toEn) "по-английски" else "по-русски"
        return SkillOutput(
            text = "«${dict.entries.first { it.value == result }.key}» $lang — «$result».",
            suggestions = listOf("Перевести ещё", "Что ты умеешь?")
        )
    }

    private fun extractPhrase(input: String): String {
        var text = input
        for (separator in listOf(":", "—", "–", "-")) {
            val idx = text.indexOf(separator)
            if (idx >= 0) {
                text = text.substring(idx + 1)
                break
            }
        }
        for (trigger in listOf(
            "переведи на английский", "переведи на русский", "переведи", "переведите", "перевести",
            "перевод", "как будет", "на английском", "на русском", "по-английски", "по-русски",
            "на английский", "на русский", "translate", "на немецкий", "на французский", "на испанский"
        )) {
            text = text.replace(trigger, " ", ignoreCase = true)
        }
        text = text.replace("«", "").replace("»", "")
        return text.split(Regex("\\s+")).filter { it.isNotEmpty() }.joinToString(" ")
    }
}
