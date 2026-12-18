import Foundation

/// Интенсивность программы и привычки.
enum Intensity: String, Codable, CaseIterable, Identifiable {
    case easy
    case medium
    case hard

    var id: String { rawValue }

    var title: String {
        switch self {
        case .easy: return "Легко"
        case .medium: return "Средне"
        case .hard: return "Сложно"
        }
    }

    var subtitle: String {
        switch self {
        case .easy: return "Минимальная нагрузка, больше дней на перестройку"
        case .medium: return "Оптимальный баланс для большинства"
        case .hard: return "Плотный график и максимальный рост показателей"
        }
    }

    /// Множитель объёма (длительности/повторов) для привычки.
    var volumeMultiplier: Double {
        switch self {
        case .easy: return 0.7
        case .medium: return 1.0
        case .hard: return 1.4
        }
    }

    /// Множитель XP за выполнение.
    var xpMultiplier: Double {
        switch self {
        case .easy: return 0.8
        case .medium: return 1.0
        case .hard: return 1.5
        }
    }

    /// Следующая ступень прогрессии.
    var next: Intensity? {
        switch self {
        case .easy: return .medium
        case .medium: return .hard
        case .hard: return nil
        }
    }
}

/// Категория привычки.
enum HabitCategory: String, Codable, CaseIterable, Identifiable {
    case sleep
    case water
    case sport
    case nutrition
    case study
    case screenTime
    case meditation
    case finance
    case social
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sleep: return "Сон"
        case .water: return "Вода"
        case .sport: return "Спорт"
        case .nutrition: return "Питание"
        case .study: return "Учёба"
        case .screenTime: return "Экранное время"
        case .meditation: return "Медитация"
        case .finance: return "Финансы"
        case .social: return "Общение"
        case .other: return "Прочее"
        }
    }

    var icon: String {
        switch self {
        case .sleep: return "moon.zzz.fill"
        case .water: return "drop.fill"
        case .sport: return "figure.run"
        case .nutrition: return "fork.knife"
        case .study: return "book.fill"
        case .screenTime: return "iphone"
        case .meditation: return "figure.mind.and.body"
        case .finance: return "rublesign.circle.fill"
        case .social: return "person.2.fill"
        case .other: return "checkmark.circle.fill"
        }
    }
}

/// Тип привычки — что именно нужно сделать.
enum HabitKind: String, Codable, CaseIterable, Identifiable {
    case boolean
    case count
    case duration
    case distance
    case time

    var id: String { rawValue }

    var title: String {
        switch self {
        case .boolean: return "Да / нет"
        case .count: return "Количество"
        case .duration: return "Длительность"
        case .distance: return "Расстояние"
        case .time: return "Время"
        }
    }

    var defaultUnit: String {
        switch self {
        case .boolean: return ""
        case .count: return "раз"
        case .duration: return "мин"
        case .distance: return "км"
        case .time: return ""
        }
    }

    /// Требует ли настройки значения.
    var hasValue: Bool { self != .boolean }
}

/// Применимость привычки в программе.
enum HabitScope: String, Codable, CaseIterable, Identifiable {
    case currentWeek
    case allWeeks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .currentWeek: return "Только текущая неделя"
        case .allWeeks: return "Все недели"
        }
    }
}

/// Привычка — базовая единица программы.
struct Habit: Identifiable, Codable, Hashable, Sendable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case title
        case category
        case kind
        case targetValue
        case unit
        case timesPerWeek
        case isDaily
        case intensity
        case scope
        case icon
        case isActive
        case healthMetric
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        category = try container.decodeIfPresent(HabitCategory.self, forKey: .category) ?? .other
        kind = try container.decodeIfPresent(HabitKind.self, forKey: .kind) ?? .boolean
        targetValue = try container.decodeIfPresent(Double.self, forKey: .targetValue) ?? 1
        unit = try container.decodeIfPresent(String.self, forKey: .unit) ?? ""
        timesPerWeek = try container.decodeIfPresent(Int.self, forKey: .timesPerWeek) ?? 7
        isDaily = try container.decodeIfPresent(Bool.self, forKey: .isDaily) ?? true
        intensity = try container.decodeIfPresent(Intensity.self, forKey: .intensity) ?? .medium
        scope = try container.decodeIfPresent(HabitScope.self, forKey: .scope) ?? .allWeeks
        icon = try container.decodeIfPresent(String.self, forKey: .icon) ?? "checkmark.circle.fill"
        isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        healthMetric = try container.decodeIfPresent(HealthMetric.self, forKey: .healthMetric)
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        title: String = "",
        category: HabitCategory = .other,
        kind: HabitKind = .boolean,
        targetValue: Double = 1,
        unit: String = "",
        timesPerWeek: Int = 7,
        isDaily: Bool = true,
        intensity: Intensity = .medium,
        scope: HabitScope = .allWeeks,
        icon: String = "checkmark.circle.fill",
        isActive: Bool = true,
        healthMetric: HealthMetric? = nil
    ) {
        self.id = id
        self.title = title
        self.category = category
        self.kind = kind
        self.targetValue = targetValue
        self.unit = unit
        self.timesPerWeek = timesPerWeek
        self.isDaily = isDaily
        self.intensity = intensity
        self.scope = scope
        self.icon = icon
        self.isActive = isActive
        self.healthMetric = healthMetric
    }

    var id: UUID = UUID()
    var title: String = ""
    var category: HabitCategory = .other
    var kind: HabitKind = .boolean
    var targetValue: Double = 1
    var unit: String = ""
    var timesPerWeek: Int = 7
    var isDaily: Bool = true
    var intensity: Intensity = .medium
    var scope: HabitScope = .allWeeks
    var icon: String = "checkmark.circle.fill"
    var isActive: Bool = true
    /// Метрика здоровья, если привычка измеряется по данным Здоровья/тренировок.
    /// Для таких квестов выполнение засчитывается автоматически.
    var healthMetric: HealthMetric? = nil


    /// Устойчивое к старым сохранениям декодирование:
    /// отсутствующие поля берутся из значений по умолчанию.


    /// Нормализованная единица измерения.
    var displayUnit: String {
        unit.isEmpty ? kind.defaultUnit : unit
    }

    /// Текст цели, например «7 часов» или «30 раз».
    var targetText: String {
        if let healthMetric {
            let rounded = targetValue == targetValue.rounded() ? String(Int(targetValue)) : String(format: "%.1f", targetValue)
            return "\(rounded) \(healthMetric.unit)"
        }
        switch kind {
        case .boolean:
            return "Выполнить"
        case .time:
            let hour = Int(targetValue) % 24
            let minute = Int(targetValue.truncatingRemainder(dividingBy: 1) * 60)
            return String(format: "%02d:%02d", hour, minute)
        default:
            let rounded = targetValue == targetValue.rounded() ? String(Int(targetValue)) : String(format: "%.1f", targetValue)
            return displayUnit.isEmpty ? rounded : "\(rounded) \(displayUnit)"
        }
    }
}
