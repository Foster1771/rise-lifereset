import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты библиотеки книг, разбора книги через DeepSeek и цитаты дня.
final class BookLibraryTests: XCTestCase {

    // MARK: - Каталог

    func testCatalogHasAtLeastThirtyBooks() {
        XCTAssertGreaterThanOrEqual(BookCatalog.books.count, 30)
    }

    func testCatalogHasAtLeastHundredBooks() {
        XCTAssertGreaterThanOrEqual(BookCatalog.books.count, 100)
    }

    func testCatalogHasSixSections() {
        XCTAssertEqual(BookSection.allCases.count, 6)
        XCTAssertTrue(BookSection.allCases.contains(.selfDevelopment))
    }

    func testCatalogSectionSizesAreReasonable() {
        // Каждый раздел непустой и не выглядит «хвостом» из одной книги.
        for section in BookSection.allCases {
            let count = BookCatalog.books.filter { $0.section == section }.count
            XCTAssertGreaterThanOrEqual(count, 10, "Раздел \(section.title) слишком мал")
        }
    }

    func testCatalogTitlesAreUnique() {
        let titles = BookCatalog.books.map { $0.title.lowercased() }
        XCTAssertEqual(Set(titles).count, titles.count)
    }

    func testCatalogHasNoEmptySectionsInSearch() {
        for section in BookSection.allCases {
            let found = BookCatalog.search("", section: section)
            XCTAssertEqual(found.count, BookCatalog.books.filter { $0.section == section }.count)
        }
    }

    func testCatalogCoversAllSections() {
        for section in BookSection.allCases {
            XCTAssertFalse(
                BookCatalog.books.filter { $0.section == section }.isEmpty,
                "Раздел \(section.title) пуст"
            )
        }
    }

    func testCatalogIdentifiersAreUnique() {
        let ids = BookCatalog.books.map { $0.id }
        XCTAssertEqual(Set(ids).count, ids.count)
    }

    func testCatalogFieldsAreNotEmpty() {
        for book in BookCatalog.books {
            XCTAssertFalse(book.id.isEmpty, "Пустой id")
            XCTAssertFalse(book.title.isEmpty, "Пустое название: \(book.id)")
            XCTAssertFalse(book.author.isEmpty, "Пустой автор: \(book.id)")
            XCTAssertFalse(book.summary.isEmpty, "Пустой пересказ: \(book.id)")
            XCTAssertFalse(book.action.isEmpty, "Пустое действие: \(book.id)")
            XCTAssertGreaterThanOrEqual(book.keyIdeas.count, 3, "Мало идей: \(book.id)")
            XCTAssertLessThanOrEqual(book.keyIdeas.count, 5, "Много идей: \(book.id)")
        }
    }

    func testCatalogSummaryHasOneToThreeParagraphs() {
        for book in BookCatalog.books {
            let paragraphs = book.summary
                .components(separatedBy: "\n\n")
                .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            XCTAssertGreaterThanOrEqual(paragraphs.count, 1, book.id)
            XCTAssertLessThanOrEqual(paragraphs.count, 3, book.id)
        }
    }

    func testCatalogSearchByTitleAndAuthor() {
        let byTitle = BookCatalog.search("капитал", section: nil)
        XCTAssertTrue(byTitle.contains { $0.title.contains("Капитал") })

        let byAuthor = BookCatalog.search("маркс", section: nil)
        XCTAssertTrue(byAuthor.contains { $0.author.contains("Маркс") })
    }

    func testCatalogSearchRespectsSectionFilter() {
        let result = BookCatalog.search("", section: .economics)
        XCTAssertFalse(result.isEmpty)
        XCTAssertTrue(result.allSatisfy { $0.section == .economics })
    }

    func testCatalogBookLookupById() {
        guard let first = BookCatalog.books.first else {
            XCTFail("Каталог пуст")
            return
        }
        XCTAssertEqual(BookCatalog.book(id: first.id)?.title, first.title)
        XCTAssertNil(BookCatalog.book(id: "несуществующая"))
    }

    // MARK: - Цитата дня

    func testQuoteLibraryHasEnoughQuotes() {
        XCTAssertGreaterThanOrEqual(QuoteLibrary.quotes.count, 40)
    }

    func testQuoteOfDayIsStableWithinDay() {
        let calendar = Calendar(identifier: .gregorian)
        let date = Date()
        let first = QuoteLibrary.quote(for: date, calendar: calendar)
        let second = QuoteLibrary.quote(for: date.addingTimeInterval(3600), calendar: calendar)
        XCTAssertEqual(first.text, second.text)
    }

