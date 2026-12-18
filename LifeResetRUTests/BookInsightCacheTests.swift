import XCTest
#if canImport(RiseCore)
@testable import RiseCore
#else
@testable import LifeResetRU
#endif

/// Тесты чистого кэша разборов книг (общий код для приложения и пакета RiseCore).
final class BookInsightCacheTests: XCTestCase {

    private func insight(_ title: String) -> BookInsight {
        BookInsight(
            title: title,
            summary: "Пересказ",
            keyIdeas: ["Идея"],
            action: "Действие",
            sources: [],
            createdAt: Date()
        )
    }

    func testKeyIsNormalized() {
        XCTAssertEqual(BookInsightCache.key(for: "  Война и мир  "), "война и мир")
    }

    func testLookupIsCaseInsensitive() {
        var cache = BookInsightCache()
        cache.insert(insight("Война и мир"))
        XCTAssertNotNil(cache.insight(for: "ВОЙНА И МИР"))
        XCTAssertNotNil(cache.insight(for: " война и мир "))
        XCTAssertNil(cache.insight(for: "Анна Каренина"))
    }

    func testInsertReplacesSameTitle() {
        var cache = BookInsightCache()
        cache.insert(insight("Война и мир"))
        cache.insert(insight("война и МИР"))
        XCTAssertEqual(cache.entries.count, 1)
    }

    func testCacheIsLimitedToFiftyEntries() {
        var cache = BookInsightCache()
        for index in 0..<60 {
            cache.insert(insight("Книга \(index)"))
        }
        XCTAssertEqual(cache.entries.count, 50)
        XCTAssertEqual(cache.entries.first?.title, "Книга 10")
    }
}
