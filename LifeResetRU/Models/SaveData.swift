import Foundation

/// Конверт сохранения: версия схемы + все данные приложения.
struct SaveData: Codable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case schemaVersion
        case profile
        case gameState
        case program
        case habits
        case quests
        case toolState
        case settings
        case shownCardIds
        case lastEvaluatedDay
        case healthMetrics
        case healthSettings
        case exerciseSessions
        case calorieCache
        case aiSettings
        case bookInsightCache
        case dailyQuote
        case savedAt
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        schemaVersion = try container.decodeIfPresent(Int.self, forKey: .schemaVersion) ?? SaveData.currentSchemaVersion
        profile = try container.decodeIfPresent(UserProfile.self, forKey: .profile) ?? UserProfile()
        gameState = try container.decodeIfPresent(GameState.self, forKey: .gameState) ?? GameState()
        program = try container.decodeIfPresent(Program.self, forKey: .program) ?? Program()
        habits = try container.decodeIfPresent([Habit].self, forKey: .habits) ?? []
        quests = try container.decodeIfPresent([Quest].self, forKey: .quests) ?? []
        toolState = try container.decodeIfPresent(ToolState.self, forKey: .toolState) ?? ToolState()
        settings = try container.decodeIfPresent(AppSettings.self, forKey: .settings) ?? AppSettings()
        shownCardIds = try container.decodeIfPresent([UUID].self, forKey: .shownCardIds) ?? []
        lastEvaluatedDay = try container.decodeIfPresent(Int.self, forKey: .lastEvaluatedDay) ?? 0
        healthMetrics = try container.decodeIfPresent([String: HealthMetrics].self, forKey: .healthMetrics) ?? [:]
        healthSettings = try container.decodeIfPresent(HealthSettings.self, forKey: .healthSettings) ?? HealthSettings()
        exerciseSessions = try container.decodeIfPresent([ExerciseSession].self, forKey: .exerciseSessions) ?? []
        calorieCache = try container.decodeIfPresent([CalorieCacheEntry].self, forKey: .calorieCache) ?? []
        aiSettings = try container.decodeIfPresent(AISettings.self, forKey: .aiSettings) ?? AISettings()
        bookInsightCache = try container.decodeIfPresent([BookInsight].self, forKey: .bookInsightCache)
        dailyQuote = try container.decodeIfPresent(DailyQuote.self, forKey: .dailyQuote)
        savedAt = try container.decodeIfPresent(Date.self, forKey: .savedAt) ?? Date()
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        schemaVersion: Int = SaveData.currentSchemaVersion,
        profile: UserProfile = UserProfile(),
        gameState: GameState = GameState(),
        program: Program = Program(),
        habits: [Habit] = [],
        quests: [Quest] = [],
        toolState: ToolState = ToolState(),
        settings: AppSettings = AppSettings(),
        shownCardIds: [UUID] = [],
        lastEvaluatedDay: Int = 0,
        healthMetrics: [String: HealthMetrics] = [:],
        healthSettings: HealthSettings = HealthSettings(),
        exerciseSessions: [ExerciseSession] = [],
        calorieCache: [CalorieCacheEntry] = [],
        aiSettings: AISettings = AISettings(),
        bookInsightCache: [BookInsight]? = nil,
        dailyQuote: DailyQuote? = nil,
        savedAt: Date = Date()
    ) {
        self.schemaVersion = schemaVersion
        self.profile = profile
        self.gameState = gameState
        self.program = program
        self.habits = habits
        self.quests = quests
        self.toolState = toolState
        self.settings = settings
        self.shownCardIds = shownCardIds
        self.lastEvaluatedDay = lastEvaluatedDay
        self.healthMetrics = healthMetrics
        self.healthSettings = healthSettings
        self.exerciseSessions = exerciseSessions
        self.calorieCache = calorieCache
        self.aiSettings = aiSettings
        self.bookInsightCache = bookInsightCache
        self.dailyQuote = dailyQuote
        self.savedAt = savedAt
    }

    var schemaVersion: Int = SaveData.currentSchemaVersion
    var profile: UserProfile = UserProfile()
    var gameState: GameState = GameState()
    var program: Program = Program()
    var habits: [Habit] = []
    var quests: [Quest] = []
    var toolState: ToolState = ToolState()
    var settings: AppSettings = AppSettings()
    var shownCardIds: [UUID] = []
    /// Последний день программы, который был проверен на пропуск.
    var lastEvaluatedDay: Int = 0
    /// Показатели здоровья по дням (ключ — дата в формате yyyy-MM-dd).
    var healthMetrics: [String: HealthMetrics] = [:]
    /// Настройки раздела «Здоровье».
    var healthSettings: HealthSettings = HealthSettings()
    /// История тренировок.
    var exerciseSessions: [ExerciseSession] = []
    /// Кэш ответов внешних провайдеров по калориям.
    var calorieCache: [CalorieCacheEntry] = []
    /// Настройки сети и внешних провайдеров.
    var aiSettings: AISettings = AISettings()
    /// Кэш разборов книг, полученных от DeepSeek.
    var bookInsightCache: [BookInsight]? = nil
    /// Цитата дня, сгенерированная провайдером (nil — берётся встроенный набор).
    var dailyQuote: DailyQuote? = nil
    var savedAt: Date = Date()

    static let currentSchemaVersion = 6

    /// Декодирование устойчиво к старым сохранениям.
    ///

    /// Миграция данных с предыдущих версий схемы.
    mutating func migrate() {
        guard schemaVersion < SaveData.currentSchemaVersion else { return }
        // v1 → v2: добавлены настройки уведомлений.
        if schemaVersion < 2 {
            settings = AppSettings()
        }
        // v2 → v3: добавлены параметры калорий и блокировщика экрана.
        if schemaVersion < 3 {
            toolState.dailyCalorieBudget = ToolState.recommendedBudget(
                weightKg: profile.weightKg,
                heightCm: profile.heightCm,
                age: profile.age,
                gender: profile.gender
            )
        }
        // v3 → v4: добавлены здоровье, тренировки и настройки провайдеров.
        if schemaVersion < 4 {
            healthMetrics = [:]
            healthSettings = HealthSettings()
            exerciseSessions = []
            calorieCache = []
            aiSettings = AISettings()
        }
        // v4 → v5: добавлены библиотека книг, кэш разборов и цитата дня.
        if schemaVersion < 5 {
            bookInsightCache = nil
            dailyQuote = nil
        }
        // v5 → v6: добавлен экономичный режим оформления.
        if schemaVersion < 6 {
            settings.economyMode = false
        }
        schemaVersion = SaveData.currentSchemaVersion
    }
}

