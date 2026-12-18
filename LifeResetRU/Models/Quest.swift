import Foundation

/// Квест — задание дня программы, привязанное к привычке.
struct Quest: Identifiable, Codable, Hashable, Sendable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case habitId
        case day
        case week
        case targetValue
        case isBoolean
        case completed
        case completedDate
        case xp
        case metric
        case progress
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        habitId = try container.decodeIfPresent(UUID.self, forKey: .habitId) ?? UUID()
        day = try container.decodeIfPresent(Int.self, forKey: .day) ?? 1
        week = try container.decodeIfPresent(Int.self, forKey: .week) ?? 1
        targetValue = try container.decodeIfPresent(Double.self, forKey: .targetValue) ?? 1
        isBoolean = try container.decodeIfPresent(Bool.self, forKey: .isBoolean) ?? true
        completed = try container.decodeIfPresent(Bool.self, forKey: .completed) ?? false
        completedDate = try container.decodeIfPresent(Date.self, forKey: .completedDate)
        xp = try container.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        metric = try container.decodeIfPresent(HealthMetric.self, forKey: .metric)
        progress = try container.decodeIfPresent(Double.self, forKey: .progress) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        habitId: UUID = UUID(),
        day: Int = 1,
        week: Int = 1,
        targetValue: Double = 1,
        isBoolean: Bool = true,
        completed: Bool = false,
        completedDate: Date? = nil,
        xp: Int = 0,
        metric: HealthMetric? = nil,
        progress: Double = 0
    ) {
        self.id = id
        self.habitId = habitId
        self.day = day
        self.week = week
        self.targetValue = targetValue
        self.isBoolean = isBoolean
        self.completed = completed
        self.completedDate = completedDate
        self.xp = xp
        self.metric = metric
        self.progress = progress
    }

    var id: UUID = UUID()
    var habitId: UUID = UUID()
    var day: Int = 1
    var week: Int = 1
    var targetValue: Double = 1
    var isBoolean: Bool = true
    var completed: Bool = false
    var completedDate: Date? = nil
    var xp: Int = 0
    /// Метрика здоровья, если квест считается по данным Здоровья или тренировки.
    var metric: HealthMetric? = nil
    /// Прогресс 0…1 по метрике (для автоматических квестов).
    var progress: Double = 0


    /// День недели программы (1…66).
    var isDone: Bool { completed }
}
