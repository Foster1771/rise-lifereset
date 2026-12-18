import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты расчётов здоровья: калории, сон, разбор отчёта Alarmy.
final class HealthTests: XCTestCase {

    // MARK: - Калории

    func testBMRMifflinSanJeor() {
        // Мужчина: 10×80 + 6,25×180 − 5×30 + 5 = 1780
        let male = CalorieCalculator.bmr(weightKg: 80, heightCm: 180, age: 30, gender: .male)
        XCTAssertEqual(male, 1780, accuracy: 0.5)
        // Женщина: 10×60 + 6,25×165 − 5×30 − 161 = 1320,25
        let female = CalorieCalculator.bmr(weightKg: 60, heightCm: 165, age: 30, gender: .female)
        XCTAssertEqual(female, 1320.25, accuracy: 0.5)
    }

    func testBMRUsesMinimumAge() {
        let young = CalorieCalculator.bmr(weightKg: 70, heightCm: 175, age: 5, gender: .male)
        let adult = CalorieCalculator.bmr(weightKg: 70, heightCm: 175, age: 14, gender: .male)
        XCTAssertEqual(young, adult, accuracy: 0.0001)
    }

    func testActivityMultipliers() {
        XCTAssertEqual(CalorieCalculator.activityMultiplier(level: 1), 1.2, accuracy: 0.0001)
        XCTAssertEqual(CalorieCalculator.activityMultiplier(level: 3), 1.55, accuracy: 0.0001)
        XCTAssertEqual(CalorieCalculator.activityMultiplier(level: 5), 1.9, accuracy: 0.0001)
        // Выход за диапазон не ломает расчёт.
        XCTAssertEqual(CalorieCalculator.activityMultiplier(level: 99), 1.9, accuracy: 0.0001)
    }

    func testTDEEAndActiveEnergy() {
        let tdee = CalorieCalculator.tdee(weightKg: 80, heightCm: 180, age: 30, gender: .male, activityLevel: 1)
        XCTAssertEqual(tdee, 1780 * 1.2, accuracy: 0.5)
        let total = CalorieCalculator.totalBurn(tdee: tdee, activeEnergy: 300)
        XCTAssertEqual(total, tdee + 300, accuracy: 0.0001)
        let derived = CalorieCalculator.activeEnergyFromTotal(total: tdee + 300, tdee: tdee)
        XCTAssertEqual(derived, 300, accuracy: 0.0001)
    }

    func testRemainingCaloriesNeverNegative() {
        XCTAssertEqual(CalorieCalculator.remaining(goal: 2000, burned: 2100), 0)
        XCTAssertEqual(CalorieCalculator.remaining(goal: 2000, burned: 1500), 500)
    }

    // MARK: - Качество сна

    func testSleepEfficiency() {
        let stages: [SleepStage: Double] = [.awake: 30, .rem: 60, .core: 240, .deep: 90]
        let efficiency = SleepQualityScorer.efficiency(stages: stages)
        // 390 сна из 420 минут в постели.
        XCTAssertEqual(efficiency, 390.0 / 420.0, accuracy: 0.0001)
    }

    func testSleepShares() {
        let stages: [SleepStage: Double] = [.awake: 30, .rem: 60, .core: 240, .deep: 90]
        XCTAssertEqual(SleepQualityScorer.deepShare(stages: stages), 90.0 / 390.0, accuracy: 0.0001)
        XCTAssertEqual(SleepQualityScorer.remShare(stages: stages), 60.0 / 390.0, accuracy: 0.0001)
    }

    func testSleepScoreIsBoundedAndPenalisesLatency() {
        let stages: [SleepStage: Double] = [.awake: 20, .rem: 120, .core: 240, .deep: 100]
        let normal = SleepQualityScorer.score(stages: stages)
        let late = SleepQualityScorer.score(stages: stages, latencyMinutes: 60)
        XCTAssertGreaterThan(normal, 0)
        XCTAssertLessThanOrEqual(normal, 100)
        XCTAssertLessThan(late, normal)
    }

    func testEmptyStagesGiveZeroScore() {
        XCTAssertEqual(SleepQualityScorer.score(stages: [:]), 0)
        XCTAssertEqual(SleepQualityScorer.efficiency(stages: [:]), 0)
    }

