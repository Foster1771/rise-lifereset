import Foundation

/// Интенсивность нагрузки.
enum WorkoutIntensity: String, Codable, CaseIterable, Identifiable, Hashable {
    case light
    case moderate
    case vigorous

    var id: String { rawValue }

    var title: String {
        switch self {
        case .light: return "Лёгкая"
        case .moderate: return "Средняя"
        case .vigorous: return "Высокая"
        }
    }

    var icon: String {
        switch self {
        case .light: return "tortoise.fill"
        case .moderate: return "hare.fill"
        case .vigorous: return "flame.fill"
        }
    }

    /// Множитель к базовому MET.
    var metFactor: Double {
        switch self {
        case .light: return 0.85
        case .moderate: return 1.0
        case .vigorous: return 1.2
        }
    }
}

/// Тип упражнения (для поправочного коэффициента).
enum ExerciseKind: String, Codable, CaseIterable, Identifiable, Hashable {
    case cardio
    case strength
    case flexibility

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cardio: return "Кардио"
        case .strength: return "Силовая"
        case .flexibility: return "Растяжка"
        }
    }

    /// Поправочный коэффициент: у силовых MET уже «нетто» — режем 10%.
    var correctionFactor: Double {
        switch self {
        case .cardio: return 1.0
        case .strength: return 0.9
        case .flexibility: return 0.9
        }
    }
}

/// Локальный MET-калькулятор: работает офлайн, без ключей и без сети.
///
/// Формула: ккал = MET × 3,5 × вес(кг) / 200 × минуты.
enum MetCalculator {

    /// Запись в таблице MET.
    struct Entry: Identifiable, Hashable {
        var id: String { key }
        /// Ключ для поиска (английский, нижний регистр).
        var key: String
        /// Название для интерфейса.
        var title: String
        /// Базовое значение MET.
        var met: Double
        /// Тип упражнения.
        var kind: ExerciseKind
        /// Ссылка на источник значения MET.
        var source: String
    }

