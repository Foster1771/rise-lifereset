import Foundation

/// Чистая игровая механика: XP, уровни, серии, пропуски. Без UI-зависимостей.
enum GameEngine {

    /// Базовый XP за выполнение квеста.
    static let baseXP = 10

    /// Бонус за неделю без пропусков.
    static let weekBonusXP = 20

    /// Бонус за завершение всей 66-дневной программы.
    static let programBonusXP = 100

    /// Длина программы в днях.
    static let programDays = 66

    /// Базовый XP с учётом интенсивности привычки (×1.5 за «сложный»).
    static func baseXP(for intensity: Intensity) -> Int {
        switch intensity {
        case .easy: return Int((Double(baseXP) * 0.8).rounded())
        case .medium: return baseXP
        case .hard: return Int((Double(baseXP) * 1.5).rounded())
        }
    }

    /// Множитель серии: ×2 на каждый 7-й день подряд.
    static func streakMultiplier(streak: Int) -> Double {
        if streak > 0, streak % 7 == 0 { return 2.0 }
        return 1.0
    }

    /// XP за конкретный квест.
    static func xpForQuest(habit: Habit, streak: Int) -> Int {
        let value = Double(baseXP(for: habit.intensity)) * streakMultiplier(streak: streak)
        return Int(value.rounded())
    }

    /// Серия дней с учётом текущего выполняемого дня.
    ///
    /// Множитель считается по серии *после* выполнения квеста: на 7-м
    /// подряд выполненном дне серия равна 7 и XP удваивается (×2).
    static func streakAfterCompletion(completedDays: [Int], day: Int) -> Int {
        var days = completedDays
        if !days.contains(day) {
            days.append(day)
            days.sort()
        }
        return computeStreak(completedDays: days, upTo: day)
    }

    /// Номер недели по номеру дня программы.
    static func week(forDay day: Int) -> Int {
        min(Program.weekCount, max(1, (day - 1) / Program.daysPerWeek + 1))
    }

    /// Текущая серия подряд идущих дней с выполненными квестами.
    static func computeStreak(completedDays: [Int], upTo day: Int) -> Int {
        let set = Set(completedDays)
        var streak = 0
        var cursor = day
        while cursor >= 1, set.contains(cursor) {
            streak += 1
            cursor -= 1
        }
        return streak
    }

    /// Выполнение квеста: начисляет XP, растят атрибуты, обновляет серию и уровень.
    /// Возвращает количество начисленного XP.
    @discardableResult
    static func completeQuest(habit: Habit, day: Int, state: inout GameState) -> Int {
        let multiplier = streakMultiplier(streak: streakAfterCompletion(completedDays: state.completedDays, day: day))
        var xp = Int((Double(baseXP(for: habit.intensity)) * multiplier).rounded())

        let kind = AttributeSystem.attribute(for: habit.category)
        let attributeGain = AttributeSystem.gain(for: habit.category, intensity: habit.intensity)
        state.attributes = AttributeSystem.apply(gain: attributeGain, to: state.attributes, kind: kind)

        state.xp += xp

        if !state.completedDays.contains(day) {
            state.completedDays.append(day)
            state.completedDays.sort()
            state.streak = computeStreak(completedDays: state.completedDays, upTo: day)
            state.bestStreak = max(state.bestStreak, state.streak)
        }

        // Бонус за завершённую неделю без пропусков.
        // Неделя засчитывается, только когда закрыты все её дни.
        let week = week(forDay: day)
        if !state.awardedWeeks.contains(week), isWeekCompleted(week: week, completedDays: state.completedDays) {
            state.awardedWeeks.append(week)
            state.xp += weekBonusXP
        }

        // Бонус за всю программу.
        if day >= programDays, !state.programCompleted {
            state.programCompleted = true
            state.xp += programBonusXP
        }

        state.currentDay = max(state.currentDay, day)
        refreshLevel(&state)
        return xp
    }

    /// Закрыты ли все дни недели (1…7 в первой неделе, 64…66 в десятой).
    static func isWeekCompleted(week: Int, completedDays: [Int]) -> Bool {
        guard week >= 1, week <= Program.weekCount else { return false }
        let start = (week - 1) * Program.daysPerWeek + 1
        let end = min(week * Program.daysPerWeek, Program.totalProgramDays)
        guard end >= start else { return false }
        let set = Set(completedDays)
        for day in start...end where !set.contains(day) { return false }
        return true
    }

    /// Отметка пропущенного дня (нет ни одного выполненного квеста).
    static func missDay(day: Int, state: inout GameState) {
        if !state.missedDays.contains(day) {
            state.missedDays.append(day)
            state.missedDays.sort()
        }
        state.streak = 0
        refreshLevel(&state)
    }

    /// Пересчёт уровня и ранга.
    static func refreshLevel(_ state: inout GameState) {
        state.level = LevelSystem.level(forXP: state.xp)
        state.rankName = LevelSystem.rankName(forLevel: state.level)
    }

    /// Проверка: все ли дни программы закрыты.
    static func isProgramFinished(state: GameState) -> Bool {
        state.completedDays.count >= programDays
    }

    /// Прогресс программы: 0…1.
    static func programProgress(state: GameState) -> Double {
        min(1, Double(state.completedDays.count) / Double(programDays))
    }
}
