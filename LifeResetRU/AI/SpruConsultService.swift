import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Вариант связи со Spru.
enum SpruConsultMode: String, Codable, CaseIterable, Identifiable, Hashable {
    /// Открыть Telegram с готовым вопросом, ответ скопировать вручную.
    case deepLink
    /// Свой Telegram-бот: sendMessage + getUpdates.
    case ownBot

    var id: String { rawValue }

    var title: String {
        switch self {
        case .deepLink: return "Через Telegram (вручную)"
        case .ownBot: return "Свой бот (автоматически)"
        }
    }
}

/// Ответ, полученный от Spru или бота.
struct SpruConsultAnswer: Equatable {
    var calories: Double
    var explanation: String = ""
    var sources: [String] = []
    var raw: String = ""
}

/// Ошибки связи со Spru.
enum SpruConsultError: Error, Equatable {
    case disabled
    case noBotToken
    case noChatId
    case network(String)
    case badAnswer(String)
    case webhookConflict
}

/// Связь со Spru через Telegram.
///
/// У Telegram нет публичного API для чтения переписки, а deep link ботов
/// не умеют передавать текст — только `start=` с base64url (до 64 символов).
/// Поэтому два варианта:
/// - A (по умолчанию): открыть Telegram с готовым вопросом, ответ копируется вручную.
/// - B (выключен): свой бот — `sendMessage` + `getUpdates` (long polling).
final class SpruConsultService {

    /// Домен Telegram-бота Spru.
    static let spruDomain = "spru"

    /// Формат ответа бота (фиксируем в README).
    static let answerFormat = "калорий: <число>\nисточник: <url>"

    /// Токен своего бота (Keychain). nil — вариант B выключен.
    var botToken: String?

    /// chat_id для варианта B.
    var chatId: String?

    /// Включён ли вариант B (по умолчанию выключен).
    var ownBotEnabled: Bool = false

    /// Заголовок вопроса.
    func questionText(for query: CalorieQuery) -> String {
        let sexText: String
        switch query.sex {
        case .male: sexText = "мужской"
        case .female: sexText = "женский"
        case .other: sexText = "другой"
        case .preferNotToSay: sexText = "не указан"
        }
        let intensityText: String
        switch query.intensity {
        case .light: intensityText = "лёгкая"
        case .moderate: intensityText = "средняя"
        case .vigorous: intensityText = "высокая"
        }
        return """
        Сколько ккал сожжено за тренировку?
        Упражнение: \(query.exercise)
        Минуты: \(Int(query.minutes))
        Интенсивность: \(intensityText)
        Пол: \(sexText), возраст: \(query.age), рост: \(Int(query.heightCm)) см, вес: \(Int(query.weightKg)) кг
        Ответь в формате: калорий: <число> и (если есть) источник: <url>
        """
    }

    // MARK: - Вариант A: deep link

    /// Короткий payload (base64url) для `tg://resolve`.
    ///
    /// Telegram принимает не более 64 символов, поэтому в payload кладём
    /// только ключевые поля; если и они не влезают — сокращаем.
    func deepLinkPayload(for query: CalorieQuery) -> String {
        let short = "\(query.exercise)|\(Int(query.minutes))|\(query.intensity.rawValue)|\(Int(query.weightKg))|\(query.age)"
        var encoded = base64URL(short)
        if encoded.count > 64 {
            let minimal = "\(query.exercise)|\(Int(query.minutes))"
            encoded = base64URL(minimal)
        }
        if encoded.count > 64 {
            encoded = String(encoded.prefix(64))
        }
        return encoded
    }

    /// Ссылка на Telegram.
    func deepLinkURL(for query: CalorieQuery) -> URL? {
        var components = URLComponents()
        components.scheme = "tg"
        components.host = "resolve"
        components.queryItems = [
            URLQueryItem(name: "domain", value: Self.spruDomain),
            URLQueryItem(name: "start", value: deepLinkPayload(for: query))
        ]
        return components.url
    }

    /// Кодирование base64url без padding.
    func base64URL(_ text: String) -> String {
        let data = Data(text.utf8)
        var encoded = data.base64EncodedString()
        encoded = encoded.replacingOccurrences(of: "+", with: "-")
        encoded = encoded.replacingOccurrences(of: "/", with: "_")
        encoded = encoded.replacingOccurrences(of: "=", with: "")
        return encoded
    }

    // MARK: - Вариант B: свой бот

