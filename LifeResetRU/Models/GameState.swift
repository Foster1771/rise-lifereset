import Foundation

/// Пять базовых атрибутов + «восстановление» (сон) — см. README.
struct GameAttributes: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case wisdom
        case confidence
        case strength
        case discipline
        case focus
        case recovery
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        wisdom = try container.decodeIfPresent(Int.self, forKey: .wisdom) ?? 10
        confidence = try container.decodeIfPresent(Int.self, forKey: .confidence) ?? 10
        strength = try container.decodeIfPresent(Int.self, forKey: .strength) ?? 10
        discipline = try container.decodeIfPresent(Int.self, forKey: .discipline) ?? 10
        focus = try container.decodeIfPresent(Int.self, forKey: .focus) ?? 10
        recovery = try container.decodeIfPresent(Int.self, forKey: .recovery) ?? 10
    }

    var wisdom: Int = 10
    var confidence: Int = 10
    var strength: Int = 10
    var discipline: Int = 10
    var focus: Int = 10
    var recovery: Int = 10

    /// Атрибуты по умолчанию (старт программы).
    static let initial = GameAttributes()

    init(wisdom: Int = 10, confidence: Int = 10, strength: Int = 10, discipline: Int = 10, focus: Int = 10, recovery: Int = 10) {
        self.wisdom = wisdom
        self.confidence = confidence
        self.strength = strength
        self.discipline = discipline
        self.focus = focus
        self.recovery = recovery
    }

    /// Устойчивое к старым файлам декодирование: отсутствующие поля берутся по умолчанию.

}

/// Состояние игрока: XP, уровень, серии, пропуски, атрибуты, дневник.
struct GameState: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case xp
        case level
        case rankName
        case streak
        case bestStreak
        case missedDays
        case attributes
        case journal
        case completedDays
        case currentDay
        case programCompleted
        case awardedWeeks
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        level = try container.decodeIfPresent(Int.self, forKey: .level) ?? 1
        rankName = try container.decodeIfPresent(String.self, forKey: .rankName) ?? "Новичок"
        streak = try container.decodeIfPresent(Int.self, forKey: .streak) ?? 0
        bestStreak = try container.decodeIfPresent(Int.self, forKey: .bestStreak) ?? 0
        missedDays = try container.decodeIfPresent([Int].self, forKey: .missedDays) ?? []
        attributes = try container.decodeIfPresent(GameAttributes.self, forKey: .attributes) ?? GameAttributes()
        journal = try container.decodeIfPresent([JournalEntry].self, forKey: .journal) ?? []
        completedDays = try container.decodeIfPresent([Int].self, forKey: .completedDays) ?? []
        currentDay = try container.decodeIfPresent(Int.self, forKey: .currentDay) ?? 1
        programCompleted = try container.decodeIfPresent(Bool.self, forKey: .programCompleted) ?? false
        awardedWeeks = try container.decodeIfPresent([Int].self, forKey: .awardedWeeks) ?? []
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        xp: Int = 0,
        level: Int = 1,
        rankName: String = "Новичок",
        streak: Int = 0,
        bestStreak: Int = 0,
        missedDays: [Int] = [],
        attributes: GameAttributes = GameAttributes(),
        journal: [JournalEntry] = [],
        completedDays: [Int] = [],
        currentDay: Int = 1,
        programCompleted: Bool = false,
        awardedWeeks: [Int] = []
    ) {
        self.xp = xp
        self.level = level
        self.rankName = rankName
        self.streak = streak
        self.bestStreak = bestStreak
        self.missedDays = missedDays
        self.attributes = attributes
        self.journal = journal
        self.completedDays = completedDays
        self.currentDay = currentDay
        self.programCompleted = programCompleted
        self.awardedWeeks = awardedWeeks
    }

    var xp: Int = 0
    var level: Int = 1
    var rankName: String = "Новичок"
    var streak: Int = 0
    var bestStreak: Int = 0
    var missedDays: [Int] = []
    var attributes: GameAttributes = GameAttributes()
    var journal: [JournalEntry] = []
    /// Дни программы, в которые выполнен хотя бы один квест.
    var completedDays: [Int] = []
    /// Текущий день программы (1…66).
    var currentDay: Int = 1
    /// Флаг: вся 66-дневная программа пройдена.
    var programCompleted: Bool = false
    /// Недели, за которые уже выдан бонус.
    var awardedWeeks: [Int] = []

}