    func testSleepCommentBands() {
        XCTAssertEqual(SleepQualityScorer.comment(for: 90), "Отличный сон")
        XCTAssertEqual(SleepQualityScorer.comment(for: 75), "Хороший сон")
        XCTAssertEqual(SleepQualityScorer.comment(for: 60), "Средний сон")
        XCTAssertEqual(SleepQualityScorer.comment(for: 40), "Сон так себе")
        XCTAssertEqual(SleepQualityScorer.comment(for: 10), "Сон нужно чинить")
    }

    // MARK: - Разбор отчёта Alarmy

    func testAlarmyParserReadsStages() throws {
        let text = """
        Awake time: 25m
        Deep sleep: 1h 20m
        REM sleep: 45m
        Light sleep: 3h 30m
        """
        let result = AlarmyReportParser.parse(text)
        let awake = try XCTUnwrap(result.stages[.awake])
        let deep = try XCTUnwrap(result.stages[.deep])
        let rem = try XCTUnwrap(result.stages[.rem])
        let core = try XCTUnwrap(result.stages[.core])
        XCTAssertEqual(awake, 25, accuracy: 0.001)
        XCTAssertEqual(deep, 80, accuracy: 0.001)
        XCTAssertEqual(rem, 45, accuracy: 0.001)
        XCTAssertEqual(core, 210, accuracy: 0.001)
        XCTAssertTrue(result.hasData)
    }

    func testAlarmyParserReadsQualityAndTotal() throws {
        let text = """
        Sleep Quality Score 82
        Total sleep: 7h 15m
        """
        let result = AlarmyReportParser.parse(text)
        let total = try XCTUnwrap(result.totalSleepMinutes)
        XCTAssertEqual(result.qualityScore, 82)
        XCTAssertEqual(total, 435, accuracy: 0.001)
    }

    func testAlarmyParserIgnoresUnknownLines() throws {
        let text = """
        Some unknown line
        Deep sleep: 40m
        Another unknown line
        """
        let result = AlarmyReportParser.parse(text)
        let deep = try XCTUnwrap(result.stages[.deep])
        XCTAssertEqual(deep, 40, accuracy: 0.001)
        XCTAssertEqual(result.unrecognizedLines.count, 2)
    }

    func testAlarmyParserRejectsRussianLines() throws {
        let text = """
        Сон так себе
        Deep sleep: 40m
        """
        let result = AlarmyReportParser.parse(text)
        // Русская строка не попадает в qualityScore и отбрасывается явно.
        XCTAssertNil(result.qualityScore)
        let deep = try XCTUnwrap(result.stages[.deep])
        XCTAssertEqual(deep, 40, accuracy: 0.001)
        XCTAssertTrue(result.hasUnsupportedLanguage)
        XCTAssertEqual(result.unsupportedLanguageLines.count, 1)
        XCTAssertFalse(result.unrecognizedLines.contains("Сон так себе"))
    }

    func testAlarmyParserIsRobustToEmptyText() {
        let result = AlarmyReportParser.parse("")
        XCTAssertFalse(result.hasData)
        XCTAssertTrue(result.unrecognizedLines.isEmpty)
    }

    func testDurationParsing() {
        XCTAssertEqual(AlarmyReportParser.durationMinutes(in: "1h 30m"), 90, accuracy: 0.001)
        XCTAssertEqual(AlarmyReportParser.durationMinutes(in: "45m"), 45, accuracy: 0.001)
        XCTAssertEqual(AlarmyReportParser.durationMinutes(in: "30s"), 0.5, accuracy: 0.001)
    }

    // MARK: - Метрики

    func testHealthMetricValues() {
        var metrics = HealthMetrics()
        metrics.steps = 8000
        metrics.sleepHours = 7
        metrics.activeEnergyBurned = 400
        XCTAssertEqual(HealthMetric.steps.value(in: metrics), 8000.0, accuracy: 0.001)
        XCTAssertEqual(HealthMetric.sleepHours.value(in: metrics), 7.0, accuracy: 0.001)
        XCTAssertEqual(HealthMetric.activeCalories.value(in: metrics), 400.0, accuracy: 0.001)
    }

    func testHealthSettingsDefaults() {
        let settings = HealthSettings()
        XCTAssertEqual(settings.stepGoal, 10000)
        XCTAssertEqual(settings.sleepGoalHours, 7.5, accuracy: 0.0001)
        XCTAssertEqual(settings.calorieGoal, 2500)
        XCTAssertFalse(settings.useHealthKit)
    }
}
