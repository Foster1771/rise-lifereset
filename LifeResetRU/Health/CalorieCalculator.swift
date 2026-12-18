import Foundation

/// Чистый расчёт калорий: BMR по Миффлину — Сан Жеору и TDEE.
/// Не зависит от UI и от HealthKit, покрывается юнит-тестами.
enum CalorieCalculator {

    /// Коэффициенты активности 1…5.
    static let activityMultipliers: [Double] = [1.2, 1.375, 1.55, 1.725, 1.9]

    /// Названия уровней активности.
    static let activityTitles: [String] = [
        "Минимальная (сидячий образ жизни)",
        "Низкая (1–2 тренировки в неделю)",
        "Средняя (3–4 тренировки в неделю)",
        "Высокая (5–6 тренировок в неделю)",
        "Очень высокая (7+ тренировок в неделю)"
    ]

    /// Базовый метаболизм (Миффлин — Сан Жеор), ккал в день.
    static func bmr(weightKg: Double, heightCm: Double, age: Int, gender: Gender) -> Double {
        let safeAge = Double(max(14, age))
        let base = 10 * weightKg + 6.25 * heightCm - 5 * safeAge
        switch gender {
        case .male: return base + 5
        case .female: return base - 161
        case .other, .preferNotToSay: return base - 78
        }
    }

    /// Коэффициент активности по уровню 1…5.
    static func activityMultiplier(level: Int) -> Double {
        let index = min(activityMultipliers.count - 1, max(0, level - 1))
        return activityMultipliers[index]
    }

    /// Расход без учёта тренировок (TDEE), ккал в день.
    static func tdee(weightKg: Double, heightCm: Double, age: Int, gender: Gender, activityLevel: Int) -> Double {
        let base = bmr(weightKg: weightKg, heightCm: heightCm, age: age, gender: gender)
        return base * activityMultiplier(level: activityLevel)
    }

    /// Итоговый расход: TDEE + активные калории от движения.
    static func totalBurn(tdee: Double, activeEnergy: Double) -> Double {
        max(0, tdee + activeEnergy)
    }

    /// Обратный расчёт активных калорий, если HealthKit их не дал.
    static func activeEnergyFromTotal(total: Double, tdee: Double) -> Double {
        max(0, total - tdee)
    }

    /// Сколько ещё нужно сжечь до цели.
    static func remaining(goal: Int, burned: Double) -> Int {
        max(0, goal - Int(burned.rounded()))
    }

    /// Калории, которые можно съесть, остаток от расхода.
    static func remainingIntake(goal: Int, burned: Double) -> Int {
        max(0, goal - Int(burned.rounded()))
    }
}
