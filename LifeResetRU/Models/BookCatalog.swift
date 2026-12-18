import Foundation

/// Раздел встроенной библиотеки книг.
enum BookSection: String, Codable, CaseIterable, Identifiable {
    case philosophy
    case economics
    case psychology
    case productivity
    case classics
    case selfDevelopment

    var id: String { rawValue }

    /// Название раздела для интерфейса.
    var title: String {
        switch self {
        case .philosophy: return "Философия"
        case .economics: return "Экономика"
        case .psychology: return "Психология"
        case .productivity: return "Продуктивность"
        case .classics: return "Классика"
        case .selfDevelopment: return "Саморазвитие"
        }
    }

    /// Имя обложки раздела в каталоге ассетов.
    var coverAssetName: String {
        switch self {
        case .philosophy: return "CoverPhilosophy"
        case .economics: return "CoverEconomy"
        case .psychology: return "CoverPsychology"
        case .productivity: return "CoverProductivity"
        case .classics: return "CoverClassics"
        case .selfDevelopment: return "CoverSelfDevelopment"
        }
    }

    /// Иконка раздела.
    var icon: String {
        switch self {
        case .philosophy: return "sun.max.fill"
        case .economics: return "chart.line.uptrend.xyaxis"
        case .psychology: return "brain.head.profile"
        case .productivity: return "clock.fill"
        case .classics: return "book.closed.fill"
        case .selfDevelopment: return "arrow.up.forward.circle.fill"
        }
    }
}

/// Краткий пересказ книги из встроенной библиотеки.
///
/// Все тексты написаны своими словами: это авторский пересказ идей,
/// а не цитаты и не копия чужих изданий.
struct BookSummary: Identifiable, Codable, Hashable {
    /// Устойчивый идентификатор книги.
    let id: String
    /// Название.
    let title: String
    /// Автор.
    let author: String
    /// Раздел каталога.
    let section: BookSection
    /// Краткий пересказ (1–3 абзаца).
    let summary: String
    /// Ключевые идеи (3–5 штук).
    let keyIdeas: [String]
    /// Одно практическое действие.
    let action: String

    /// Инициалы автора для заглушки обложки.
    var authorInitials: String {
        let parts = author
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first }
            .map { String($0).uppercased() }
        return parts.isEmpty ? "?" : parts.joined()
    }
}

/// Встроенная библиотека: книги по шести разделам.
///
/// Пересказы написаны своими словами и коротко — это навигация по идеям,
/// а не замена чтению. Каталог собирается из отдельных файлов
/// `Models/Books/*Books.swift`, по одному на раздел.
enum BookCatalog {

    /// Книга по идентификатору.
    static func book(id: String) -> BookSummary? {
        allBooks.first { $0.id == id }
    }

    /// Все книги каталога (собирается один раз, лениво).
    ///
    /// Списки разделов статические, поэтому массив создаётся при первом
    /// обращении и дальше переиспользуется — строки не пересобираются
    /// на каждом перерисовывании экрана.
    static let allBooks: [BookSummary] = PhilosophyBooks.books
        + EconomyBooks.books
        + PsychologyBooks.books
        + ProductivityBooks.books
        + ClassicsBooks.books
        + SelfDevelopmentBooks.books

    /// Все книги каталога (совместимое имя).
    static let books: [BookSummary] = allBooks

    /// Книги одного раздела (без поиска по тексту).
    static func books(in section: BookSection) -> [BookSummary] {
        sectionCache[section] ?? []
    }

    /// Количество книг по разделам — считается один раз.
    static let sectionCounts: [BookSection: Int] = {
        var result: [BookSection: Int] = [:]
        for section in BookSection.allCases {
            result[section] = allBooks.filter { $0.section == section }.count
        }
        return result
    }()

    /// Поисковый индекс: название и автор в нижнем регистре.
    ///
    /// Готовится один раз, чтобы поиск не приводил строки к нижнему
    /// регистру на каждом нажатии клавиши.
    static let searchIndex: [(book: BookSummary, title: String, author: String)] = {
        allBooks.map { book in
            (book, book.title.lowercased(), book.author.lowercased())
        }
    }()

    /// Кэш книг по разделам.
    private static let sectionCache: [BookSection: [BookSummary]] = {
        var result: [BookSection: [BookSummary]] = [:]
        for section in BookSection.allCases {
            result[section] = allBooks.filter { $0.section == section }
        }
        return result
    }()

    /// Поиск по названию и автору.
    static func search(_ query: String, section: BookSection?) -> [BookSummary] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if trimmed.isEmpty {
            guard let section else { return allBooks }
            return books(in: section)
        }
        return searchIndex.compactMap { entry in
            guard section == nil || entry.book.section == section else { return nil }
            guard entry.title.contains(trimmed) || entry.author.contains(trimmed) else { return nil }
            return entry.book
        }
    }
}
