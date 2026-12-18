import Foundation

/// Чистый расчёт качества сна. Не зависит от UI и источника данных.
enum SleepQualityScorer {

    /// Идеальные доли стадий внутри сна.
    static let idealDeepShare = 0.20
    static let idealRemShare = 0.25
    static let idealTotalHours = 8.0

    /// Доля фактического сна во времени в постели, 0…1.
    static func efficiency(stages: [SleepStage: Double]) -> Double {
        let total = stages.values.reduce(0, +)
        guard total > 0 else { return 0 }
        let asleep = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
        return min(1, max(0, asleep / total))
    }

    /// Доля глубокого сна внутри сна, 0…1.
    static func deepShare(stages: [SleepStage: Double]) -> Double {
        let asleep = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
        guard asleep > 0 else { return 0 }
        return min(1, max(0, (stages[.deep] ?? 0) / asleep))
    }

    /// Доля REM внутри сна, 0…1.
    static func remShare(stages: [SleepStage: Double]) -> Double {
        let asleep = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
        guard asleep > 0 else { return 0 }
        return min(1, max(0, (stages[.rem] ?? 0) / asleep))
    }

    /// Итоговая оценка качества сна, 0…100.
    /// Взвешенная формула: эффективность 40%, глубокий сон 25%, REM 20%, длительность 15%.
    static func score(stages: [SleepStage: Double], latencyMinutes: Double = 0) -> Double {
        let total = stages.values.reduce(0, +)
        guard total > 0 else { return 0 }

        let efficiencyScore = efficiency(stages: stages)
        let deepScore = min(1, deepShare(stages: stages) / idealDeepShare)
        let remScore = min(1, remShare(stages: stages) / idealRemShare)
        let asleepMinutes = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
        let durationScore = min(1, (asleepMinutes / 60) / idealTotalHours)
        // Задержка засыпания: до 20 минут — без штрафа, дальше — плавно.
        let latencyPenalty = latencyMinutes > 20 ? min(0.1, (latencyMinutes - 20) / 600) : 0

        let raw = efficiencyScore * 0.40 + deepScore * 0.25 + remScore * 0.20 + durationScore * 0.15
        let result = max(0, min(1, raw - latencyPenalty))
        return (result * 100).rounded()
    }

    /// Текстовая оценка.
    static func comment(for score: Double) -> String {
        switch score {
        case 85...: return "Отличный сон"
        case 70..<85: return "Хороший сон"
        case 55..<70: return "Средний сон"
        case 35..<55: return "Сон так себе"
        default: return "Сон нужно чинить"
        }
    }
}