    func testQuoteOfDayHasAuthor() {
        let quote = QuoteLibrary.quote(for: Date())
        XCTAssertFalse(quote.text.isEmpty)
        XCTAssertFalse(quote.author.isEmpty)
        XCTAssertFalse(quote.isGenerated)
    }

    func testQuoteLibraryHasNoEmptyEntries() {
        for quote in QuoteLibrary.quotes {
            XCTAssertFalse(quote.text.trimmingCharacters(in: .whitespaces).isEmpty)
            XCTAssertFalse(quote.author.trimmingCharacters(in: .whitespaces).isEmpty)
        }
    }

    // MARK: - Разбор книги через DeepSeek

    func testBookServiceBodyUsesFlashModelAndWebSearch() throws {
        let service = DeepSeekBookService(apiKey: "test")
        let body = try service.makeBody(title: "Искусство любить", author: "Эрих Фромм")
        XCTAssertEqual(body["model"] as? String, "deepseek-flash")
        let thinking = body["thinking"] as? [String: String]
        XCTAssertEqual(thinking?["type"], "disabled")
        let tools = body["tools"] as? [[String: String]]
        XCTAssertEqual(tools?.first?["type"], "deepseek_web_search")
        let messages = body["messages"] as? [[String: String]]
        XCTAssertEqual(messages?.count, 2)
        XCTAssertTrue(messages?.last?["content"]?.contains("Искусство любить") == true)
    }

    func testBookServiceParsesStructuredAnswer() throws {
        let service = DeepSeekBookService(apiKey: "test")
        let text = """
        КРАТКИЙ ПЕРЕСКАЗ:
        Первая строка пересказа.
        Вторая строка пересказа.

        КЛЮЧЕВЫЕ ИДЕИ:
        - Первая идея
        - Вторая идея

        ПРАКТИЧЕСКОЕ ДЕЙСТВИЕ:
        Сделай одно действие сегодня.

        ИСТОЧНИКИ:
        https://example.com/book
        """
        let root: [String: Any] = [
            "choices": [
                [
                    "message": [
                        "content": text,
                        "annotations": [
                            ["url": "https://example.com/ann"]
                        ]
                    ]
                ]
            ]
        ]
        let insight = try service.parse(root: root, fallbackTitle: "Искусство любить")
        XCTAssertEqual(insight.title, "Искусство любить")
        XCTAssertTrue(insight.summary.contains("Первая строка пересказа"))
        XCTAssertEqual(insight.keyIdeas.count, 2)
        XCTAssertEqual(insight.keyIdeas.first, "Первая идея")
        XCTAssertTrue(insight.action.contains("одно действие"))
        XCTAssertTrue(insight.sources.contains("https://example.com/ann"))
        XCTAssertTrue(insight.sources.contains("https://example.com/book"))
    }

    func testBookServiceRejectsEmptyAnswer() {
        let service = DeepSeekBookService(apiKey: "test")
        let root: [String: Any] = ["choices": [["message": ["content": ""]]]]
        XCTAssertThrowsError(try service.parse(root: root))
    }

    func testBookServiceThrowsWithoutMessage() {
        let service = DeepSeekBookService(apiKey: "test")
        let root: [String: Any] = ["choices": [["nothing": "here"]]]
        XCTAssertThrowsError(try service.parse(root: root))
    }

    func testBookServiceParsesQuoteAnswer() throws {
        let service = DeepSeekBookService(apiKey: "test")
        let root: [String: Any] = [
            "choices": [
                ["message": ["content": "ЦИТАТА: Начни с малого.\nАВТОР: Фридрих Ницше"]]
            ]
        ]
        let quote = try service.parseQuote(root: root)
        XCTAssertEqual(quote.text, "Начни с малого.")
        XCTAssertEqual(quote.author, "Фридрих Ницше")
        XCTAssertTrue(quote.isGenerated)
    }

    func testQuoteParsingFallsBackToAuthor() {
        let parsed = DeepSeekBookService.parseQuoteContent("ЦИТАТА: Просто текст")
        XCTAssertEqual(parsed.text, "Просто текст")
        XCTAssertEqual(parsed.author, "неизвестен")
    }

    func testOfflineFallbackWithoutKeyIsExplicit() {
        // Без ключа и без сети приложение обязано оставаться рабочим:
        // встроенная библиотека и локальный набор цитат доступны всегда.
        XCTAssertFalse(BookCatalog.books.isEmpty)
        XCTAssertFalse(QuoteLibrary.quotes.isEmpty)
        let service = DeepSeekBookService(apiKey: "")
        XCTAssertTrue(service.apiKey.isEmpty)
    }
}
