import Foundation

/// Категория мотивационной карточки — совпадает с атрибутами.
enum CardCategory: String, Codable, CaseIterable, Identifiable {
    case confidence
    case strength
    case discipline
    case wisdom
    case focus

    var id: String { rawValue }

    var title: String {
        switch self {
        case .confidence: return "Уверенность"
        case .strength: return "Сила"
        case .discipline: return "Дисциплина"
        case .wisdom: return "Мудрость"
        case .focus: return "Фокус"
        }
    }
}

/// Мотивационная карточка дня.
struct MotivationalCard: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var text: String = ""
    var category: CardCategory = .discipline
    var dateShown: Date? = nil
}
