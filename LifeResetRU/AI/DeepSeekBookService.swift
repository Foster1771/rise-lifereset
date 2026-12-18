import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Разбор книги, полученный от DeepSeek.
struct BookInsight: Codable, Equatable {    // MARK: - Устойчивое к старым сохранениям декодирование
    /// Явные ключи кодирования: позволяют декодировать старые сохранения.
    enum CodingKeys: String, CodingKey {
        case title
        case summary
        case keyIdeas
        case action
        case sources
        case createdAt
    }

    /// Декодирование устойчиво к старым сохранениям:
    /// отсутствующие ключи берутся из значений по умолчанию.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        title = try container.decodeIfPresent(String.self, forKey: .title) ?? ""
        summary = try container.decodeIfPresent(String.self, forKey: .summary) ?? ""
        keyIdeas = try container.decodeIfPresent([String].self, forKey: .keyIdeas) ?? []
        action = try container.decodeIfPresent(String.self, forKey: .action) ?? ""
        sources = try container.decodeIfPresent([String].self, forKey: .sources) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    /// Прямая инициализация всеми полями (сохранена после
    /// добавления собственного декодирования).
    init(
        title: String = "",
        summary: String = "",
        keyIdeas: [String] = [],
        action: String = "",
        sources: [String] = [],
        createdAt: Date = Date()
    ) {
        self.title = title
        self.summary = summary
        self.keyIdeas = keyIdeas
        self.action = action
        self.sources = sources
        self.createdAt = createdAt
    }

    /// Название книги.
    var title: String = ""
    /// Краткий пересказ (1–3 абзаца).
    var summary: String = ""
    /// Ключевые идеи.
    var keyIdeas: [String] = []
    /// Практическое действие.
    var action: String = ""
    /// Ссылки на источники.
    var sources: [String] = []
    /// Дата получения.
    var createdAt: Date = Date()
}

/// Ошибки сервиса разбора книг.
enum BookAIError: Error, Equatable {
    case noKey
    case unauthorized
    case rateLimited
    case network(String)
    case badResponse(String)
    case disabled
}

/// Клиент DeepSeek для разбора произвольной книги.
///
/// Работает по тем же правилам, что и калькулятор калорий: сеть выключена
/// по умолчанию, запрос уходит только по явному действию пользователя,
/// ключ хранится в Keychain.
struct DeepSeekBookService {

    /// Endpoint (OpenAI-совместимый API).
    static let endpoint = URL(string: "https://api.deepseek.com/chat/completions")!

    /// Модель с веб-поиском.
    static let model = "deepseek-flash"

    /// Таймаут запроса, секунды.
    static let timeout: TimeInterval = 40

    /// Ключ API (хранится в Keychain).
    var apiKey: String

