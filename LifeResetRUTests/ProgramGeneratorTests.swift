import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты генератора программы.
final class ProgramGeneratorTests: XCTestCase {

    private func makeHabit(title: String = "Привычка", scope: HabitScope = .allWeeks, metric: HealthMetric? = nil, target: Double = 1) -> Habit {
        var habit = Habit()
        habit.title = title
        habit.scope = scope
        habit.healthMetric = metric
        habit.targetValue = target
        habit.isDaily = true
        return habit
    }

    func testProgramHasTenWeeksAndSixtySixDays() {
        var profile = UserProfile()
        profile.intensity = .medium
        let program = ProgramGenerator.generate(profile: profile, habits: [makeHabit()], startDate: Date())
        XCTAssertEqual(program.weeks.count, 10)
        XCTAssertEqual(program.totalDays, 66)
        XCTAssertNotNil(program.startDate)
        XCTAssertNotNil(program.endDate)
    }

    func testIntensityProgressesAcrossWeeks() {
        XCTAssertEqual(ProgramGenerator.intensityForWeek(1, base: .medium, progression: true), .easy)
        XCTAssertEqual(ProgramGenerator.intensityForWeek(2, base: .medium, progression: true), .easy)
        XCTAssertEqual(ProgramGenerator.intensityForWeek(3, base: .medium, progression: true), .medium)
        XCTAssertEqual(ProgramGenerator.intensityForWeek(9, base: .medium, progression: true), .hard)
        XCTAssertEqual(ProgramGenerator.intensityForWeek(1, base: .hard, progression: false), .hard)
    }

    func testCurrentWeekScopeOnlyInFirstWeek() {
        let habits = [makeHabit(title: "Разовое", scope: .currentWeek), makeHabit(title: "Постоянное", scope: .allWeeks)]
        let first = ProgramGenerator.habitsForWeek(1, base: habits, intensity: .easy)
        let second = ProgramGenerator.habitsForWeek(2, base: habits, intensity: .easy)
        XCTAssertEqual(first.count, 2)
        XCTAssertEqual(second.count, 1)
        XCTAssertEqual(second.first?.title, "Постоянное")
    }

    func testFocusTextForEveryWeek() {
        for week in 1...10 {
            let focus = ProgramGenerator.focusForWeek(week)
            XCTAssertFalse(focus.isEmpty)
        }
    }

    func testQuestsGeneratedForAllDays() {
        var profile = UserProfile()
        profile.intensity = .medium
        let habit = makeHabit()
        let program = ProgramGenerator.generate(profile: profile, habits: [habit], startDate: Date())
        let quests = ProgramGenerator.makeQuests(program: program, habits: [habit])
        XCTAssertEqual(quests.count, 66)
        XCTAssertEqual(Set(quests.map { $0.day }).count, 66)
        XCTAssertTrue(quests.allSatisfy { $0.week >= 1 && $0.week <= 10 })
    }

    func testMetricQuestKeepsMetricAndTarget() {
        var profile = UserProfile()
        profile.intensity = .medium
        let habit = makeHabit(title: "Шаги", metric: .steps, target: 8000)
        let program = ProgramGenerator.generate(profile: profile, habits: [habit], startDate: Date())
        let quests = ProgramGenerator.makeQuests(program: program, habits: [habit])
        XCTAssertEqual(quests.count, 66)
        XCTAssertTrue(quests.allSatisfy { $0.metric == .steps })
        XCTAssertTrue(quests.allSatisfy { $0.targetValue == 8000 })
        XCTAssertTrue(quests.allSatisfy { $0.progress == 0 })
    }

    func testQuestsFilteredByDayAndWeek() {
        var profile = UserProfile()
        profile.intensity = .medium
        let habit = makeHabit()
        let program = ProgramGenerator.generate(profile: profile, habits: [habit], startDate: Date())
        let quests = ProgramGenerator.makeQuests(program: program, habits: [habit])
        XCTAssertEqual(ProgramGenerator.quests(forDay: 3, from: quests).count, 1)
        XCTAssertEqual(ProgramGenerator.quests(forWeek: 2, from: quests).count, 7)
    }

    func testIncludesOnDayForWeeklyFrequency() {
        var habit = makeHabit()
        habit.isDaily = false
        habit.timesPerWeek = 3
        let days = (1...7).filter { ProgramGenerator.includesOnDay(habit, day: $0) }
        XCTAssertEqual(days.count, 3)
    }

    func testSeedDataHasCatalogAndFaq() {
        XCTAssertFalse(SeedData.habitCatalog.isEmpty)
        XCTAssertFalse(SeedData.cards.isEmpty)
        XCTAssertFalse(SeedData.faq.isEmpty)
        XCTAssertEqual(SeedData.cards.count, 16)
        XCTAssertEqual(SeedData.faq.count, 6)
    }

    func testMetricHabitsInCatalog() {
        XCTAssertTrue(SeedData.habitCatalog.contains { $0.healthMetric == .steps })
        XCTAssertTrue(SeedData.habitCatalog.contains { $0.healthMetric == .sleepHours })
        XCTAssertTrue(SeedData.habitCatalog.contains { $0.healthMetric == .activeCalories })
    }
}