    /// Встроенная таблица MET (Compendium of Physical Activities / Wikipedia).
    static let table: [Entry] = [
        Entry(key: "sitting quiet", title: "Сидеть спокойно", met: 1.3, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "walking 2 mph", title: "Ходьба 3,2 км/ч", met: 2.8, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "walking 3 mph", title: "Ходьба 4,8 км/ч", met: 3.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "walking 4 mph", title: "Ходьба 6,4 км/ч (быстрая)", met: 3.8, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "walking 4.5 mph", title: "Ходьба 7,2 км/ч", met: 4.3, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "jogging 8 mph", title: "Бег 12,9 км/ч", met: 8.3, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "running 8.1 mph", title: "Бег 13 км/ч", met: 12.9, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "running 9.3 mph", title: "Бег 15 км/ч", met: 14.6, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "cycling 10 mph", title: "Велосипед 16 км/ч", met: 6.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "cycling 12 mph", title: "Велосипед 19 км/ч", met: 8.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "swimming leisurely", title: "Плавание спокойно", met: 8.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "swimming fast", title: "Плавание быстро", met: 11.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "strength training", title: "Силовая тренировка", met: 5.0, kind: .strength, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "circuit training", title: "Круговая тренировка", met: 8.0, kind: .strength, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "weight lifting", title: "Подъём штанги", met: 5.0, kind: .strength, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "rope skipping", title: "Скакалка", met: 11.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "jump rope moderate", title: "Скакалка (умеренно)", met: 9.8, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "yoga", title: "Йога", met: 2.5, kind: .flexibility, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "pilates", title: "Пилатес", met: 3.0, kind: .flexibility, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "stretching", title: "Растяжка", met: 2.3, kind: .flexibility, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "rowing", title: "Гребля", met: 7.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "elliptical", title: "Эллиптический тренажёр", met: 5.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "stair climbing", title: "Подъём по лестнице", met: 8.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "hiking", title: "Поход в горы", met: 6.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "dancing", title: "Танцы", met: 5.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "housework", title: "Домашняя работа", met: 3.3, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "gardening", title: "Работа в саду", met: 3.8, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "tennis", title: "Теннис", met: 7.3, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "badminton", title: "Бадминтон", met: 5.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "basketball", title: "Баскетбол", met: 6.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "football", title: "Футбол", met: 7.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "skating", title: "Коньки/ролики", met: 5.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "skiing", title: "Лыжи", met: 7.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "hiit", title: " HIIT", met: 8.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "boxing", title: "Бокс", met: 7.8, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "martial arts", title: "Единоборства", met: 5.5, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"),
        Entry(key: "climbing", title: "Скалолазание", met: 8.0, kind: .cardio, source: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task")
    ]

    /// Подсказки для поля ввода упражнения.
    static var suggestions: [String] {
        table.map { $0.title }
    }

    /// Ищет упражнение по названию (в том числе по русским синонимам).
    static func find(exercise: String) -> Entry? {
        let text = exercise.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !text.isEmpty else { return nil }
        if let exact = table.first(where: { $0.key == text || $0.title.lowercased() == text }) {
            return exact
        }
        let synonyms: [String: String] = [
            "бег": "running 8.1 mph",
            "пробежка": "running 8.1 mph",
            "ходьба": "walking 3 mph",
            "прогулка": "walking 3 mph",
            "велосипед": "cycling 10 mph",
            "плавание": "swimming leisurely",
            "силовая": "strength training",
            "скакалка": "rope skipping",
            "йога": "yoga",
            "растяжка": "stretching",
            "лестница": "stair climbing",
            "танцы": "dancing"
        ]
        for (key, value) in synonyms where text.contains(key) {
            if let entry = table.first(where: { $0.key == value }) { return entry }
        }
        if let partial = table.first(where: { $0.title.lowercased().contains(text) || text.contains($0.key) }) {
            return partial
        }
        return nil
    }

    /// Базовое MET для упражнения (с учётом интенсивности), nil если не найдено.
    static func metValue(exercise: String, intensity: WorkoutIntensity) -> Double? {
        guard let entry = find(exercise: exercise) else { return nil }
        return entry.met * intensity.metFactor
    }

    /// Тип упражнения по названию.
    static func kind(for exercise: String) -> ExerciseKind {
        find(exercise: exercise)?.kind ?? .cardio
    }

    /// Расчёт калорий.
    ///
    /// Формула: MET × 3,5 × вес(кг) / 200 × минуты, с поправкой на тип упражнения.
    /// Возвращает nil при нулевом весе, нулевых минутах или неизвестном упражнении.
    static func calories(met: Double, weightKg: Double, minutes: Double, kind: ExerciseKind) -> Double? {
        guard weightKg > 0, minutes > 0, met > 0 else { return nil }
        let value = met * 3.5 * weightKg / 200 * minutes * kind.correctionFactor
        guard value.isFinite, value > 0 else { return nil }
        return value
    }

    /// Расчёт калорий по названию упражнения.
    static func calories(exercise: String, weightKg: Double, minutes: Double, intensity: WorkoutIntensity) -> Double? {
        guard let met = metValue(exercise: exercise, intensity: intensity) else { return nil }
        return calories(met: met, weightKg: weightKg, minutes: minutes, kind: kind(for: exercise))
    }

    /// Текстовая формула для показа в интерфейсе.
    static func formulaText(met: Double, weightKg: Double, minutes: Double) -> String {
        let metText = met.formatted(.number.precision(.fractionLength(1)))
        let weightText = weightKg.formatted(.number.precision(.fractionLength(1)))
        let minutesText = minutes.formatted(.number.precision(.fractionLength(0)))
        return "MET \(metText) × 3,5 × \(weightText) кг ÷ 200 × \(minutesText) мин"
    }
}
