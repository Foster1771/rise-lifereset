import Foundation

/// Пол пользователя.
enum Gender: String, Codable, CaseIterable, Identifiable {
    case male
    case female
    case other
    case preferNotToSay

    var id: String { rawValue }

    var title: String {
        switch self {
        case .male: return "Мужской"
        case .female: return "Женский"
        case .other: return "Другой"
        case .preferNotToSay: return "Предпочитаю не отвечать"
        }
    }
}

/// «Как бы ты описал свою жизнь сейчас?» — 5 настроений.
enum LifeMood: String, Codable, CaseIterable, Identifiable {
    case chaotic
    case tired
    case calm
    case ambitious
    case reset

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chaotic: return "Хаос"
        case .tired: return "Усталость"
        case .calm: return "Спокойствие"
        case .ambitious: return "Амбиции"
        case .reset: return "Хочу начать заново"
        }
    }

    var subtitle: String {
        switch self {
        case .chaotic: return "Дни сливаются, всё происходит хаотично"
        case .tired: return "Энергии мало, режим размытый"
        case .calm: return "Спокойно, но хочется большего"
        case .ambitious: return "Хочу чёткий план и результат"
        case .reset: return "Пора всё перестроить с нуля"
        }
    }
}

/// Главная мотивация — 5 вариантов.
enum Motivation: String, Codable, CaseIterable, Identifiable {
    case energy
    case health
    case career
    case money
    case selfRespect

    var id: String { rawValue }

    var title: String {
        switch self {
        case .energy: return "Энергия и продуктивность"
        case .health: return "Здоровье и тело"
        case .career: return "Карьера и дело"
        case .money: return "Деньги и финансы"
        case .selfRespect: return "Уважение к себе"
        }
    }
}

/// Выбор персонажа: 2 готовых + свой.
enum Character: String, Codable, CaseIterable, Identifiable {
    case warrior
    case scholar
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .warrior: return "Воин"
        case .scholar: return "Исследователь"
        case .custom: return "Свой персонаж"
        }
    }

    var subtitle: String {
        switch self {
        case .warrior: return "Дисциплина, выносливость, режим"
        case .scholar: return "Учёба, фокус, постоянство"
        case .custom: return "Собственный образ и название"
        }
    }
}

/// «Когда ты последний раз чувствовал себя главным героем?» — по времени.
enum HeroMoment: String, Codable, CaseIterable, Identifiable {
    case today
    case week
    case month
    case halfYear
    case never

    var id: String { rawValue }

    var title: String {
        switch self {
        case .today: return "Сегодня"
        case .week: return "На этой неделе"
        case .month: return "В прошлом месяце"
        case .halfYear: return "Полгода назад"
        case .never: return "Никогда"
        }
    }
}

/// «Что тебя двигает каждый день?» — 5 вариантов.
enum DailyDriver: String, Codable, CaseIterable, Identifiable {
    case family
    case growth
    case freedom
    case recognition
    case comfort

    var id: String { rawValue }

    var title: String {
        switch self {
        case .family: return "Семья и близкие"
        case .growth: return "Рост и развитие"
        case .freedom: return "Свобода и независимость"
        case .recognition: return "Признание и результат"
        case .comfort: return "Комфорт и спокойствие"
        }
    }
}

/// Вредные привычки — мультивыбор.
enum BadHabit: String, Codable, CaseIterable, Identifiable {
    case alcohol
    case smoking
    case series
    case gaming
    case socialMedia
    case sweets
    case nightOwls

    var id: String { rawValue }

    var title: String {
        switch self {
        case .alcohol: return "Алкоголь"
        case .smoking: return "Курение"
        case .series: return "Сериалы"
        case .gaming: return "Игры"
        case .socialMedia: return "Соцсети"
        case .sweets: return "Сладкое"
        case .nightOwls: return "Поздние ночи"
        }
    }
}

