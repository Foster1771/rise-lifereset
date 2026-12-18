import Foundation

/// Слой хранения: JSON-файл в Application Support, версия схемы, миграции.
enum Persistence {

    /// Имя файла с данными.
    static let fileName = "lifecycle.json"

    /// Имя общего контейнера (App Group). Без платного аккаунта App Group
    /// недоступен — виджет переключится на базовый режим.
    static let appGroupIdentifier = "group.ru.lifereset.shared"

    /// Общий UserDefaults для виджета (nil, если App Group не настроен).
    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }

    /// Каталог Application Support / LifeResetRU.
    static var directoryURL: URL {
        // На Linux каталог Application Support недоступен — используем
        // домашний каталог пользователя, чтобы путь всегда существовал.
        #if os(Linux)
        let base = URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
            .appendingPathComponent(".local/share", isDirectory: true)
        #else
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        #endif
        return base.appendingPathComponent("LifeResetRU", isDirectory: true)
    }

    /// URL файла данных.
    static var fileURL: URL {
        directoryURL.appendingPathComponent(fileName)
    }

    /// Загружает данные. При повреждении файла возвращает nil и сохраняет бэкап.
    static func load() -> SaveData? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return nil }
        do {
            let data = try Data(contentsOf: fileURL)
            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .iso8601
            var loaded = try decoder.decode(SaveData.self, from: data)
            if loaded.schemaVersion < SaveData.currentSchemaVersion {
                loaded.migrate()
                try? Persistence.save(loaded)
            }
            return loaded
        } catch {
            // Повреждённый файл не должен ронять приложение: сохраняем копию и начинаем заново.
            let backupURL = directoryURL.appendingPathComponent("lifecycle-corrupted-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: fileURL, to: backupURL)
            return nil
        }
    }

    /// Сохраняет данные.
    static func save(_ save: SaveData) throws {
        var payload = save
        payload.schemaVersion = SaveData.currentSchemaVersion
        payload.savedAt = Date()
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(payload)
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    /// Экспорт в JSON-строку.
    static func exportJSON(_ save: SaveData) -> String {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(save) else { return "{}" }
        return String(data: data, encoding: .utf8) ?? "{}"
    }

    /// Экспорт прогресса в CSV (по дням программы).
    static func exportCSV(state: GameState, quests: [Quest], habits: [Habit]) -> String {
        var lines = ["day,week,completed,habit,target,xp"]
        let grouped = Dictionary(grouping: quests, by: { $0.day })
        for day in 1...GameEngine.programDays {
            let dayQuests = grouped[day] ?? []
            if dayQuests.isEmpty {
                lines.append("\(day),\(GameEngine.week(forDay: day)),0,,,")
                continue
            }
            for quest in dayQuests {
                let habit = habits.first { $0.id == quest.habitId }
                let title = (habit?.title ?? "привычка").replacingOccurrences(of: ",", with: " ")
                lines.append("\(day),\(quest.week),\(quest.completed ? 1 : 0),\(title),\(quest.targetValue),\(quest.xp)")
            }
        }
        return lines.joined(separator: "\n")
    }

    /// Экспорт истории тренировок в CSV.
    static func exportWorkoutsCSV(_ sessions: [ExerciseSession]) -> String {
        var lines = ["date,exercise,minutes,intensity,calories,met,source,sources"]
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        for session in sessions.sorted(by: { $0.date > $1.date }) {
            // Запятая в названии ломает CSV-колонки — заменяем на пробел
            // и схлопываем повторы, чтобы «Бег, утром» стало «Бег утром».
            let title = session.exercise
                .replacingOccurrences(of: ",", with: " ")
                .split(separator: " ", omittingEmptySubsequences: true)
                .joined(separator: " ")
            let intensity = session.intensity.rawValue
            let calories = session.calories.map { String(format: "%.1f", $0) } ?? ""
            let met = session.metValue.map { String(format: "%.1f", $0) } ?? ""
            let sources = session.sources.joined(separator: " ").replacingOccurrences(of: ",", with: " ")
            lines.append("\(formatter.string(from: session.date)),\(title),\(Int(session.minutes)),\(intensity),\(calories),\(met),\(session.source.rawValue),\(sources)")
        }
        return lines.joined(separator: "\n")
    }

    /// Импорт из JSON-строки.
    static func importJSON(_ text: String) -> SaveData? {
        guard let data = text.data(using: .utf8) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard var save = try? decoder.decode(SaveData.self, from: data) else { return nil }
        if save.schemaVersion < SaveData.currentSchemaVersion {
            save.migrate()
        }
        return save
    }
}
