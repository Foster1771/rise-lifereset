import Foundation

/// Стадия сна.
enum SleepStage: String, Codable, CaseIterable, Hashable, Identifiable, Sendable {
    case awake
    case rem
    case core
    case deep

    var id: String { rawValue }

    var title: String {
        switch self {
        case .awake: return "Бодрствование"
        case .rem: return "REM"
        case .core: return "Основной сон"
        case .deep: return "Глубокий сон"
        }
    }

    var icon: String {
        switch self {
        case .awake: return "sun.max.fill"
        case .rem: return "brain.head.profile"
        case .core: return "moon.fill"
        case .deep: return "moon.stars.fill"
        }
    }
}

/// Источник данных о сне.
enum SleepSource: String, Codable, CaseIterable, Hashable, Identifiable {
    case healthKit
    case alarmy
    case manual

    var id: String { rawValue }

    var title: String {
        switch self {
        case .healthKit: return "Здоровье"
        case .alarmy: return "Alarmy"
        case .manual: return "Вручную"
        }
    }

    var icon: String {
        switch self {
        case .healthKit: return "heart.text.square.fill"
        case .alarmy: return "alarm.fill"
        case .manual: return "pencil"
        }
    }
}

/// Отрезок сна из HealthKit.
struct SleepStageSample: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case stage
        case start
        case end
        case source
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        stage = try container.decodeIfPresent(SleepStage.self, forKey: .stage) ?? .core
        start = try container.decodeIfPresent(Date.self, forKey: .start) ?? Date()
        end = try container.decodeIfPresent(Date.self, forKey: .end) ?? Date()
        source = try container.decodeIfPresent(String.self, forKey: .source) ?? ""
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        stage: SleepStage = .core,
        start: Date = Date(),
        end: Date = Date(),
        source: String = ""
    ) {
        self.id = id
        self.stage = stage
        self.start = start
        self.end = end
        self.source = source
    }

    var id: UUID = UUID()
    var stage: SleepStage = .core
    var start: Date = Date()
    var end: Date = Date()
    var source: String = ""

    /// Длительность отрезка в минутах.
    var minutes: Double {
        max(0, end.timeIntervalSince(start) / 60)
    }
}

/// Дневной снимок показателей здоровья.
struct HealthMetrics: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case date
        case steps
        case activeEnergyBurned
        case restingEnergyBurned
        case sleepHours
        case sleepStages
        case sleepSource
        case bmr
        case tdee
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        steps = try container.decodeIfPresent(Int.self, forKey: .steps) ?? 0
        activeEnergyBurned = try container.decodeIfPresent(Double.self, forKey: .activeEnergyBurned) ?? 0
        restingEnergyBurned = try container.decodeIfPresent(Double.self, forKey: .restingEnergyBurned) ?? 0
        sleepHours = try container.decodeIfPresent(Double.self, forKey: .sleepHours) ?? 0
        sleepStages = try container.decodeIfPresent([SleepStage: Double].self, forKey: .sleepStages) ?? [:]
        sleepSource = try container.decodeIfPresent(SleepSource.self, forKey: .sleepSource) ?? .manual
        bmr = try container.decodeIfPresent(Double.self, forKey: .bmr) ?? 0
        tdee = try container.decodeIfPresent(Double.self, forKey: .tdee) ?? 0
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        steps: Int = 0,
        activeEnergyBurned: Double = 0,
        restingEnergyBurned: Double = 0,
        sleepHours: Double = 0,
        sleepStages: [SleepStage: Double] = [:],
        sleepSource: SleepSource = .manual,
        bmr: Double = 0,
        tdee: Double = 0
    ) {
        self.id = id
        self.date = date
        self.steps = steps
        self.activeEnergyBurned = activeEnergyBurned
        self.restingEnergyBurned = restingEnergyBurned
        self.sleepHours = sleepHours
        self.sleepStages = sleepStages
        self.sleepSource = sleepSource
        self.bmr = bmr
        self.tdee = tdee
    }

    var id: UUID = UUID()
    /// Начало дня (00:00 локального времени).
    var date: Date = Date()
    var steps: Int = 0
    /// Активные ккал (сожжённые движением).
    var activeEnergyBurned: Double = 0
    /// Базовый расход (отдых).
    var restingEnergyBurned: Double = 0
    /// Общая длительность сна в часах.
    var sleepHours: Double = 0
    /// Длительности стадий сна в минутах.
    var sleepStages: [SleepStage: Double] = [:]
    var sleepSource: SleepSource = .manual
    /// Базовый метаболизм (Миффлин — Сан Жеор).
    var bmr: Double = 0
    /// Расход с учётом активности (TDEE).
    var tdee: Double = 0

    /// Суммарное время в постели (включая бодрствование), минуты.
    var timeInBedMinutes: Double {
        sleepStages.values.reduce(0, +)
    }

    /// Суммарное время сна (REM + основной + глубокий), минуты.
    var asleepMinutes: Double {
        (sleepStages[.rem] ?? 0) + (sleepStages[.core] ?? 0) + (sleepStages[.deep] ?? 0)
    }
}