    /// Разбирает книгу по названию.
    func analyze(title: String, author: String = "") async throws -> BookInsight {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw BookAIError.badResponse("Введи название книги") }
        #if os(Linux)
        throw BookAIError.network("Сеть в этой сборке недоступна")
        #else
        guard !apiKey.isEmpty else { throw BookAIError.noKey }
        guard let url = URL(string: "\(Self.endpoint)") else { throw BookAIError.network("Некорректный адрес") }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body = try makeBody(title: trimmed, author: author)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw BookAIError.network(error.localizedDescription)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 401, 403:
            throw BookAIError.unauthorized
        case 429:
            throw BookAIError.rateLimited
        default:
            break
        }

        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BookAIError.badResponse("Не удалось разобрать ответ сервиса")
        }
        return try parse(root: root, fallbackTitle: trimmed)
        #endif
    }

    /// Тело запроса (проверяется в тестах без сети).
    func makeBody(title: String, author: String) throws -> [String: Any] {
        return [
            "model": Self.model,
            "thinking": ["type": "disabled"],
            "tools": [
                ["type": "deepseek_web_search", "name": "deepseek_web_search"]
            ],
            "messages": [
                ["role": "system", "content": "Ты редактор, который делает краткие выжимки книг. Отвечай по-русски, своими словами, без длинных цитат."],
                ["role": "user", "content": Self.prompt(title: title, author: author)]
            ]
        ]
    }

    /// Промпт для разбора книги.
    static func prompt(title: String, author: String) -> String {
        let authorLine = author.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : " (автор: \(author))"
        return """
        Сделай краткий разбор книги «\(title)»\(authorLine).

        Ответь строго в таком виде:
        КРАТКИЙ ПЕРЕСКАЗ:
        <1–3 абзаца своими словами>
        КЛЮЧЕВЫЕ ИДЕИ:
        - <идея>
        - <идея>
        - <идея>
        ПРАКТИЧЕСКОЕ ДЕЙСТВИЕ:
        <одно конкретное действие>

        Если можешь — найди через веб-поиск актуальные источники о книге и добавь их в конце отдельной строкой:
        ИСТОЧНИКИ:
        <URL>
        """
    }

    /// Разбор ответа API: content + annotations + server_tool_calls.
    func parse(root: [String: Any], fallbackTitle: String = "") throws -> BookInsight {
        guard let choices = root["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any] else {
            throw BookAIError.badResponse("В ответе нет сообщения")
        }

        var text = ""
        if let content = message["content"] as? String {
            text = content
        } else if let content = message["content"] as? [[String: Any]] {
            text = content.compactMap { $0["text"] as? String }.joined(separator: "\n")
        }

        var sources: [String] = []
        if let annotations = message["annotations"] as? [[String: Any]] {
            for annotation in annotations {
                if let url = annotation["url"] as? String, !url.isEmpty {
                    sources.append(url)
                }
            }
        }
        if let toolCalls = message["server_tool_calls"] as? [[String: Any]] {
            for call in toolCalls {
                if let action = call["action"] as? [String: Any],
                   let items = action["sources"] as? [[String: Any]] {
                    for item in items {
                        if let url = item["url"] as? String, !url.isEmpty {
                            sources.append(url)
                        }
                    }
                }
            }
        }

        guard !text.isEmpty else {
            throw BookAIError.badResponse("Пустой ответ сервиса")
        }

        let parsed = Self.parseContent(text)
        var insight = BookInsight()
        insight.title = fallbackTitle
        insight.summary = parsed.summary
        insight.keyIdeas = parsed.keyIdeas
        insight.action = parsed.action
        insight.sources = unique(sources + parsed.sources)
        return insight
    }

    /// Разбор текста ответа на разделы (пересказ, идеи, действие).
    static func parseContent(_ text: String) -> (summary: String, keyIdeas: [String], action: String, sources: [String]) {
        let lines = text.components(separatedBy: .newlines)
        var summaryLines: [String] = []
        var ideas: [String] = []
        var action = ""
        var sources: [String] = []
        var current = "summary"

        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            let upper = line.uppercased()
            if upper.hasPrefix("КРАТКИЙ ПЕРЕСКАЗ") || upper.hasPrefix("ПЕРЕСКАЗ") {
                current = "summary"
                continue
            }
            if upper.hasPrefix("КЛЮЧЕВЫЕ ИДЕИ") || upper.hasPrefix("ИДЕИ") {
                current = "ideas"
                continue
            }
            if upper.hasPrefix("ПРАКТИЧЕСКОЕ ДЕЙСТВИЕ") || upper.hasPrefix("ДЕЙСТВИЕ") {
                current = "action"
                continue
            }
            if upper.hasPrefix("ИСТОЧНИКИ") || upper.hasPrefix("ИСТОЧНИК") || upper.hasPrefix("ИСТОЧНИКИ:") {
                current = "sources"
                continue
            }
            if line.isEmpty { continue }

            switch current {
            case "summary":
                summaryLines.append(line)
            case "ideas":
                var item = line
                if item.hasPrefix("-") || item.hasPrefix("•") || item.hasPrefix("–") {
                    item = String(item.dropFirst()).trimmingCharacters(in: .whitespaces)
                }
                if !item.isEmpty { ideas.append(item) }
            case "action":
                if action.isEmpty {
                    action = line
                } else {
                    action += " " + line
                }
            case "sources":
                let found = extractURLs(from: line)
                sources.append(contentsOf: found)
            default:
                break
            }
        }

        let summary = summaryLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        return (summary, ideas, action, sources)
    }

    /// Запрашивает у провайдера мотивационную цитату на русском.
    func quote(topic: String = "") async throws -> DailyQuote {
        #if os(Linux)
        throw BookAIError.network("Сеть в этой сборке недоступна")
        #else
        guard !apiKey.isEmpty else { throw BookAIError.noKey }
        guard let url = URL(string: "\(Self.endpoint)") else { throw BookAIError.network("Некорректный адрес") }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": Self.model,
            "thinking": ["type": "disabled"],
            "messages": [
                ["role": "system", "content": "Ты философ-коуч. Отвечай по-русски, коротко и без воды."],
                ["role": "user", "content": Self.quotePrompt(topic: topic)]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw BookAIError.network(error.localizedDescription)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 401, 403:
            throw BookAIError.unauthorized
        case 429:
            throw BookAIError.rateLimited
        default:
            break
        }

        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw BookAIError.badResponse("Не удалось разобрать ответ сервиса")
        }
        return try parseQuote(root: root)
        #endif
    }

    /// Промпт для цитаты дня.
    static func quotePrompt(topic: String) -> String {
        let theme = topic.trimmingCharacters(in: .whitespacesAndNewlines)
        let themeLine = theme.isEmpty ? "" : " на тему «\(theme)»"
        return """
        Придумай одну мотивационную цитату\(themeLine) на русском языке.
        Ответь строго в таком виде:
        ЦИТАТА: <текст цитаты>
        АВТОР: <автор или «неизвестен»>
        Не используй длинные цитаты из книг, напиши оригинальную формулировку.
        """
    }

    /// Разбор ответа с цитатой.
    func parseQuote(root: [String: Any]) throws -> DailyQuote {
        guard let choices = root["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any] else {
            throw BookAIError.badResponse("В ответе нет сообщения")
        }
        var text = ""
        if let content = message["content"] as? String {
            text = content
        } else if let content = message["content"] as? [[String: Any]] {
            text = content.compactMap { $0["text"] as? String }.joined(separator: "\n")
        }
        let parsed = Self.parseQuoteContent(text)
        guard !parsed.text.isEmpty else {
            throw BookAIError.badResponse("Пустой ответ сервиса")
        }
        var quote = DailyQuote()
        quote.text = parsed.text
        quote.author = parsed.author
        quote.isGenerated = true
        quote.createdAt = Date()
        return quote
    }

    /// Разбор текста вида «ЦИТАТА: … / АВТОР: …».
    static func parseQuoteContent(_ text: String) -> (text: String, author: String) {
        var quoteText = ""
        var author = ""
        for raw in text.components(separatedBy: .newlines) {
            let line = raw.trimmingCharacters(in: .whitespaces)
            let upper = line.uppercased()
            if upper.hasPrefix("ЦИТАТА") {
                let raw = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                let value = raw.hasPrefix(":") ? String(raw.dropFirst()).trimmingCharacters(in: .whitespaces) : String(raw)
                if !value.isEmpty { quoteText = value }
            } else if upper.hasPrefix("АВТОР") {
                let raw = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                let value = raw.hasPrefix(":") ? String(raw.dropFirst()).trimmingCharacters(in: .whitespaces) : String(raw)
                if !value.isEmpty { author = value }
            } else if quoteText.isEmpty && !line.isEmpty && !upper.hasPrefix("ЦИТАТА") && !upper.hasPrefix("АВТОР") {
                quoteText = line
            }
        }
        if author.isEmpty { author = "неизвестен" }
        return (quoteText, author)
    }

    /// Извлекает URL из строки.
    static func extractURLs(from text: String) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: "https?://\\S+") else { return [] }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.matches(in: text, options: [], range: range).compactMap { match -> String? in
            guard let swiftRange = Range(match.range, in: text) else { return nil }
            return String(text[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }

    private func unique(_ items: [String]) -> [String] {
        var result: [String] = []
        for item in items where !result.contains(item) && !item.isEmpty {
            result.append(item)
        }
        return result
    }
}
