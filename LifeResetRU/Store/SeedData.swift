import Foundation

/// Стартовые данные: каталог привычек, мотивационные карточки, FAQ.
enum SeedData {

    /// Каталог предлагаемых привычек для онбординга.
    static let habitCatalog: [Habit] = [
        Habit(title: "Спать 7 часов", category: .sleep, kind: .duration, targetValue: 7, unit: "ч", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "moon.zzz.fill", healthMetric: .sleepHours),
        Habit(title: "Ложиться до 23:30", category: .sleep, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "bed.double.fill"),
        Habit(title: "Пить 2 литра воды", category: .water, kind: .count, targetValue: 8, unit: "стаканов", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "drop.fill"),
        Habit(title: "Тренировка 30 минут", category: .sport, kind: .duration, targetValue: 30, unit: "мин", timesPerWeek: 4, isDaily: false, intensity: .medium, scope: .allWeeks, icon: "figure.run"),
        Habit(title: "Сжечь 400 ккал активных", category: .sport, kind: .count, targetValue: 400, unit: "ккал", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "flame.fill", healthMetric: .activeCalories),
        Habit(title: "Ходьба 8000 шагов", category: .sport, kind: .count, targetValue: 8000, unit: "шагов", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "shoeprints.fill", healthMetric: .steps),
        Habit(title: "Бег 5 км", category: .sport, kind: .distance, targetValue: 5, unit: "км", timesPerWeek: 3, isDaily: false, intensity: .hard, scope: .allWeeks, icon: "figure.run.circle.fill"),
        Habit(title: "Плавание", category: .sport, kind: .duration, targetValue: 40, unit: "мин", timesPerWeek: 2, isDaily: false, intensity: .hard, scope: .allWeeks, icon: "figure.pool.swim"),
        Habit(title: "Велосипед", category: .sport, kind: .duration, targetValue: 45, unit: "мин", timesPerWeek: 2, isDaily: false, intensity: .medium, scope: .allWeeks, icon: "figure.outdoor.cycle"),
        Habit(title: "Белковый завтрак", category: .nutrition, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "fork.knife"),
        Habit(title: "Без сахара и фастфуда", category: .nutrition, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 5, isDaily: false, intensity: .medium, scope: .allWeeks, icon: "carrot.fill"),
        Habit(title: "Читать 20 минут", category: .study, kind: .duration, targetValue: 20, unit: "мин", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "book.fill"),
        Habit(title: "Учебный час", category: .study, kind: .duration, targetValue: 60, unit: "мин", timesPerWeek: 5, isDaily: false, intensity: .medium, scope: .allWeeks, icon: "graduationcap.fill"),
        Habit(title: "Английский 15 минут", category: .study, kind: .duration, targetValue: 15, unit: "мин", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "textformat.abc"),
        Habit(title: "Экранное время до 2 часов", category: .screenTime, kind: .duration, targetValue: 2, unit: "ч", timesPerWeek: 7, isDaily: true, intensity: .medium, scope: .allWeeks, icon: "iphone"),
        Habit(title: "Без соцсетей", category: .screenTime, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 6, isDaily: false, intensity: .medium, scope: .allWeeks, icon: "wifi.slash"),
        Habit(title: "Медитация 4-7-8", category: .meditation, kind: .duration, targetValue: 5, unit: "мин", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "figure.mind.and.body"),
        Habit(title: "Дневник вечером", category: .meditation, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "book.closed.fill"),
        Habit(title: "Записать расходы", category: .finance, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 7, isDaily: true, intensity: .easy, scope: .allWeeks, icon: "rublesign.circle.fill"),
        Habit(title: "Позвонить близким", category: .social, kind: .boolean, targetValue: 1, unit: "", timesPerWeek: 3, isDaily: false, intensity: .easy, scope: .allWeeks, icon: "person.2.fill")
    ]

