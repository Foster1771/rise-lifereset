import Foundation

/// План недели: набор привычек, интенсивность, фокус недели.
struct WeekPlan: Identifiable, Codable, Hashable, Sendable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case week
        case habits
        case intensity
        case focus
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        week = try container.decodeIfPresent(Int.self, forKey: .week) ?? 1
        habits = try container.decodeIfPresent([Habit].self, forKey: .habits) ?? []
        intensity = try container.decodeIfPresent(Intensity.self, forKey: .intensity) ?? .medium
        focus = try container.decodeIfPresent(String.self, forKey: .focus) ?? ""
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        week: Int = 1,
        habits: [Habit] = [],
        intensity: Intensity = .medium,
        focus: String = ""
    ) {
        self.id = id
        self.week = week
        self.habits = habits
        self.intensity = intensity
        self.focus = focus
    }

    var id: UUID = UUID()
    var week: Int = 1
    var habits: [Habit] = []
    var intensity: Intensity = .medium
    var focus: String = ""
}

/// Программа — 10 недель по 66 дней.
struct Program: Codable, Hashable, Sendable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case weeks
        case startDate
        case totalDays
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        weeks = try container.decodeIfPresent([WeekPlan].self, forKey: .weeks) ?? []
        startDate = try container.decodeIfPresent(Date.self, forKey: .startDate)
        totalDays = try container.decodeIfPresent(Int.self, forKey: .totalDays) ?? 66
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        weeks: [WeekPlan] = [],
        startDate: Date? = nil,
        totalDays: Int = 66
    ) {
        self.weeks = weeks
        self.startDate = startDate
        self.totalDays = totalDays
    }

    var weeks: [WeekPlan] = []
    /// Начало программы (дата).
    var startDate: Date? = nil
    /// Целевая длительность в днях.
    var totalDays: Int = 66

    static let weekCount = 10
    static let daysPerWeek = 7
    static let totalProgramDays = 66

    /// Дата окончания программы (старт + 65 дней).
    var endDate: Date? {
        guard let startDate else { return nil }
        return Calendar.current.date(byAdding: .day, value: totalDays - 1, to: startDate)
    }

    /// План конкретной недели (1…10).
    func week(_ number: Int) -> WeekPlan? {
        weeks.first { $0.week == number }
    }

    /// Дата для дня программы (1…66).
    func date(forDay day: Int) -> Date? {
        guard let startDate else { return nil }
        return Calendar.current.date(byAdding: .day, value: day - 1, to: startDate)
    }

    /// Номер дня программы для даты (nil, если дата вне программы).
    func day(for date: Date) -> Int? {
        guard let startDate else { return nil }
        let calendar = Calendar.current
        guard let start = calendar.startOfDay(for: startDate),
              let current = calendar.startOfDay(for: date) else { return nil }
        let diff = calendar.dateComponents([.day], from: start, to: current).day ?? 0
        let day = diff + 1
        guard day >= 1, day <= totalProgramDays else { return nil }
        return day
    }
}
