import Foundation

/// Чистая система уровней, рангов и XP. Без UI-зависимостей.
enum LevelSystem {

    /// Сколько XP нужно для достижения уровня n.
    /// XP_для_уровня(n) = 50 + 25·(n−1) + 10·(n−1)²
    static func xpForLevel(_ level: Int) -> Int {
        guard level > 1 else { return 0 }
        let n = level - 1
        return 50 + 25 * n + 10 * n * n
    }

    /// Уровень для заданного количества XP.
    static func level(forXP xp: Int) -> Int {
        guard xp > 0 else { return 1 }
        var level = 1
        while level < 200, xp >= xpForLevel(level + 1) {
            level += 1
        }
        return level
    }

    /// Прогресс внутри текущего уровня: 0…1.
    static func levelProgress(xp: Int) -> Double {
        let level = level(forXP: xp)
        let floor = xpForLevel(level)
        let ceiling = xpForLevel(level + 1)
        guard ceiling > floor else { return 1 }
        return Double(xp - floor) / Double(ceiling - floor)
    }

    /// Сколько XP не хватает до следующего уровня.
    static func xpToNextLevel(xp: Int) -> Int {
        let level = level(forXP: xp)
        return max(0, xpForLevel(level + 1) - xp)
    }

    /// Ранг по уровню.
    static func rankName(forLevel level: Int) -> String {
        switch level {
        case ..<5: return "Новичок"
        case ..<10: return "Ученик"
        case ..<20: return "Боец"
        case ..<30: return "Мастер"
        case ..<40: return "Легенда"
        default: return "Титан"
        }
    }

    /// Список рангов с порогами — для профиля.
    static let ranks: [(title: String, minLevel: Int)] = [
        ("Новичок", 1),
        ("Ученик", 5),
        ("Боец", 10),
        ("Мастер", 20),
        ("Легенда", 30),
        ("Титан", 40)
    ]
}
