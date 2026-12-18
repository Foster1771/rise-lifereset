import Foundation

/// Источник расчёта калорий.
enum CalorieSource: String, Codable, CaseIterable, Identifiable, Hashable {
    case metLocal
    case deepSeek
    case spru
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .metLocal: return "Локальный MET"
        case .deepSeek: return "DeepSeek"
        case .spru: return "Spru"
        case .manual: return "Вручную"
        }
    }

    var icon: String {
        switch self {
        case .metLocal: return "function"
        case .deepSeek: return "sparkles"
        case .spru: return "bubble.left.and.text.bubble.right.fill"
        case .manual: return "pencil"
        }
    }
}

/// Входные параметры расчёта (для кэша и промпта).
struct CalorieQuery: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case exercise
        case minutes
        case intensity
        case sex
        case age
        case heightCm
        case weightKg
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        exercise = try container.decodeIfPresent(String.self, forKey: .exercise) ?? ""
        minutes = try container.decodeIfPresent(Double.self, forKey: .minutes) ?? 30
        intensity = try container.decodeIfPresent(WorkoutIntensity.self, forKey: .intensity) ?? .moderate
        sex = try container.decodeIfPresent(Gender.self, forKey: .sex) ?? .preferNotToSay
        age = try container.decodeIfPresent(Int.self, forKey: .age) ?? 30
        heightCm = try container.decodeIfPresent(Double.self, forKey: .heightCm) ?? 170
        weightKg = try container.decodeIfPresent(Double.self, forKey: .weightKg) ?? 70
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        exercise: String = "",
        minutes: Double = 30,
        intensity: WorkoutIntensity = .moderate,
        sex: Gender = .preferNotToSay,
        age: Int = 30,
        heightCm: Double = 170,
        weightKg: Double = 70
    ) {
        self.exercise = exercise
        self.minutes = minutes
        self.intensity = intensity
        self.sex = sex
        self.age = age
        self.heightCm = heightCm
        self.weightKg = weightKg
    }

    var exercise: String = ""
    var minutes: Double = 30
    var intensity: WorkoutIntensity = .moderate
    var sex: Gender = .preferNotToSay
    var age: Int = 30
    var heightCm: Double = 170
    var weightKg: Double = 70

    /// Ключ кэша: одинаковые параметры — одинаковый ответ.
    var cacheKey: String {
        let exerciseKey = exercise.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return "\(exerciseKey)|\(Int(minutes))|\(intensity.rawValue)|\(sex.rawValue)|\(age)|\(Int(heightCm))|\(Int(weightKg))"
    }
}

/// Тренировка с рассчитанными калориями.
struct ExerciseSession: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case exercise
        case minutes
        case intensity
        case date
        case calories
        case source
        case metValue
        case sources
        case calculatedAt
        case fromCache
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        exercise = try container.decodeIfPresent(String.self, forKey: .exercise) ?? ""
        minutes = try container.decodeIfPresent(Double.self, forKey: .minutes) ?? 30
        intensity = try container.decodeIfPresent(WorkoutIntensity.self, forKey: .intensity) ?? .moderate
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        calories = try container.decodeIfPresent(Double.self, forKey: .calories)
        source = try container.decodeIfPresent(CalorieSource.self, forKey: .source) ?? .metLocal
        metValue = try container.decodeIfPresent(Double.self, forKey: .metValue)
        sources = try container.decodeIfPresent([String].self, forKey: .sources) ?? []
        calculatedAt = try container.decodeIfPresent(Date.self, forKey: .calculatedAt) ?? Date()
        fromCache = try container.decodeIfPresent(Bool.self, forKey: .fromCache) ?? false
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        exercise: String = "",
        minutes: Double = 30,
        intensity: WorkoutIntensity = .moderate,
        date: Date = Date(),
        calories: Double? = nil,
        source: CalorieSource = .metLocal,
        metValue: Double? = nil,
        sources: [String] = [],
        calculatedAt: Date = Date(),
        fromCache: Bool = false
    ) {
        self.id = id
        self.exercise = exercise
        self.minutes = minutes
        self.intensity = intensity
        self.date = date
        self.calories = calories
        self.source = source
        self.metValue = metValue
        self.sources = sources
        self.calculatedAt = calculatedAt
        self.fromCache = fromCache
    }

    var id: UUID = UUID()
    /// Название упражнения (свободный ввод).
    var exercise: String = ""
    /// Длительность, минут.
    var minutes: Double = 30
    var intensity: WorkoutIntensity = .moderate
    /// Дата (день, к которому относятся активные калории).
    var date: Date = Date()
    /// Рассчитанные ккал, nil если расчёт не удался.
    var calories: Double? = nil
    /// Источник расчёта.
    var source: CalorieSource = .metLocal
    /// Использованное значение MET (для локального расчёта).
    var metValue: Double? = nil
    /// Ссылки на источники (веб-поиск, источник MET).
    var sources: [String] = []
    /// Дата расчёта.
    var calculatedAt: Date = Date()
    /// Отметка, что ответ взят из локального кэша.
    var fromCache: Bool = false
}

/// Кэш ответов внешних провайдеров (чтобы не спрашивать одно и то же).
struct CalorieCacheEntry: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case key
        case calories
        case explanation
        case metValue
        case sources
        case source
        case createdAt
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        key = try container.decode(String.self, forKey: .key)
        calories = try container.decode(Double.self, forKey: .calories)
        explanation = try container.decode(String.self, forKey: .explanation)
        metValue = try container.decodeIfPresent(Double.self, forKey: .metValue)
        sources = try container.decode([String].self, forKey: .sources)
        source = try container.decode(CalorieSource.self, forKey: .source)
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        key: String,
        calories: Double,
        explanation: String,
        metValue: Double?,
        sources: [String],
        source: CalorieSource,
        createdAt: Date = Date()
    ) {
        self.key = key
        self.calories = calories
        self.explanation = explanation
        self.metValue = metValue
        self.sources = sources
        self.source = source
        self.createdAt = createdAt
    }

    var id: String { key }
    var key: String
    var calories: Double
    var explanation: String
    var metValue: Double?
    var sources: [String]
    var source: CalorieSource
    var createdAt: Date = Date()
}