    /// Отправляет вопрос боту (вариант B).
    func sendToBot(question: String) async throws {
        #if os(Linux)
        throw SpruConsultError.network("Сеть в этой сборке недоступна")
        #else
        guard ownBotEnabled else { throw SpruConsultError.disabled }
        guard let token = botToken, !token.isEmpty else { throw SpruConsultError.noBotToken }
        guard let chatId, !chatId.isEmpty else { throw SpruConsultError.noChatId }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.telegram.org"
        components.path = "/bot\(token)/sendMessage"
        components.queryItems = [
            URLQueryItem(name: "chat_id", value: chatId),
            URLQueryItem(name: "text", value: question)
        ]
        guard let url = components.url else { throw SpruConsultError.network("Некорректный адрес") }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        let data: Data
        do {
            data = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw SpruConsultError.network(error.localizedDescription)
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SpruConsultError.network("Не удалось разобрать ответ Telegram")
        }
        if let description = root["description"] as? String,
           description.lowercased().contains("webhook") {
            throw SpruConsultError.webhookConflict
        }
        guard root["ok"] as? Bool == true else {
            let description = (root["description"] as? String) ?? "Ошибка Telegram"
            throw SpruConsultError.network(description)
        }
        #endif
    }

    /// Забирает ответ бота через getUpdates (long polling).
    ///
    /// Важно: getUpdates не работает, если у бота настроен вебхук —
    /// тогда нужно сначала вызвать deleteWebhook.
    func fetchBotAnswer(offset: Int?) async throws -> SpruConsultAnswer {
        #if os(Linux)
        throw SpruConsultError.network("Сеть в этой сборке недоступна")
        #else
        guard ownBotEnabled else { throw SpruConsultError.disabled }
        guard let token = botToken, !token.isEmpty else { throw SpruConsultError.noBotToken }

        var components = URLComponents()
        components.scheme = "https"
        components.host = "api.telegram.org"
        components.path = "/bot\(token)/getUpdates"
        var items = [URLQueryItem(name: "timeout", value: "30")]
        if let offset { items.append(URLQueryItem(name: "offset", value: String(offset))) }
        components.queryItems = items
        guard let url = components.url else { throw SpruConsultError.network("Некорректный адрес") }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = 60
        let data: Data
        do {
            data = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw SpruConsultError.network(error.localizedDescription)
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw SpruConsultError.network("Не удалось разобрать ответ Telegram")
        }
        if let description = root["description"] as? String,
           description.lowercased().contains("webhook") {
            throw SpruConsultError.webhookConflict
        }
        guard let updates = root["result"] as? [[String: Any]] else {
            throw SpruConsultError.badAnswer("Бот не ответил")
        }
        guard let last = updates.last,
              let message = last["message"] as? [String: Any],
              let text = message["text"] as? String else {
            throw SpruConsultError.badAnswer("Бот не ответил")
        }
        return try Self.parseAnswer(text)
        #endif
    }

    // MARK: - Разбор ответа

    /// Разбирает ответ бота: «калорий: 320» и «источник: https://…».
    static func parseAnswer(_ text: String) throws -> SpruConsultAnswer {
        guard let calorieRange = text.range(of: "калорий", options: .caseInsensitive) else {
            throw SpruConsultError.badAnswer("В ответе нет строки «калорий: <число>»")
        }
        let tail = text[calorieRange.upperBound...]
        guard let number = firstNumber(in: String(tail)) else {
            throw SpruConsultError.badAnswer("В ответе нет числа калорий")
        }

        var sources: [String] = []
        for line in text.components(separatedBy: .newlines) {
            let lineLower = line.lowercased()
            if lineLower.contains("источник") || lineLower.contains("source") {
                if let url = firstURL(in: line) {
                    sources.append(url)
                }
            }
        }

        return SpruConsultAnswer(calories: number, explanation: text, sources: sources, raw: text)
    }

    /// Первое число в строке.
    static func firstNumber(in text: String) -> Double? {
        var digits = ""
        var found: Double?
        for character in text {
            if character.isNumber {
                digits.append(character)
            } else if !digits.isEmpty {
                found = Double(digits)
                break
            }
        }
        if found == nil, !digits.isEmpty {
            found = Double(digits)
        }
        return found
    }

    /// Первая ссылка в строке.
    static func firstURL(in text: String) -> String? {
        guard let detector = try? NSRegularExpression(pattern: "https?://\\S+") else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = detector.firstMatch(in: text, range: range) else { return nil }
        guard let swiftRange = Range(match.range, in: text) else { return nil }
        return String(text[swiftRange]).trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
