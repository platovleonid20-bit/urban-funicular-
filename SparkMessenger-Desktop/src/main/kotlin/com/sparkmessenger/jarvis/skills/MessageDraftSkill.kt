package com.sparkmessenger.jarvis.skills

import com.sparkmessenger.jarvis.JarvisSkill
import com.sparkmessenger.jarvis.SkillContext
import com.sparkmessenger.jarvis.SkillOutput

/**
 * message.draft — черновики сообщений по ситуации и тону.
 */
class MessageDraftSkill : JarvisSkill {
    override val id = "message.draft"
    override val title = "Черновик сообщения"
    override val icon = "✍️"
    override val summary = "составляет варианты сообщений: отказ, поздравление, извинение и др."
    override val keywords = listOf(
        "помоги написать", "написать сообщение", "напиши сообщение", "составь", "как ответить", "как написать",
        "отказ", "отказать", "поздрав", "извин", "приглас", "вежлив", "делов", "формальн", "короче", "неформальн"
    )

    override fun execute(input: String, context: SkillContext): SkillOutput {
        val lower = input.lowercase()

        if (lower.contains("формальн") || lower.contains("официальн")) return formal()
        if (lower.contains("неформальн")) return informal()
        if (lower.contains("короче") || lower.contains("коротк")) return short()
        if (lower.contains("отказ") || lower.contains("отказать") || lower.contains("не смогу") || lower.contains("не приду")) return refusal()
        if (lower.contains("поздрав")) return congratulation()
        if (lower.contains("извин")) return apology()
        if (lower.contains("приглас")) return invitation()
        if (lower.contains("делов") || lower.contains("рабоч")) return business()
        return generic()
    }

    private fun refusal() = SkillOutput(
        text = "Варианты вежливого отказа:\n\n1. «Спасибо за приглашение! К сожалению, в этот раз не смогу — уже занят.»\n2. «Очень ценю предложение, но сейчас не в моих силах помочь.»\n3. «Было бы интересно, но, увы, не получится. Давай в другой раз?»",
        suggestions = listOf("Более формально", "Короче", "Другой случай")
    )

    private fun congratulation() = SkillOutput(
        text = "Варианты поздравления:\n\n1. «Поздравляю! Желаю здоровья, счастья и всего самого лучшего! 🎉»\n2. «С днём рождения! Пусть всё задуманное сбудется!»\n3. «Поздравляю с успехом! Ты это заслужил(а).»",
        suggestions = listOf("Более формально", "Неформально", "Короче")
    )

    private fun apology() = SkillOutput(
        text = "Варианты извинения:\n\n1. «Прости, пожалуйста. Я был неправ, больше такого не повторится.»\n2. «Извини за вчерашнее — совсем не хотел тебя задеть.»\n3. «Приношу свои извинения за задержку. Постараюсь так больше не делать.»",
        suggestions = listOf("Более формально", "Короче", "Другой случай")
    )

    private fun invitation() = SkillOutput(
        text = "Варианты приглашения:\n\n1. «Привет! Не хочешь встретиться в пятницу вечером?»\n2. «Собираемся компанией в субботу — присоединяйся!»\n3. «Хотел пригласить тебя на концерт в эти выходные. Пойдёшь?»",
        suggestions = listOf("Более формально", "Короче", "Другой случай")
    )

    private fun business() = SkillOutput(
        text = "Деловые варианты:\n\n1. «Добрый день! Подскажите, пожалуйста, статус по нашему вопросу.»\n2. «Уважаемый коллега, прошу уточнить сроки выполнения задачи.»\n3. «Здравствуйте! Направляю актуальную версию документа для согласования.»",
        suggestions = listOf("Более формально", "Короче", "Другой случай")
    )

    private fun formal() = SkillOutput(
        text = "Формальные варианты:\n\n1. «Уважаемый(-ая)…, хотел(а) бы обсудить с Вами ряд вопросов. Когда Вам будет удобно?»\n2. «Добрый день! Прошу Вас рассмотреть моё предложение и сообщить решение.»\n3. «Сообщаю, что вопрос находится в работе. О результатах уведомлю дополнительно.»",
        suggestions = listOf("Неформально", "Короче", "Другой случай")
    )

    private fun informal() = SkillOutput(
        text = "Неформальные варианты:\n\n1. «Привет! Как ты? Давно не виделись, надо встретиться!»\n2. «Здарова! Слышал новость? Расскажу при встрече.»\n3. «Йо, ты как? Может, заскочишь на кофе на неделе?»",
        suggestions = listOf("Более формально", "Короче", "Другой случай")
    )

    private fun short() = SkillOutput(
        text = "Короткие варианты:\n\n1. «Привет! Поговорим завтра?»\n2. «Привет! Есть минутка?»\n3. «Напиши, когда освободишься.»",
        suggestions = listOf("Более формально", "Неформально", "Другой случай")
    )

    private fun generic() = SkillOutput(
        text = "Вот варианты:\n\n1. «Привет! Давно не общались — как у тебя дела?»\n2. «Добрый день! Хотел уточнить пару моментов, когда будет удобно поговорить?»\n3. «Привет! Есть одна идея, хочу обсудить. Найдётся минутка?»",
        suggestions = listOf("Более формально", "Неформально", "Короче")
    )
}
