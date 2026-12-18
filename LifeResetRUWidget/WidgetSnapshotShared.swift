import Foundation

/// Сводка для виджета.
///
/// Копия структуры из основного приложения: виджет — отдельная цель сборки,
/// поэтому тип не может быть общим без общего фреймворка.
///
/// Виджет читает данные из общего контейнера (App Group). Если App Group не
/// настроен (например, сборка на бесплатной подписи), виджет показывает
/// базовый режим с подсказкой открыть приложение.
struct WidgetSnapshot: Codable {
    static let key = "widget.snapshot.v1"

    /// Идентификатор общего контейнера.
    static let appGroupIdentifier = "group.ru.lifereset.shared"

    var day: Int = 1
    var streak: Int = 0
    var level: Int = 1
    var xp: Int = 0
    var done: Int = 0
    var total: Int = 0
    var title: String = ""

    /// Читает сводку из общего UserDefaults (nil, если App Group недоступен).
    static func load() -> WidgetSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier),
              let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}
