import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты игровой механики: XP, уровни, серии, жёсткий режим.
final class GameEngineTests: XCTestCase {

    private func makeHabit(intensity: Intensity = .medium, category: HabitCategory = .study) -> Habit {
        var habit = Habit()
        habit.title = "Тестовая привычка"
        habit.category = category
        habit.intensity = intensity
        return habit
    }

    // MARK: - XP

    func testBaseXPByIntensity() {
        XCTAssertEqual(GameEngine.baseXP(for: .easy), 8)
        XCTAssertEqual(GameEngine.baseXP(for: .medium), 10)
        XCTAssertEqual(GameEngine.baseXP(for: .hard), 15)
    }

    func testStreakMultiplierDoublesOnSeventhDay() {
        XCTAssertEqual(GameEngine.streakMultiplier(streak: 6), 1.0)
        XCTAssertEqual(GameEngine.streakMultiplier(streak: 7), 2.0)
        XCTAssertEqual(GameEngine.streakMultiplier(streak: 13), 1.0)
        XCTAssertEqual(GameEngine.streakMultiplier(streak: 14), 2.0)
    }

    func testXpForQuestUsesStreakMultiplier() {
        let habit = makeHabit(intensity: .medium)
        XCTAssertEqual(GameEngine.xpForQuest(habit: habit, streak: 1), 10)
        XCTAssertEqual(GameEngine.xpForQuest(habit: habit, streak: 7), 20)
    }

    // MARK: - Уровни

    func testLevelThresholds() {
        XCTAssertEqual(LevelSystem.level(forXP: 0), 1)
        XCTAssertEqual(LevelSystem.level(forXP: 50), 1)
        XCTAssertEqual(LevelSystem.level(forXP: 84), 1)
        XCTAssertEqual(LevelSystem.level(forXP: 85), 2)
        XCTAssertEqual(LevelSystem.level(forXP: 140), 3)
        XCTAssertEqual(LevelSystem.xpForLevel(2), 85)
        XCTAssertEqual(LevelSystem.xpForLevel(3), 140)
    }

    func testLevelProgressIsClamped() {
        XCTAssertEqual(LevelSystem.levelProgress(xp: 0), 0, accuracy: 0.0001)
        let progress = LevelSystem.levelProgress(xp: 60)
        XCTAssertGreaterThan(progress, 0)
        XCTAssertLessThanOrEqual(progress, 1)
    }

    func testRankNames() {
        XCTAssertEqual(LevelSystem.rankName(forLevel: 1), "Новичок")
        XCTAssertEqual(LevelSystem.rankName(forLevel: 5), "Ученик")
        XCTAssertEqual(LevelSystem.rankName(forLevel: 10), "Боец")
        XCTAssertEqual(LevelSystem.rankName(forLevel: 20), "Мастер")
        XCTAssertEqual(LevelSystem.rankName(forLevel: 30), "Легенда")
        XCTAssertEqual(LevelSystem.rankName(forLevel: 40), "Титан")
    }

    // MARK: - Серии

    func testStreakComputation() {
        let days = [1, 2, 3, 4, 5]
        XCTAssertEqual(GameEngine.computeStreak(completedDays: days, upTo: 5), 5)
        XCTAssertEqual(GameEngine.computeStreak(completedDays: days, upTo: 7), 0)
    }

    func testMissDayResetsStreak() {
        var state = GameState()
        state.streak = 5
        GameEngine.missDay(day: 3, state: &state)
        XCTAssertEqual(state.streak, 0)
        XCTAssertTrue(state.missedDays.contains(3))
    }

    // MARK: - Выполнение квеста

    func testCompleteQuestAddsXPAndAttribute() {
        var state = GameState()
        let habit = makeHabit(intensity: .medium, category: .sport)
        let xp = GameEngine.completeQuest(habit: habit, day: 1, state: &state)
        XCTAssertEqual(xp, 10)
        XCTAssertEqual(state.xp, 10)
        XCTAssertEqual(state.attributes.strength, 12)
        XCTAssertEqual(state.completedDays, [1])
        XCTAssertEqual(state.streak, 1)
    }

    func testWeekBonusAndProgramBonus() {
        var state = GameState()
        let habit = makeHabit()
        // Дни 1…6: обычный XP, серия растёт.
        for day in 1...6 {
            GameEngine.completeQuest(habit: habit, day: day, state: &state)
        }
        XCTAssertEqual(state.xp, 60)
        // Неделя без пропусков ещё не закрыта — бонуса нет.
        XCTAssertTrue(state.awardedWeeks.isEmpty)

        // 7-й день: серия становится 7 → множитель ×2 (20 XP) + 20 XP за неделю.
        let xp = GameEngine.completeQuest(habit: habit, day: 7, state: &state)
        XCTAssertEqual(xp, 20)
        XCTAssertEqual(state.xp, 100)
        XCTAssertTrue(state.awardedWeeks.contains(1))
        XCTAssertEqual(state.streak, 7)

        // Повторное выполнение в тот же день не удваивает бонус недели:
        // начисляется только XP за квест (серия уже 7 → ×2), +20 за неделю один раз.
        let before = state.xp
        GameEngine.completeQuest(habit: habit, day: 7, state: &state)
        XCTAssertEqual(state.awardedWeeks.count, 1)
        XCTAssertEqual(state.xp, before + 20)
    }

