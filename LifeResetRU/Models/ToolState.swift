import Foundation

/// Сессия таймера фокуса.
struct FocusSession: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case date
        case workMinutes
        case completedCycles
        case xpAwarded
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        workMinutes = try container.decodeIfPresent(Int.self, forKey: .workMinutes) ?? 25
        completedCycles = try container.decodeIfPresent(Int.self, forKey: .completedCycles) ?? 1
        xpAwarded = try container.decodeIfPresent(Int.self, forKey: .xpAwarded) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        workMinutes: Int = 25,
        completedCycles: Int = 1,
        xpAwarded: Int = 0
    ) {
        self.id = id
        self.date = date
        self.workMinutes = workMinutes
        self.completedCycles = completedCycles
        self.xpAwarded = xpAwarded
    }

    var id: UUID = UUID()
    var date: Date = Date()
    var workMinutes: Int = 25
    var completedCycles: Int = 1
    var xpAwarded: Int = 0
}

/// Сессия медитации.
struct MeditationSession: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case date
        case cycles
        case minutes
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        cycles = try container.decodeIfPresent(Int.self, forKey: .cycles) ?? 0
        minutes = try container.decodeIfPresent(Int.self, forKey: .minutes) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        cycles: Int = 0,
        minutes: Int = 0
    ) {
        self.id = id
        self.date = date
        self.cycles = cycles
        self.minutes = minutes
    }

    var id: UUID = UUID()
    var date: Date = Date()
    var cycles: Int = 0
    var minutes: Int = 0
}

/// Приём пищи.
struct CalorieEntry: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case date
        case name
        case calories
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        calories = try container.decodeIfPresent(Int.self, forKey: .calories) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        name: String = "",
        calories: Int = 0
    ) {
        self.id = id
        self.date = date
        self.name = name
        self.calories = calories
    }

    var id: UUID = UUID()
    var date: Date = Date()
    var name: String = ""
    var calories: Int = 0
}

/// Конспект книги.
struct BookNote: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case author
        case notes
        case status
        case addedDate
        case finishedDate
        case xpAwarded
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        author = try container.decodeIfPresent(String.self, forKey: .author) ?? ""
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        status = try container.decodeIfPresent(BookStatus.self, forKey: .status) ?? .reading
        addedDate = try container.decodeIfPresent(Date.self, forKey: .addedDate) ?? Date()
        finishedDate = try container.decodeIfPresent(Date.self, forKey: .finishedDate)
        xpAwarded = try container.decodeIfPresent(Int.self, forKey: .xpAwarded) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        title: String = "",
        author: String = "",
        notes: String = "",
        status: BookStatus = .reading,
        addedDate: Date = Date(),
        finishedDate: Date? = nil,
        xpAwarded: Int = 0
    ) {
        self.id = id
        self.title = title
        self.author = author
        self.notes = notes
        self.status = status
        self.addedDate = addedDate
        self.finishedDate = finishedDate
        self.xpAwarded = xpAwarded
    }

    var id: UUID = UUID()
    var title: String = ""
    var author: String = ""
    var notes: String = ""
    var status: BookStatus = .reading
    var addedDate: Date = Date()
    var finishedDate: Date? = nil
    var xpAwarded: Int = 0
}

/// Статус книги.
enum BookStatus: String, Codable, CaseIterable, Identifiable {
    case planned
    case reading
    case finished

    var id: String { rawValue }

    var title: String {
        switch self {
        case .planned: return "В планах"
        case .reading: return "Читаю"
        case .finished: return "Прочитано"
        }
    }
}

/// Настройки «мягкого» блокировщика экрана.
struct ScreenBlockerSettings: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case limitMinutes
        case isEnabled
        case soundEnabled
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        limitMinutes = try container.decodeIfPresent(Int.self, forKey: .limitMinutes) ?? 30
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        soundEnabled = try container.decodeIfPresent(Bool.self, forKey: .soundEnabled) ?? true
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        limitMinutes: Int = 30,
        isEnabled: Bool = false,
        soundEnabled: Bool = true
    ) {
        self.limitMinutes = limitMinutes
        self.isEnabled = isEnabled
        self.soundEnabled = soundEnabled
    }

    var limitMinutes: Int = 30
    var isEnabled: Bool = false
    var soundEnabled: Bool = true
}

/// Состояние инструментов.
struct ToolState: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case focusSessions
        case meditationSessions
        case calorieEntries
        case books
        case screenBlocker
        case dailyCalorieBudget
        case focusMinutesToday
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        focusSessions = try container.decodeIfPresent([FocusSession].self, forKey: .focusSessions) ?? []
        meditationSessions = try container.decodeIfPresent([MeditationSession].self, forKey: .meditationSessions) ?? []
        calorieEntries = try container.decodeIfPresent([CalorieEntry].self, forKey: .calorieEntries) ?? []
        books = try container.decodeIfPresent([BookNote].self, forKey: .books) ?? []
        screenBlocker = try container.decodeIfPresent(ScreenBlockerSettings.self, forKey: .screenBlocker) ?? ScreenBlockerSettings()
        dailyCalorieBudget = try container.decodeIfPresent(Int.self, forKey: .dailyCalorieBudget) ?? 2000
        focusMinutesToday = try container.decodeIfPresent(Int.self, forKey: .focusMinutesToday) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        focusSessions: [FocusSession] = [],
        meditationSessions: [MeditationSession] = [],
        calorieEntries: [CalorieEntry] = [],
        books: [BookNote] = [],
        screenBlocker: ScreenBlockerSettings = ScreenBlockerSettings(),
        dailyCalorieBudget: Int = 2000,
        focusMinutesToday: Int = 0
    ) {
        self.focusSessions = focusSessions
        self.meditationSessions = meditationSessions
        self.calorieEntries = calorieEntries
        self.books = books
        self.screenBlocker = screenBlocker
        self.dailyCalorieBudget = dailyCalorieBudget
        self.focusMinutesToday = focusMinutesToday
    }

    var focusSessions: [FocusSession] = []
    var meditationSessions: [MeditationSession] = []
    var calorieEntries: [CalorieEntry] = []
    var books: [BookNote] = []
    var screenBlocker: ScreenBlockerSettings = ScreenBlockerSettings()
    /// Дневной бюджет калорий (пересчитывается из профиля, но хранится вручную).
    var dailyCalorieBudget: Int = 2000
    /// Сколько минут фокуса уже набрано сегодня.
    var focusMinutesToday: Int = 0

    /// Базовый метаболизм по формуле Миффлина — Сан Жеора.
    static func bmr(weightKg: Double, heightCm: Double, age: Int, gender: Gender) -> Double {
        let base = 10 * weightKg + 6.25 * heightCm - 5 * Double(age)
        switch gender {
        case .male: return base + 5
        case .female: return base - 161
        default: return base - 78
        }
    }

    /// Рекомендуемый дневной бюджет калорий (BMR × активность).
    static func recommendedBudget(weightKg: Double, heightCm: Double, age: Int, gender: Gender) -> Int {
        let bmrValue = bmr(weightKg: weightKg, heightCm: heightCm, age: age, gender: gender)
        return Int((bmrValue * 1.4).rounded())
    }

    /// Калории, съеденные сегодня.
    func caloriesToday(on date: Date = Date()) -> Int {
        let calendar = Calendar.current
        return calorieEntries
            .filter { calendar.isDate($0.date, inSameDayAs: date) }
            .reduce(0) { $0 + $1.calories }
    }
}