/// Конечная цель — 6 вариантов.
enum LifeGoal: String, Codable, CaseIterable, Identifiable {
    case money
    case health
    case relations
    case career
    case freedom
    case selfDevelopment

    var id: String { rawValue }

    var title: String {
        switch self {
        case .money: return "Деньги"
        case .health: return "Здоровье"
        case .relations: return "Отношения"
        case .career: return "Карьера"
        case .freedom: return "Свобода"
        case .selfDevelopment: return "Саморазвитие"
        }
    }
}

/// Профиль пользователя — заполняется в онбординге.
struct UserProfile: Codable, Equatable, Sendable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case gender
        case age
        case mood
        case motivation
        case character
        case customCharacterName
        case heroMoment
        case dailyDriver
        case badHabits
        case lifeGoal
        case distractionHoursPerWeek
        case hourlyRate
        case startDate
        case hardMode
        case streakGoalDays
        case intensity
        case heightCm
        case weightKg
        case doesSports
        case cardioType
        case limitsScreenTime
        case strongStudyDiscipline
        case onboardingCompleted
        case birthYear
        case activityLevel
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        gender = try container.decodeIfPresent(Gender.self, forKey: .gender) ?? .preferNotToSay
        age = try container.decodeIfPresent(Int.self, forKey: .age) ?? 30
        mood = try container.decodeIfPresent(LifeMood.self, forKey: .mood) ?? .reset
        motivation = try container.decodeIfPresent(Motivation.self, forKey: .motivation) ?? .selfRespect
        character = try container.decodeIfPresent(Character.self, forKey: .character) ?? .warrior
        customCharacterName = try container.decodeIfPresent(String.self, forKey: .customCharacterName) ?? ""
        heroMoment = try container.decodeIfPresent(HeroMoment.self, forKey: .heroMoment) ?? .month
        dailyDriver = try container.decodeIfPresent(DailyDriver.self, forKey: .dailyDriver) ?? .growth
        badHabits = try container.decodeIfPresent([BadHabit].self, forKey: .badHabits) ?? []
        lifeGoal = try container.decodeIfPresent(LifeGoal.self, forKey: .lifeGoal) ?? .selfDevelopment
        distractionHoursPerWeek = try container.decodeIfPresent(Double.self, forKey: .distractionHoursPerWeek) ?? 10
        hourlyRate = try container.decodeIfPresent(Double.self, forKey: .hourlyRate) ?? 500
        startDate = try container.decodeIfPresent(Date.self, forKey: .startDate)
        hardMode = try container.decodeIfPresent(Bool.self, forKey: .hardMode) ?? false
        streakGoalDays = try container.decodeIfPresent(Int.self, forKey: .streakGoalDays) ?? 66
        intensity = try container.decodeIfPresent(Intensity.self, forKey: .intensity) ?? .medium
        heightCm = try container.decodeIfPresent(Double.self, forKey: .heightCm) ?? 175
        weightKg = try container.decodeIfPresent(Double.self, forKey: .weightKg) ?? 70
        doesSports = try container.decodeIfPresent(Bool.self, forKey: .doesSports) ?? false
        cardioType = try container.decodeIfPresent(String.self, forKey: .cardioType) ?? ""
        limitsScreenTime = try container.decodeIfPresent(Bool.self, forKey: .limitsScreenTime) ?? false
        strongStudyDiscipline = try container.decodeIfPresent(Bool.self, forKey: .strongStudyDiscipline) ?? false
        onboardingCompleted = try container.decodeIfPresent(Bool.self, forKey: .onboardingCompleted) ?? false
        birthYear = try container.decodeIfPresent(Int.self, forKey: .birthYear)
        activityLevel = try container.decodeIfPresent(Int.self, forKey: .activityLevel) ?? 3
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        name: String = "",
        gender: Gender = .preferNotToSay,
        age: Int = 30,
        mood: LifeMood = .reset,
        motivation: Motivation = .selfRespect,
        character: Character = .warrior,
        customCharacterName: String = "",
        heroMoment: HeroMoment = .month,
        dailyDriver: DailyDriver = .growth,
        badHabits: [BadHabit] = [],
        lifeGoal: LifeGoal = .selfDevelopment,
        distractionHoursPerWeek: Double = 10,
        hourlyRate: Double = 500,
        startDate: Date? = nil,
        hardMode: Bool = false,
        streakGoalDays: Int = 66,
        intensity: Intensity = .medium,
        heightCm: Double = 175,
        weightKg: Double = 70,
        doesSports: Bool = false,
        cardioType: String = "",
        limitsScreenTime: Bool = false,
        strongStudyDiscipline: Bool = false,
        onboardingCompleted: Bool = false,
        birthYear: Int? = nil,
        activityLevel: Int = 3
    ) {
        self.id = id
        self.name = name
        self.gender = gender
        self.age = age
        self.mood = mood
        self.motivation = motivation
        self.character = character
        self.customCharacterName = customCharacterName
        self.heroMoment = heroMoment
        self.dailyDriver = dailyDriver
        self.badHabits = badHabits
        self.lifeGoal = lifeGoal
        self.distractionHoursPerWeek = distractionHoursPerWeek
        self.hourlyRate = hourlyRate
        self.startDate = startDate
        self.hardMode = hardMode
        self.streakGoalDays = streakGoalDays
        self.intensity = intensity
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.doesSports = doesSports
        self.cardioType = cardioType
        self.limitsScreenTime = limitsScreenTime
        self.strongStudyDiscipline = strongStudyDiscipline
        self.onboardingCompleted = onboardingCompleted
        self.birthYear = birthYear
        self.activityLevel = activityLevel
    }

    var id: UUID = UUID()
    var name: String = ""
    var gender: Gender = .preferNotToSay
    var age: Int = 30
    var mood: LifeMood = .reset
    var motivation: Motivation = .selfRespect
    var character: Character = .warrior
    var customCharacterName: String = ""
    var heroMoment: HeroMoment = .month
    var dailyDriver: DailyDriver = .growth
    var badHabits: [BadHabit] = []
    var lifeGoal: LifeGoal = .selfDevelopment
    var distractionHoursPerWeek: Double = 10
    var hourlyRate: Double = 500
    var startDate: Date? = nil
    var hardMode: Bool = false
    var streakGoalDays: Int = 66
    var intensity: Intensity = .medium
    var heightCm: Double = 175
    var weightKg: Double = 70
    var doesSports: Bool = false
    var cardioType: String = ""
    var limitsScreenTime: Bool = false
    var strongStudyDiscipline: Bool = false
    var onboardingCompleted: Bool = false

    // MARK: - Данные о здоровье

    /// Год рождения (для расчёта возраста и калорий), nil — если не задан.
    var birthYear: Int? = nil
    /// Уровень активности 1…5 (коэффициент TDEE).
    var activityLevel: Int = 3


    /// Устойчивое к старым сохранениям декодирование:
    /// отсутствующие поля берутся из значений по умолчанию.


    /// Возраст с учётом года рождения (если он задан).
    var computedAge: Int {
        guard let birthYear else { return age }
        let current = Calendar.current.component(.year, from: Date())
        return max(14, current - birthYear)
    }

    /// Потенциальная экономия времени в месяц (₽), если убрать отвлечения.
    var potentialMonthlySavings: Double {
        distractionHoursPerWeek * 4.33 * hourlyRate
    }

    /// Потенциальная экономия времени в часах за 66 дней программы.
    var savedHoursOverProgram: Double {
        distractionHoursPerWeek * (66.0 / 7.0)
    }

    /// Отображаемое имя персонажа.
    var characterTitle: String {
        character == .custom ? (customCharacterName.isEmpty ? "Свой персонаж" : customCharacterName) : character.title
    }
}
