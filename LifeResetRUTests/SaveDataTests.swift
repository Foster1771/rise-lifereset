import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты сохранения, миграции схемы и экспорта.
final class SaveDataTests: XCTestCase {

    func testSchemaVersionIsCurrent() {
        XCTAssertEqual(SaveData.currentSchemaVersion, 6)
    }

    func testMigrationFromVersionOne() {
        var save = SaveData()
        save.schemaVersion = 1
        save.migrate()
        XCTAssertEqual(save.schemaVersion, SaveData.currentSchemaVersion)
    }

    func testMigrationKeepsExistingData() {
        var save = SaveData()
        save.schemaVersion = 2
        save.profile.name = "Герой"
        save.habits = [Habit()]
        save.migrate()
        XCTAssertEqual(save.profile.name, "Герой")
        XCTAssertEqual(save.habits.count, 1)
    }

    func testMigrationAddsHealthAndTrainingData() {
        var save = SaveData()
        save.schemaVersion = 3
        save.migrate()
        XCTAssertEqual(save.healthSettings.stepGoal, 10000)
        XCTAssertTrue(save.exerciseSessions.isEmpty)
        XCTAssertTrue(save.calorieCache.isEmpty)
        XCTAssertFalse(save.aiSettings.networkEnabled)
        XCTAssertFalse(save.aiSettings.deepSeekEnabled)
    }

    func testMigrationAddsEconomyMode() {
        var save = SaveData()
        save.schemaVersion = 5
        save.migrate()
        XCTAssertFalse(save.settings.economyMode)
        XCTAssertEqual(save.schemaVersion, SaveData.currentSchemaVersion)
    }

    func testSettingsDecodeWithoutEconomyModeKey() {
        // Старое сохранение без ключа economyMode должно загружаться,
        // а не падать на декодировании.
        let json = """
        {"notificationsEnabled":true,"reminderHour":8,"reminderMinute":30,"themeMode":"dark","defaultIntensity":"medium","hardMode":false,"hapticsEnabled":true,"onboardingCompleted":true}
        """
        let data = Data(json.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let settings = try? decoder.decode(AppSettings.self, from: data) else {
            return XCTFail("Настройки без economyMode не декодировались")
        }
        XCTAssertFalse(settings.economyMode)
        XCTAssertTrue(settings.notificationsEnabled)
        XCTAssertEqual(settings.reminderHour, 8)
    }

    func testOldSaveWithoutNewKeysDecodes() {
        // Старое сохранение без ключей здоровья/тренировок должно
        // декодироваться, а не падать (миграция доработает данные).
        let json = """
        {"schemaVersion":2,"profile":{"name":"Герой"},"gameState":{"xp":50},"habits":[],"quests":[]}
        """
        let data = Data(json.utf8)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard var save = try? decoder.decode(SaveData.self, from: data) else {
            return XCTFail("Старое сохранение не декодировалось")
        }
        XCTAssertEqual(save.profile.name, "Герой")
        XCTAssertEqual(save.gameState.xp, 50)
        XCTAssertTrue(save.exerciseSessions.isEmpty)
        save.migrate()
        XCTAssertEqual(save.schemaVersion, SaveData.currentSchemaVersion)
    }

    func testJSONExportAndImportRoundTrip() {
        var save = SaveData()
        save.profile.name = "Тест"
        save.gameState.xp = 123
        save.habits = [Habit()]
        let json = Persistence.exportJSON(save)
        XCTAssertFalse(json.isEmpty)
        guard let restored = Persistence.importJSON(json) else {
            return XCTFail("Импорт не удался")
        }
        XCTAssertEqual(restored.profile.name, "Тест")
        XCTAssertEqual(restored.gameState.xp, 123)
        XCTAssertEqual(restored.habits.count, 1)
    }

    func testImportOfBrokenJSONReturnsNil() {
        XCTAssertNil(Persistence.importJSON("не json"))
    }

    func testCSVExportHasHeaderAndAllDays() {
        let quests = (1...3).map { day in
            var quest = Quest()
            quest.day = day
            quest.week = GameEngine.week(forDay: day)
            quest.targetValue = 1
            return quest
        }
        let csv = Persistence.exportCSV(state: GameState(), quests: quests, habits: [Habit()])
        let lines = csv.components(separatedBy: "\n")
        XCTAssertEqual(lines.first, "day,week,completed,habit,target,xp")
        XCTAssertEqual(lines.count, 67) // заголовок + 66 дней
    }

    func testWorkoutCSVExport() {
        var session = ExerciseSession()
        session.exercise = "Бег, утром"
        session.minutes = 30
        session.calories = 300
        session.metValue = 9
        session.sources = ["https://example.com"]
        let csv = Persistence.exportWorkoutsCSV([session])
        XCTAssertTrue(csv.hasPrefix("date,exercise,minutes,intensity,calories,met,source,sources"))
        XCTAssertTrue(csv.contains("Бег утром"))
        XCTAssertTrue(csv.contains("300"))
    }

    func testGameAttributesDecodeMissingRecoveryField() throws {
        let json = """
        {"wisdom": 20, "confidence": 21, "strength": 22, "discipline": 23, "focus": 24}
        """
        let data = Data(json.utf8)
        let attributes = try JSONDecoder().decode(GameAttributes.self, from: data)
        XCTAssertEqual(attributes.wisdom, 20)
        XCTAssertEqual(attributes.recovery, 10)
    }
}
