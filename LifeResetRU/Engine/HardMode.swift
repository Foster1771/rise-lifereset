import Foundation

/// Логика жёсткого режима: пропуск любого дня возвращает на День 1.
/// bestStreak при этом сохраняется.
enum HardMode {

    /// Нужно ли сбрасывать программу из-за пропущенного дня.
    static func shouldReset(missedDay: Int, hardModeEnabled: Bool) -> Bool {
        hardModeEnabled && missedDay > 0
    }

    /// Сброс прогресса программы: XP, уровень и ранг сбрасываются,
    /// лучшая серия и накопленные атрибуты сохраняются.
    static func resetProgram(_ state: GameState) -> GameState {
        var result = state
        result.xp = 0
        result.level = 1
        result.rankName = LevelSystem.rankName(forLevel: 1)
        result.streak = 0
        result.currentDay = 1
        result.completedDays = []
        result.missedDays = []
        result.awardedWeeks = []
        result.programCompleted = false
        // Лучшая серия и атрибуты сохраняются:
        //   result.bestStreak и result.attributes — без изменений.
        return result
    }

    /// Штрафные формулировки для экрана жёсткого режима.
    static let rules: [String] = [
        "Пропущенный день обнуляет прогресс программы — возвращаешься на День 1.",
        "Серия начинается заново, но лучшая серия остаётся в профиле навсегда.",
        "Очки опыта и уровень сбрасываются, атрибуты и дневник сохраняются.",
        "Отключить жёсткий режим можно в любой момент в настройках."
    ]

    /// Подсказка о целевой серии.
    static func streakGoalText(days: Int) -> String {
        switch days {
        case 7: return "7 дней — неделя без единого пропуска."
        case 21: return "21 день — три недели подряд, формируется устойчивый ритм."
        case 30: return "30 дней — месяц без пропусков, привычка начинает закрепляться."
        case 66: return "66 дней — полная программа, новая личность."
        default: return "Цель: \(days) дней подряд."
        }
    }
}
