import Foundation

/// Метрика здоровья, по которой автоматически засчитывается квест.
enum HealthMetric: String, Codable, CaseIterable, Identifiable, Hashable {
    case steps
    case sleepHours
    case activeCalories

    var id: String { rawValue }

    var title: String {
        switch self {
        case .steps: return "Шаги"
        case .sleepHours: return "Сон"
        case .activeCalories: return "Активные ккал"
        }
    }

    var unit: String {
        switch self {
        case .steps: return "шагов"
        case .sleepHours: return "часов"
        case .activeCalories: return "ккал"
        }
    }

    var icon: String {
        switch self {
        case .steps: return "figure.walk"
        case .sleepHours: return "moon.zzz.fill"
        case .activeCalories: return "flame.fill"
        }
    }

    /// Текущее значение метрики за день.
    func value(in metrics: HealthMetrics) -> Double {
        switch self {
        case .steps: return Double(metrics.steps)
        case .sleepHours: return metrics.sleepHours
        case .activeCalories: return metrics.activeEnergyBurned
        }
    }
}
