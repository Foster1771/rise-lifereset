import Foundation

/// Чистый кэш разборов книг (DeepSeek).
///
/// Вынесен из `Store` в отдельную структуру без зависимостей от UI и
/// Keychain, чтобы его можно было покрыть юнит-тестами в пакете RiseCore
/// (`swift test` на Linux) и переиспользовать в приложении.
struct BookInsightCache {

    /// Максимальное число записей в кэше.
    static let limit = 50

    /// Ключ записи — название книги в нижнем регистре без крайних пробелов.
    static func key(for title: String) -> String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// Кэшированный разбор по названию.
    func insight(for title: String) -> BookInsight? {
        let key = Self.key(for: title)
        return entries.first { Self.key(for: $0.title) == key }
    }

    /// Сохраняет разбор, заменяя прежнюю запись с тем же названием.
    mutating func insert(_ insight: BookInsight) {
        let key = Self.key(for: insight.title)
        entries.removeAll { Self.key(for: $0.title) == key }
        entries.append(insight)
        if entries.count > Self.limit {
            entries.removeFirst(entries.count - Self.limit)
        }
    }

    /// Записи кэша (в порядке добавления).
    private(set) var entries: [BookInsight] = []

    /// Создаёт кэш с готовыми записями.
    init(entries: [BookInsight] = []) {
        self.entries = entries
    }
}
