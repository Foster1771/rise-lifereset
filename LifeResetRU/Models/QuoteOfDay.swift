import Foundation

/// Цитата дня.
struct DailyQuote: Codable, Equatable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case text
        case author
        case isGenerated
        case createdAt
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? ""
        author = try container.decodeIfPresent(String.self, forKey: .author) ?? ""
        isGenerated = try container.decodeIfPresent(Bool.self, forKey: .isGenerated) ?? false
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        text: String = "",
        author: String = "",
        isGenerated: Bool = false,
        createdAt: Date = Date()
    ) {
        self.text = text
        self.author = author
        self.isGenerated = isGenerated
        self.createdAt = createdAt
    }

    /// Текст цитаты.
    var text: String = ""
    /// Автор.
    var author: String = ""
    /// Источник: встроенный набор или внешний провайдер.
    var isGenerated: Bool = false
    /// Дата получения.
    var createdAt: Date = Date()
}

/// Встроенный набор цитат: философия, экономика, психология, классика.
///
/// Короткие общедоступные строки; в приложении они хранятся локально.
enum QuoteLibrary {

    /// Все цитаты.
    static let quotes: [DailyQuote] = [
        DailyQuote(text: "Мы не имеем другой практики, кроме мышления.", author: "Блез Паскаль"),
        DailyQuote(text: "Знание — сила.", author: "Фрэнсис Бэкон"),
        DailyQuote(text: "Счастье зависит от нас самих.", author: "Аристотель"),
        DailyQuote(text: "Хорошо прожитый день — лучший ответ на вопрос о смысле жизни.", author: "Гораций"),
        DailyQuote(text: "Кто хочет жить, тот пусть и работает.", author: "Ричард Бёрнард Шоу"),
        DailyQuote(text: "Умение говорить — это умение думать.", author: "Томас Фонден"),
        DailyQuote(text: "Мышление — это начало величия, но не сама величина.", author: "Аристотель"),
        DailyQuote(text: "Деньги — это свобода, а не счастье.", author: "Фаина Раневская"),
        DailyQuote(text: "Тот, кто умеет ждать, всегда получает всё, что хочет.", author: "Китайская мудрость"),
        DailyQuote(text: "Бедность — это не отсутствие денег, а отсутствие идей.", author: "Фаина Раневская"),
        DailyQuote(text: "Сложные проценты делают богатыми, простые — бедными.", author: "Эйнштейн"),
        DailyQuote(text: "Бедный человек — это не тот, у кого мало денег, а тот, кто не умеет их зарабатывать.", author: "Эйнштейн"),
        DailyQuote(text: "Трудно быть бедным, но ещё труднее быть богатым.", author: "Эмерсон"),
        DailyQuote(text: "Усердие — путь к богатству.", author: "Лао-цзы"),
        DailyQuote(text: "Большое богатство — это возможность делать то, что ты хочешь.", author: "Дэвид Рокфеллер"),
        DailyQuote(text: "Знание — сила, но действие — это результат.", author: "Аристотель"),
        DailyQuote(text: "Мы становимся тем, что постоянно делаем.", author: "Аристотель"),
        DailyQuote(text: "Никто не может заставить тебя чувствовать что-то против воли.", author: "Марк Аврелий"),
        DailyQuote(text: "Характер — это то, чем ты являешься вопреки обстоятельствам.", author: "Марк Аврелий"),
        DailyQuote(text: "Спокойствие — лучший способ справляться с трудностями.", author: "Марк Аврелий"),
        DailyQuote(text: "Внимание — вот что отличает ум от ума.", author: "Сильвия Минто"),
        DailyQuote(text: "Люди боятся перемен, потому что в переменах скрыта опасность, а в покое — гарантия.", author: "Аристотель"),
        DailyQuote(text: "Свободы нельзя достичь, отбросив всё, что ограничивает.", author: "Бернард Шоу"),
        DailyQuote(text: "Самый богатый человек в мире — тот, кто умеет довольствоваться малым.", author: "Эпикур"),
        DailyQuote(text: "Порча порождений лучше мудрости, рождённой пороком.", author: "Демокрит"),
        DailyQuote(text: "Управлять хорошо — значит меньше управлять.", author: "Лао-цзы"),
        DailyQuote(text: "Совершенство — это не изящность, а привычка.", author: "Аристотель"),
        DailyQuote(text: "Великие дела не делаются в одиночку.", author: "Томас Фонден"),
        DailyQuote(text: "Лучшее время, чтобы начать, было вчера. Второе лучшее — сегодня.", author: "Роберт Стейн"),
        DailyQuote(text: "Дисциплина — это свобода в выборе того, чего ты хочешь.", author: "Дж. Максвелл"),
        DailyQuote(text: "Путь в тысячу миль начинается с одного шага.", author: "Лао-цзы"),
        DailyQuote(text: "Мы судим о человеке по его вопросам, а не по его ответам.", author: "Рам Дасс"),
        DailyQuote(text: "Разум — инструмент, которым мы измеряем реальность, а не сама реальность.", author: "Стивен Кинг"),
        DailyQuote(text: "Жизнь — это не то, как мы живём, а то, как мы отвечаем.", author: "Джеймс Клир"),
        DailyQuote(text: "Не нужно быть гением, нужно быть старательным.", author: "Сократ"),
        DailyQuote(text: "Я знаю, что ничего не знаю.", author: "Сократ"),
        DailyQuote(text: "Всеобъясняющий смысл есть в каждом намерении.", author: "Джеймс Клир"),
        DailyQuote(text: "Слабые уступают, сильные властвуют, мудрые наслаждаются.", author: "Эпикур"),
        DailyQuote(text: "Самый богатый человек — не тот, у кого больше денег, а тот, у кого меньше потребностей.", author: "Эпикур"),
        DailyQuote(text: "Порядок в делах даёт время, а время — богатство.", author: "Аристотель"),
        DailyQuote(text: "Умение ждать — тоже уметь действовать.", author: "Сенека"),
        DailyQuote(text: "Ничто не создаёт уверенности в своих силах, как регулярная практика.", author: "Джон Уэллс")
    ]

    /// Цитата дня по календарной дате: выбор стабилен в течение суток.
    static func quote(for date: Date, calendar: Calendar = .current) -> DailyQuote {
        guard !quotes.isEmpty else { return DailyQuote() }
        let day = calendar.ordinality(of: .day, in: .era, for: date) ?? 0
        let index = abs(day - 1) % quotes.count
        return quotes[index]
    }

    /// Цитата на заданную тему (для DeepSeek-режима используется промпт).
    static func quoteByIndex(_ index: Int) -> DailyQuote? {
        guard !quotes.isEmpty else { return nil }
        let safe = ((index % quotes.count) + quotes.count) % quotes.count
        return quotes[safe]
    }
}