/// Настройки раздела «Здоровье».
struct HealthSettings: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case useHealthKit
        case stepGoal
        case sleepGoalHours
        case calorieGoal
        case alarmyImportEnabled
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        useHealthKit = try container.decodeIfPresent(Bool.self, forKey: .useHealthKit) ?? false
        stepGoal = try container.decodeIfPresent(Int.self, forKey: .stepGoal) ?? 10000
        sleepGoalHours = try container.decodeIfPresent(Double.self, forKey: .sleepGoalHours) ?? 7.5
        calorieGoal = try container.decodeIfPresent(Int.self, forKey: .calorieGoal) ?? 2500
        alarmyImportEnabled = try container.decodeIfPresent(Bool.self, forKey: .alarmyImportEnabled) ?? true
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        useHealthKit: Bool = false,
        stepGoal: Int = 10000,
        sleepGoalHours: Double = 7.5,
        calorieGoal: Int = 2500,
        alarmyImportEnabled: Bool = true
    ) {
        self.useHealthKit = useHealthKit
        self.stepGoal = stepGoal
        self.sleepGoalHours = sleepGoalHours
        self.calorieGoal = calorieGoal
        self.alarmyImportEnabled = alarmyImportEnabled
    }

    /// Использовать автозагрузку из «Здоровья» (требует entitlement).
    var useHealthKit: Bool = false
    /// Дневная цель по шагам.
    var stepGoal: Int = 10000
    /// Цель по сну, часов.
    var sleepGoalHours: Double = 7.5
    /// Цель по расходу калорий.
    var calorieGoal: Int = 2500
    /// Разрешён ли автоимпорт отчёта Alarmy.
    var alarmyImportEnabled: Bool = true
}

/// Статус доступа к данным Здоровья.
enum HealthAuthStatus: String, Codable, Hashable {
    case notDetermined
    case authorized
    case partiallyAuthorized
    case denied
    case unavailable

    var title: String {
        switch self {
        case .notDetermined: return "Доступ не запрашивался"
        case .authorized: return "Доступ получен"
        case .partiallyAuthorized: return "Доступ частичный"
        case .denied: return "Доступ запрещён"
        case .unavailable: return "Здоровье недоступно"
        }
    }
}

/// Ошибки слоя здоровья.
enum HealthError: Error, Equatable {
    /// Функция недоступна: нет entitlement, нет устройства или нет данных.
    case unavailable(reason: String)
    /// Доступ запрещён пользователем.
    case authorizationDenied
    /// Прочие ошибки чтения.
    case readingFailed(reason: String)

    var message: String {
        switch self {
        case .unavailable(let reason): return reason
        case .authorizationDenied: return "Доступ к данным Здоровья запрещён."
        case .readingFailed(let reason): return reason
        }
    }
}
