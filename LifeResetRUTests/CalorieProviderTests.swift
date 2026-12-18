import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты локального MET-расчёта и разбора ответов провайдеров.
/// Всё работает офлайн: без ключей и без сети.
final class CalorieProviderTests: XCTestCase {

    // MARK: - MET-таблица

    func testTableIsNotEmptyAndHasSources() {
        XCTAssertFalse(MetCalculator.table.isEmpty)
        XCTAssertTrue(MetCalculator.table.allSatisfy { $0.source.hasPrefix("http") })
        XCTAssertTrue(MetCalculator.table.allSatisfy { $0.met > 0 })
    }

    func testFindByRussianSynonym() {
        XCTAssertEqual(MetCalculator.find(exercise: "бег")?.key, "running 8.1 mph")
        XCTAssertEqual(MetCalculator.find(exercise: "Ходьба")?.key, "walking 3 mph")
        XCTAssertEqual(MetCalculator.find(exercise: "йога")?.key, "yoga")
    }

    func testFindIsCaseInsensitiveAndTrims() {
        XCTAssertNotNil(MetCalculator.find(exercise: "  YOGA  "))
        XCTAssertNil(MetCalculator.find(exercise: "   "))
        XCTAssertNil(MetCalculator.find(exercise: "несуществующее упражнение"))
    }

    func testIntensityChangesMetValue() {
        let light = MetCalculator.metValue(exercise: "бег", intensity: .light)
        let moderate = MetCalculator.metValue(exercise: "бег", intensity: .moderate)
        let vigorous = MetCalculator.metValue(exercise: "бег", intensity: .vigorous)
        XCTAssertNotNil(light)
        XCTAssertNotNil(moderate)
        XCTAssertNotNil(vigorous)
        XCTAssertLessThan(light!, moderate!)
        XCTAssertLessThan(moderate!, vigorous!)
    }

    func testCalorieFormula() {
        // MET 3,5 × 3,5 × 80 ÷ 200 × 60 = 294 ккал (ходьба 4,8 км/ч, средняя интенсивность).
        let calories = MetCalculator.calories(exercise: "ходьба", weightKg: 80, minutes: 60, intensity: .moderate)
        XCTAssertNotNil(calories)
        XCTAssertEqual(calories!, 294, accuracy: 1)
    }

    func testCaloriesReturnNilForInvalidInput() {
        XCTAssertNil(MetCalculator.calories(exercise: "бег", weightKg: 0, minutes: 60, intensity: .moderate))
        XCTAssertNil(MetCalculator.calories(exercise: "бег", weightKg: 80, minutes: 0, intensity: .moderate))
        XCTAssertNil(MetCalculator.calories(exercise: "что-то неизвестное", weightKg: 80, minutes: 60, intensity: .moderate))
    }

    func testFormulaTextMentionsSourceMethod() {
        let text = MetCalculator.formulaText(met: 3.5, weightKg: 80, minutes: 60)
        XCTAssertTrue(text.contains("MET"))
        XCTAssertTrue(text.contains("80"))
    }

    func testSuggestionsAreAvailable() {
        XCTAssertFalse(MetCalculator.suggestions.isEmpty)
    }

    // MARK: - Разбор ответа DeepSeek

    func testDeepSeekExtractsCalories() {
        let text = "Примерно 320 ккал за 40 минут бега. MET около 9."
        XCTAssertEqual(DeepSeekCalorieService.extractCalories(from: text), 320)
    }

    func testDeepSeekExtractsCaloriesByKeyword() {
        XCTAssertEqual(DeepSeekCalorieService.extractCalories(from: "калорий: 250"), 250)
        XCTAssertEqual(DeepSeekCalorieService.extractCalories(from: "kcal: 180"), 180)
    }

    func testDeepSeekReturnsNilWithoutNumbers() {
        XCTAssertNil(DeepSeekCalorieService.extractCalories(from: "нет чисел"))
    }

    // MARK: - Разбор ответа Spru / бота

    func testSpruAnswerParsing() throws {
        let answer = try SpruConsultService.parseAnswer("калорий: 320\nисточник: https://example.com/met")
        XCTAssertEqual(answer.calories, 320)
        XCTAssertEqual(answer.sources, ["https://example.com/met"])
    }

    func testSpruAnswerWithoutSource() throws {
        let answer = try SpruConsultService.parseAnswer("калорий: 210")
        XCTAssertEqual(answer.calories, 210)
        XCTAssertTrue(answer.sources.isEmpty)
    }

    func testSpruAnswerWithoutCaloriesThrows() {
        XCTAssertThrowsError(try SpruConsultService.parseAnswer("не знаю")) { error in
            guard case SpruConsultError.badAnswer = error else {
                return XCTFail("Ожидалась ошибка разбора ответа")
            }
        }
    }

    func testSpruDeepLinkPayloadFitsTelegramLimit() {
        let service = SpruConsultService()
        var query = CalorieQuery()
        query.exercise = "Бег на улице"
        query.minutes = 45
        query.weightKg = 82
        let payload = service.deepLinkPayload(for: query)
        XCTAssertLessThanOrEqual(payload.count, 64)
        XCTAssertFalse(payload.contains("="))
        XCTAssertFalse(payload.contains("+"))
    }

    func testSpruDeepLinkURL() {
        let service = SpruConsultService()
        let query = CalorieQuery()
        let url = service.deepLinkURL(for: query)
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.scheme, "tg")
        XCTAssertEqual(url?.host, "resolve")
    }

    func testQuestionTextIsRussianAndIncludesParameters() {
        let service = SpruConsultService()
        var query = CalorieQuery()
        query.exercise = "Бег"
        query.minutes = 30
        query.sex = .male
        query.weightKg = 80
        let text = service.questionText(for: query)
        XCTAssertTrue(text.contains("калорий"))
        XCTAssertTrue(text.contains("Бег"))
        XCTAssertTrue(text.contains("80"))
    }

    // MARK: - Кэш

    func testCacheKeyDependsOnParameters() {
        var query = CalorieQuery()
        query.exercise = "Бег"
        query.minutes = 30
        query.weightKg = 80
        let first = query.cacheKey
        query.weightKg = 81
        XCTAssertNotEqual(first, query.cacheKey)
    }
}