    /// Привычки для быстрого выбора в онбординге (короткий список).
    static let suggestedHabitTitles: [String] = [
        "Спать 7 часов", "Ложиться до 23:30", "Пить 2 литра воды", "Ходьба 8000 шагов",
        "Белковый завтрак", "Читать 20 минут", "Учебный час",
        "Экранное время до 2 часов", "Медитация 4-7-8", "Дневник вечером", "Записать расходы"
    ]

    /// Мотивационные карточки (собственные тексты, на русском).
    static let cards: [(text: String, category: CardCategory)] = [
        ("Дисциплина — это не сила воли, а среда, в которой ты каждый раз выбираешь одно и то же.", .discipline),
        ("Ты не сбился с ритма. Ты просто сделал паузу. Вернись на День 1 — это не провал, это разминка.", .discipline),
        ("Сила растёт не в зале, а в моменте, когда ты делаешь то, что обещал себе вчера.", .strength),
        ("Мудрость — это то, что ты замечаешь. Один осознанный день даёт больше, чем тридцать автоматических.", .wisdom),
        ("Уверенность — это не отсутствие страха, а привычка выполнять обещания, данные себе.", .confidence),
        ("Фокус — это не про скорость, а про то, сколько внимания ты отдал одному делу.", .focus),
        ("66 дней — не марафон на скорости, а привычка, которую ты строишь по кирпичику.", .discipline),
        ("Лучшая серия — та, которую ты начал. Начни сегодня.", .confidence),
        ("Сон — это фундамент. Всё остальное ты надстраиваешь сверху.", .strength),
        ("Ты уже на пути: заполненная анкета — это уже решение.", .focus),
        ("Один пропущенный день не стирает недели. Но сегодня лучше не пропускать.", .discipline),
        ("Сложность — это не объём. Это регулярность.", .strength),
        ("Умение возвращаться важнее идеальности.", .wisdom),
        ("Каждый выполненный квест — это голос в свою пользу.", .confidence),
        ("Тишина и фокус дают больше результата, чем десять переключений.", .focus),
        ("Ты не обязан быть идеальным. Ты обязан быть последовательным.", .discipline)
    ]

    /// Случайная карточка, не повторяющая предыдущие.
    static func pickCard(excluding excluded: [UUID], seed: Int = Int(Date().timeIntervalSince1970 / 3600)) -> MotivationalCard {
        var pool = cards
        if !excluded.isEmpty && pool.count > 1 {
            let offset = abs(seed) % pool.count
            pool = Array(pool[offset...] + pool[..<offset])
        }
        let item = pool.first ?? ("Следуй за планом — результат придёт.", .discipline)
        return MotivationalCard(text: item.0, category: item.1, dateShown: Date())
    }

    /// FAQ для недельной доски.
    static let faq: [(question: String, answer: String)] = [
        ("Как пропущенный день влияет на программу?",
         "В обычном режиме день просто закрывается без прогресса, а серия обнуляется. В жёстком режиме программа возвращается на День 1, но лучшая серия сохраняется."),
        ("Как добавить свою привычку?",
         "Открой «Неделя», нажми «Добавить задачу» и настрой название, частоту, цель и интенсивность. Привычка попадёт в программу сразу."),
        ("Что значит интенсивность?",
         "Интенсивность задаёт объём привычки и количество очков опыта за выполнение. «Сложно» даёт в полтора раза больше опыта."),
        ("Как работают уровни и ранги?",
         "Опыт копится за каждый квест. Порог уровня растёт плавно: 50, 85, 130, 185… Ранг меняется на 5, 10, 20, 30 и 40 уровне."),
        ("Можно ли пропустить день?",
         "Можно. Но серия начнётся заново, а в жёстком режиме это вернёт программу на первый день."),
        ("Где хранятся данные?",
         "Только на устройстве, в защищённой папке приложения. Никаких серверов, никакой регистрации — экспортируй резервную копию в JSON, если хочешь подстраховаться.")
    ]
}
