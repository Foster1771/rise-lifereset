import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Ответ внешнего провайдера по калориям.
struct CalorieAnswer: Equatable {
    var calories: Double
    /// Пояснение: формула, MET, обоснование.
    var explanation: String = ""
    /// Использованное значение MET (если провайдер его назвал).
    var metValue: Double? = nil
    /// Ссылки на источники.
    var sources: [String] = []
    /// Провайдер, который дал ответ.
    var source: CalorieSource = .metLocal
    /// Ответ взят из локального кэша.
    var fromCache: Bool = false
    /// Дата получения ответа.
    var createdAt: Date = Date()
}

/// Ошибки сетевого расчёта.
enum AICalorieError: Error, Equatable {
    case noKey
    case unauthorized
    case rateLimited
    case network(String)
    case badResponse(String)
    case disabled
}

/// Клиент DeepSeek с встроенным веб-поиском.
///
/// Запросы уходят только по явному действию пользователя и только после
/// включения сети в настройках. В запрос уходят лишь параметры тела и
/// параметры тренировки — без имени, email и истории.
struct DeepSeekCalorieService {

    /// Endpoint (OpenAI-совместимый API).
    static let endpoint = URL(string: "https://api.deepseek.com/chat/completions")!

    /// Модель с веб-поиском.
    static let model = "deepseek-flash"

    /// Таймаут запроса, секунды.
    static let timeout: TimeInterval = 40

    /// Ключ API (хранится в Keychain).
    var apiKey: String

    /// Выполнить запрос.
    ///
    /// Сетевая часть недоступна в Linux-сборке пакета RiseCore (там нет
    /// URLSession), поэтому запрос помечен условием платформы.
    func calculate(query: CalorieQuery) async throws -> CalorieAnswer {
        #if os(Linux)
        throw AICalorieError.network("Сеть в этой сборке недоступна")
        #else
        guard !apiKey.isEmpty else { throw AICalorieError.noKey }
        guard let url = URL(string: "\(Self.endpoint)") else { throw AICalorieError.network("Некорректный адрес") }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = Self.timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body = try makeBody(query: query)
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError {
            throw AICalorieError.network(error.localizedDescription)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 401, 403:
            throw AICalorieError.unauthorized
        case 429:
            throw AICalorieError.rateLimited
        default:
            break
        }

        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw AICalorieError.badResponse("Не удалось разобрать ответ сервиса")
        }
        return try parse(root: root)
        #endif
    }

    /// Тело запроса (можно проверить в тестах без сети).
    func makeBody(query: CalorieQuery) throws -> [String: Any] {
        let prompt = Self.prompt(for: query)
        return [
            "model": Self.model,
            "thinking": ["type": "disabled"],
            "tools": [
                ["type": "deepseek_web_search", "name": "deepseek_web_search"]
            ],
            "messages": [
                ["role": "system", "content": "Ты помощник по фитнесу и питанию. Отвечай кратко и по-русски."],
                ["role": "user", "content": prompt]
            ]
        ]
    }

    /// Промпт с параметрами тела и тренировки.
    static func prompt(for query: CalorieQuery) -> String {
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
        Посчитай, сколько килокалорий сожжено за тренировку.

        Упражнение: \(query.exercise)
        Длительность: \(Int(query.minutes)) минут
        Интенсивность: \(intensityText)
        Пол: \(sexText)
        Возраст: \(query.age) лет
        Рост: \(Int(query.heightCm)) см
        Вес: \(Int(query.weightKg)) кг

        Ответь строго в таком виде, в первой строке число калорий:
        калорий: <число>
        Далее кратко: использованное значение MET, формула расчёта и ссылка на источник MET. \
        Если можешь — найди через веб-поиск актуальные источники и укажи их URL.
        """
    }

    /// Разбор ответа API: content + annotations + server_tool_calls.
    func parse(root: [String: Any]) throws -> CalorieAnswer {
        guard let choices = root["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any] else {
            throw AICalorieError.badResponse("В ответе нет сообщения")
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

        guard let calories = Self.extractCalories(from: text) else {
            throw AICalorieError.badResponse("В ответе нет числа калорий")
        }

        var met: Double? = nil
        if let range = text.range(of: "MET", options: .caseInsensitive) {
            let tail = text[range.lowerBound...].prefix(24)
            met = Self.extractNumber(from: String(tail))
        }

        return CalorieAnswer(
            calories: calories,
            explanation: text,
            metValue: met,
            sources: unique(sources),
            source: .deepSeek,
            fromCache: false,
            createdAt: Date()
        )
    }

    /// Ищет «калорий: 123» или первое число в тексте.
    static func extractCalories(from text: String) -> Double? {
        if let range = text.range(of: "калорий", options: .caseInsensitive) {
            let tail = text[range.upperBound...]
            if let number = extractNumber(from: String(tail)) { return number }
        }
        if let range = text.range(of: "kcal", options: .caseInsensitive) {
            let tail = text[range.upperBound...]
            if let number = extractNumber(from: String(tail)) { return number }
        }
        return extractNumber(from: text)
    }

    /// Первое число в строке.
    static func extractNumber(from text: String) -> Double? {
        var digits = ""
        var found: Double?
        for character in text {
            if character.isNumber {
                digits.append(character)
            } else if !digits.isEmpty {
                if let value = Double(digits) {
                    found = value
                }
                break
            }
        }
        if found == nil, !digits.isEmpty {
            found = Double(digits)
        }
        return found
    }

    private func unique(_ items: [String]) -> [String] {
        var result: [String] = []
        for item in items where !result.contains(item) {
            result.append(item)
        }
        return result
    }
}
