import Foundation

/// Запись дневника.
struct JournalEntry: Identifiable, Codable, Hashable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case id
        case date
        case day
        case text
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        date = try container.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        day = try container.decodeIfPresent(Int.self, forKey: .day) ?? 1
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? ""
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        id: UUID = UUID(),
        date: Date = Date(),
        day: Int = 1,
        text: String = ""
    ) {
        self.id = id
        self.date = date
        self.day = day
        self.text = text
    }

    var id: UUID = UUID()
    var date: Date = Date()
    var day: Int = 1
    var text: String = ""
}