/// Пользовательские настройки.
struct AppSettings: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case notificationsEnabled
        case reminderHour
        case reminderMinute
        case themeMode
        case defaultIntensity
        case hardMode
        case hapticsEnabled
        case onboardingCompleted
        case economyMode
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        notificationsEnabled = try container.decodeIfPresent(Bool.self, forKey: .notificationsEnabled) ?? false
        reminderHour = try container.decodeIfPresent(Int.self, forKey: .reminderHour) ?? 9
        reminderMinute = try container.decodeIfPresent(Int.self, forKey: .reminderMinute) ?? 0
        themeMode = try container.decodeIfPresent(ThemeMode.self, forKey: .themeMode) ?? .dark
        defaultIntensity = try container.decodeIfPresent(Intensity.self, forKey: .defaultIntensity) ?? .medium
        hardMode = try container.decodeIfPresent(Bool.self, forKey: .hardMode) ?? false
        hapticsEnabled = try container.decodeIfPresent(Bool.self, forKey: .hapticsEnabled) ?? true
        onboardingCompleted = try container.decodeIfPresent(Bool.self, forKey: .onboardingCompleted) ?? false
        economyMode = try container.decodeIfPresent(Bool.self, forKey: .economyMode) ?? false
    }

    var notificationsEnabled: Bool = false
    var reminderHour: Int = 9
    var reminderMinute: Int = 0
    var themeMode: ThemeMode = .dark
    var defaultIntensity: Intensity = .medium
    var hardMode: Bool = false
    var hapticsEnabled: Bool = true
    var onboardingCompleted: Bool = false
    /// Экономичный режим: меньше анимаций, тени и градиентов,
    /// реже обновляется виджет, реже срабатывают напоминания.
    var economyMode: Bool = false

    /// Прямая инициализация всеми полями.
    init(
        notificationsEnabled: Bool = false,
        reminderHour: Int = 9,
        reminderMinute: Int = 0,
        themeMode: ThemeMode = .dark,
        defaultIntensity: Intensity = .medium,
        hardMode: Bool = false,
        hapticsEnabled: Bool = true,
        onboardingCompleted: Bool = false,
        economyMode: Bool = false
    ) {
        self.notificationsEnabled = notificationsEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.themeMode = themeMode
        self.defaultIntensity = defaultIntensity
        self.hardMode = hardMode
        self.hapticsEnabled = hapticsEnabled
        self.onboardingCompleted = onboardingCompleted
        self.economyMode = economyMode
    }


    enum ThemeMode: String, Codable, CaseIterable, Identifiable {
        case dark
        case light
        case system

        var id: String { rawValue }

        var title: String {
            switch self {
            case .dark: return "Тёмная"
            case .light: return "Светла"
            case .system: return "Как в системе"
            }
        }
    }
}

/// Настройки сети и внешних провайдеров.
///
/// По умолчанию сеть выключена: запросы уходят только по явному действию.
struct AISettings: Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case networkEnabled
        case deepSeekEnabled
        case spruMode
        case ownBotEnabled
        case chatId
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        networkEnabled = try container.decodeIfPresent(Bool.self, forKey: .networkEnabled) ?? false
        deepSeekEnabled = try container.decodeIfPresent(Bool.self, forKey: .deepSeekEnabled) ?? false
        spruMode = try container.decodeIfPresent(SpruConsultMode.self, forKey: .spruMode) ?? .deepLink
        ownBotEnabled = try container.decodeIfPresent(Bool.self, forKey: .ownBotEnabled) ?? false
        chatId = try container.decodeIfPresent(String.self, forKey: .chatId) ?? ""
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        networkEnabled: Bool = false,
        deepSeekEnabled: Bool = false,
        spruMode: SpruConsultMode = .deepLink,
        ownBotEnabled: Bool = false,
        chatId: String = ""
    ) {
        self.networkEnabled = networkEnabled
        self.deepSeekEnabled = deepSeekEnabled
        self.spruMode = spruMode
        self.ownBotEnabled = ownBotEnabled
        self.chatId = chatId
    }

    /// Разрешены ли сетевые запросы вообще.
    var networkEnabled: Bool = false
    /// Использовать DeepSeek.
    var deepSeekEnabled: Bool = false
    /// Способ связи со Spru.
    var spruMode: SpruConsultMode = .deepLink
    /// Разрешён ли вариант B (свой бот Telegram).
    var ownBotEnabled: Bool = false
    /// chat_id для своего бота.
    var chatId: String = ""
}