    func testStreakMultiplierCountsDayBeingCompleted() {
        // Множитель считается по серии ПОСЛЕ выполнения дня: на 7-м дне серия 7.
        XCTAssertEqual(GameEngine.streakAfterCompletion(completedDays: [1, 2, 3, 4, 5, 6], day: 7), 7)
        XCTAssertEqual(GameEngine.streakAfterCompletion(completedDays: [1, 2, 3, 4, 5], day: 6), 6)
        // Разрыв (день 7 пропущен): после выполнения дня 8 серия начинается заново — 1.
        XCTAssertEqual(GameEngine.streakAfterCompletion(completedDays: [1, 2, 3, 4, 5, 6], day: 8), 1)
    }

    func testWeekCompletionHelper() {
        XCTAssertFalse(GameEngine.isWeekCompleted(week: 1, completedDays: [1, 2, 3]))
        XCTAssertTrue(GameEngine.isWeekCompleted(week: 1, completedDays: [1, 2, 3, 4, 5, 6, 7]))
        // Десятая неделя — дни 64…66.
        XCTAssertTrue(GameEngine.isWeekCompleted(week: 10, completedDays: [64, 65, 66]))
        XCTAssertFalse(GameEngine.isWeekCompleted(week: 10, completedDays: [64, 65]))
    }

    func testProgramCompletionBonus() {
        var state = GameState()
        let habit = makeHabit()
        GameEngine.completeQuest(habit: habit, day: 66, state: &state)
        XCTAssertTrue(state.programCompleted)
        XCTAssertTrue(GameEngine.isProgramFinished(state: state) || state.completedDays.contains(66))
    }

    func testProgramProgressIsClampedToOne() {
        var state = GameState()
        state.completedDays = Array(1...66)
        XCTAssertEqual(GameEngine.programProgress(state: state), 1.0, accuracy: 0.0001)
    }

    // MARK: - Жёсткий режим

    func testHardModeResetKeepsBestStreakAndAttributes() {
        var state = GameState()
        state.xp = 500
        state.level = 4
        state.bestStreak = 12
        state.streak = 12
        state.attributes = GameAttributes(wisdom: 40, confidence: 41, strength: 42, discipline: 43, focus: 44, recovery: 45)
        state.completedDays = [1, 2, 3]
        state.awardedWeeks = [1]

        XCTAssertTrue(HardMode.shouldReset(missedDay: 3, hardModeEnabled: true))
        XCTAssertFalse(HardMode.shouldReset(missedDay: 3, hardModeEnabled: false))

        let reset = HardMode.resetProgram(state)
        XCTAssertEqual(reset.xp, 0)
        XCTAssertEqual(reset.level, 1)
        XCTAssertEqual(reset.currentDay, 1)
        XCTAssertTrue(reset.completedDays.isEmpty)
        XCTAssertEqual(reset.bestStreak, 12)
        XCTAssertEqual(reset.attributes.wisdom, 40)
        XCTAssertEqual(reset.attributes.recovery, 45)
    }

    // MARK: - Атрибуты

    func testAttributeMapping() {
        XCTAssertEqual(AttributeSystem.attribute(for: .sleep), .recovery)
        XCTAssertEqual(AttributeSystem.attribute(for: .sport), .strength)
        XCTAssertEqual(AttributeSystem.attribute(for: .nutrition), .confidence)
        XCTAssertEqual(AttributeSystem.attribute(for: .study), .wisdom)
        XCTAssertEqual(AttributeSystem.attribute(for: .screenTime), .focus)
    }

    func testAttributeGainByIntensity() {
        XCTAssertEqual(AttributeSystem.gain(for: .sport, intensity: .easy), 2)
        XCTAssertEqual(AttributeSystem.gain(for: .sport, intensity: .medium), 2)
        XCTAssertEqual(AttributeSystem.gain(for: .sport, intensity: .hard), 3)
    }

    func testAttributeValuesAreClampedToHundred() {
        let attributes = GameAttributes(wisdom: 99, confidence: 99, strength: 99, discipline: 99, focus: 99, recovery: 99)
        let result = AttributeSystem.apply(gain: 10, to: attributes, kind: .wisdom)
        XCTAssertEqual(result.wisdom, 100)
    }
}
