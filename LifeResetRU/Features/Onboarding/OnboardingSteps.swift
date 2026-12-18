import Foundation

/// Шаги онбординга.
enum OnboardingStep: Int, CaseIterable, Identifiable {
    case welcome
    case gender
    case mood
    case motivation
    case character
    case age
    case heroMoment
    case dailyDriver
    case badHabits
    case promise
    case goal
    case distractionHours
    case hourlyRate
    case habitTheory
    case sports
    case screenAndStudy
    case habitSelection
    case habitConfig
    case intensity
    case hardMode
    case commitment
    case final

    var id: Int { rawValue }

    var total: Int { OnboardingStep.allCases.count }

    /// Заголовок шага для прогресс-бара.
    var shortTitle: String {
        switch self {
        case .welcome: return "Имя"
        case .gender: return "Пол"
        case .mood: return "Настроение"
        case .motivation: return "Мотивация"
        case .character: return "Персонаж"
        case .age: return "Возраст"
        case .heroMoment: return "Герой"
        case .dailyDriver: return "Мотивация дня"
        case .badHabits: return "Привычки"
        case .promise: return "Обещание"
        case .goal: return "Цель"
        case .distractionHours: return "Отвлечения"
        case .hourlyRate: return "Ставка"
        case .habitTheory: return "66 дней"
        case .sports: return "Спорт"
        case .screenAndStudy: return "Экран и учёба"
        case .habitSelection: return "Привычки"
        case .habitConfig: return "Настройка"
        case .intensity: return "Интенсивность"
        case .hardMode: return "Жёсткий режим"
        case .commitment: return "Фиксация"
        case .final: return "Старт"
        }
    }

    /// Можно ли перейти к следующему шагу (проверка обязательных полей).
    func canContinue(profile: UserProfile, selectedHabitCount: Int) -> Bool {
        switch self {
        case .welcome:
            return !profile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        case .badHabits, .heroMoment, .dailyDriver, .mood, .motivation, .goal, .character, .gender:
            return true
        case .habitSelection:
            return selectedHabitCount > 0
        default:
            return true
        }
    }
}

/// Тексты «обещания» на экране трансформации.
enum OnboardingCopy {
    static let promiseTitle = "Что произойдёт за 66 дней"
    static let promisePoints: [(icon: String, title: String, text: String)] = [
        ("figure.run", "Тело", "Ты перестанешь бояться зеркала и почувствуешь, что тело подчиняется тебе."),
        ("brain.head.profile", "Голова", "Уйдёт расфокус: сначала появятся задачи, потом — порядок в голове."),
        ("chart.line.uptrend.xyaxis", "Деньги", "Освободившиеся часы превратятся в деньги по твоей же ставке."),
        ("figure.mind.and.body", "Характер", "Ты станешь тем человеком, которым хотел быть. И это доказуемо цифрами."),
        ("calendar.badge.clock", "Дисциплина", "66 дней подряд — это уже не мотивация, а характер.")
    ]

    static let theoryPoints: [String] = [
        "66 дней — это примерно 10 недель. Именно столько нужно, чтобы действие стало привычкой.",
        "Пропуск одного дня не стирает прогресс, но обнуляет серию.",
        "Серия растёт: каждый 7-й день подряд удваивает опыт за квесты.",
        "Чем длиннее серия, тем проще продолжать: тело начинает делать это само."
    ]

    static let finalText = "Программа собрана. День 1 начинается сегодня."
}
