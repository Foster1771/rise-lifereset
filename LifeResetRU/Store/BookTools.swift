import Foundation

/// Расширение Store: работа с библиотекой книг, конспектами и цитатой дня.
extension Store {

    // MARK: - Встроенная библиотека

    /// Книги каталога (поиск по названию и автору, фильтр по разделу).
    func catalogBooks(query: String, section: BookSection?) -> [BookSummary] {
        BookCatalog.search(query, section: section)
    }

    /// Добавляет книгу из библиотеки в «Мои заметки» и начисляет 30 опыта.
    @discardableResult
    func addLibraryBook(_ book: BookSummary) -> BookNote {
        var note = BookNote()
        note.title = book.title
        note.author = book.author
        note.notes = book.action
        note.status = .reading
        note.xpAwarded = 30
        toolState.books.insert(note, at: 0)
        gameState.xp += 30
        GameEngine.refreshLevel(&gameState)
        save()
        return note
    }

    // MARK: - Разбор книг через DeepSeek

    /// Кэшированный разбор книги (если такой запрос уже выполнялся).
    func cachedBookInsight(for title: String) -> BookInsight? {
        BookInsightCache(entries: bookInsightCache).insight(for: title)
    }

    /// Сохраняет разбор книги в кэш.
    func cacheBookInsight(_ insight: BookInsight) {
        var cache = BookInsightCache(entries: bookInsightCache)
        cache.insert(insight)
        bookInsightCache = cache.entries
    }

    /// Запрашивает разбор книги у DeepSeek (только при включённой сети и ключе).
    func requestBookInsight(title: String, author: String = "") async throws -> BookInsight {
        guard aiSettings.networkEnabled else { throw BookAIError.disabled }
        guard let key = KeychainStore.get(KeychainStore.deepSeekKeyItem), !key.isEmpty else {
            throw BookAIError.noKey
        }
        let service = DeepSeekBookService(apiKey: key)
        let insight = try await service.analyze(title: title, author: author)
        cacheBookInsight(insight)
        return insight
    }

    // MARK: - Цитата дня

    /// Цитата дня: встроенный набор, либо сгенерированная провайдером.
    func quoteOfDay(for date: Date = Date()) -> DailyQuote {
        dailyQuote ?? QuoteLibrary.quote(for: date)
    }

    /// Запрашивает у DeepSeek мотивационную цитату на русском.
    func requestDailyQuote(topic: String = "") async throws -> DailyQuote {
        guard aiSettings.networkEnabled else { throw BookAIError.disabled }
        guard let key = KeychainStore.get(KeychainStore.deepSeekKeyItem), !key.isEmpty else {
            throw BookAIError.noKey
        }
        let service = DeepSeekBookService(apiKey: key)
        let quote = try await service.quote(topic: topic)
        dailyQuote = quote
        return quote
    }
}
