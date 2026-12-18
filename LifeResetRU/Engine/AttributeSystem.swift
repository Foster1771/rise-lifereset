import Foundation

/// Сопоставление категорий привычек и атрибутов персонажа.
enum AttributeSystem {

    /// К какому атрибуту растёт привычка.
    /// Сон развивает «восстановление», расход калорий — «дисциплину» (см. README).
    static func attribute(for category: HabitCategory) -> AttributeKind {
        switch category {
        case .sleep: return .recovery
        case .water: return .discipline
        case .sport: return .strength
        case .nutrition: return .confidence
        case .study: return .wisdom
        case .screenTime: return .focus
        case .meditation: return .focus
        case .finance: return .wisdom
        case .social: return .confidence
        case .other: return .discipline
        }
    }

    /// Сколько очков атрибута даёт выполнение.
    static func gain(for category: HabitCategory, intensity: Intensity) -> Int {
        let base = 2
        let multiplier: Double
        switch intensity {
        case .easy: multiplier = 0.8
        case .medium: multiplier = 1.0
        case .hard: multiplier = 1.4
        }
        return max(1, Int((Double(base) * multiplier).rounded()))
    }

    /// Прибавка к атрибутам с ограничением 0…100.
    static func apply(gain: Int, to attributes: GameAttributes, kind: AttributeKind) -> GameAttributes {
        var result = attributes
        switch kind {
        case .wisdom: result.wisdom = min(100, max(0, result.wisdom + gain))
        case .confidence: result.confidence = min(100, max(0, result.confidence + gain))
        case .strength: result.strength = min(100, max(0, result.strength + gain))
        case .discipline: result.discipline = min(100, max(0, result.discipline + gain))
        case .focus: result.focus = min(100, max(0, result.focus + gain))
        case .recovery: result.recovery = min(100, max(0, result.recovery + gain))
        }
        return result
    }
}

/// Пять атрибутов.
enum AttributeKind: String, CaseIterable, Identifiable {
    case wisdom
    case confidence
    case strength
    case discipline
    case focus
    case recovery

    var id: String { rawValue }

    var title: String {
        switch self {
        case .wisdom: return "Мудрость"
        case .confidence: return "Уверенность"
        case .strength: return "Сила"
        case .discipline: return "Дисциплина"
        case .focus: return "Фокус"
        case .recovery: return "Восстановление"
        }
    }

    /// Значение атрибута в GameAttributes.
    func value(in attributes: GameAttributes) -> Int {
        switch self {
        case .wisdom: return attributes.wisdom
        case .confidence: return attributes.confidence
        case .strength: return attributes.strength
        case .discipline: return attributes.discipline
        case .focus: return attributes.focus
        case .recovery: return attributes.recovery
        }
    }
}
