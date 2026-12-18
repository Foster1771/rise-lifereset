import Foundation

/// Результат разбора отчёта Alarmy.
struct AlarmyParseResult: Equatable, Sendable {
    /// Длительности стадий в минутах.
    var stages: [SleepStage: Double] = [:]
    /// Оценка качества сна из отчёта (если была).
    var qualityScore: Int? = nil
    /// Общая длительность сна в минутах (если была отдельной строкой).
    var totalSleepMinutes: Double? = nil
    /// Строки, которые удалось распознать.
    var recognizedLines: [String] = []
    /// Строки, которые не удалось распознать (игнорируются).
    var unrecognizedLines: [String] = []
    /// Строки на русском языке: формат отчёта Alarmy англоязычный,
    /// поэтому такие строки отбрасываются с понятным объяснением.
    var unsupportedLanguageLines: [String] = []

    /// Есть ли строки на неподдерживаемом языке.
    var hasUnsupportedLanguage: Bool { !unsupportedLanguageLines.isEmpty }

    /// Есть ли хоть какие-то данные.
    var hasData: Bool {
        !stages.isEmpty || qualityScore != nil || totalSleepMinutes != nil
    }

    /// Итоговая длительность сна в часах.
    var sleepHours: Double {
        let asleep = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
        if asleep > 0 { return asleep / 60 }
        return (totalSleepMinutes ?? 0) / 60
    }
}

/// Что распознано в отдельной строке отчёта.
enum AlarmyLineKind: Equatable {
    case stage(SleepStage)
    case total
    case none
}

/// Разбор текстового отчёта Alarmy.
///
/// У Alarmy нет публичного API, поэтому отчёт вставляется из буфера обмена.
/// Парсер устойчив к неизвестным форматам: непонятные строки игнорируются.
enum AlarmyReportParser {

    /// Разбирает многострочный текст отчёта.
    static func parse(_ text: String) -> AlarmyParseResult {
        var result = AlarmyParseResult()
        let lines = text.components(separatedBy: .newlines)
        for rawLine in lines {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            let lower = line.lowercased()

            // Отчёт Alarmy англоязычный: русские строки отбрасываем явно.
            if line.unicodeScalars.contains(where: { $0.value >= 0x0400 && $0.value <= 0x04FF }) {
                result.unsupportedLanguageLines.append(line)
                continue
            }

            // Оценка качества: «Sleep Quality Score 82».
            if lower.contains("score") || lower.contains("quality") {
                if let number = firstNumber(in: line) {
                    result.qualityScore = Int(number.rounded())
                    result.recognizedLines.append(line)
                    continue
                }
                result.unrecognizedLines.append(line)
                continue
            }

            let stage = stage(for: lower)
            let minutes = durationMinutes(in: line)

            switch stage {
            case .none:
                result.unrecognizedLines.append(line)
            case .total:
                if minutes > 0 {
                    result.totalSleepMinutes = minutes
                    result.recognizedLines.append(line)
                } else {
                    result.unrecognizedLines.append(line)
                }
            case .stage(let value):
                if minutes > 0 {
                    result.stages[value, default: 0] += minutes
                    result.recognizedLines.append(line)
                } else {
                    result.unrecognizedLines.append(line)
                }
            }
        }
        return result
    }

    /// Определяет стадию сна по строке.
    static func stage(for lowerLine: String) -> AlarmyLineKind {
        if lowerLine.contains("awake") { return .stage(.awake) }
        if lowerLine.contains("deep") { return .stage(.deep) }
        if lowerLine.contains("rem") { return .stage(.rem) }
        if lowerLine.contains("light") || lowerLine.contains("core") { return .stage(.core) }
        if lowerLine.contains("sleep") || lowerLine.contains("asleep") { return .total }
        return .none
    }

    /// Разбирает длительность вида «1h 20m» в минуты.
    static func durationMinutes(in text: String) -> Double {
        var minutes = 0.0
        var number = ""
        for character in text.lowercased() {
            if character.isNumber {
                number.append(character)
                continue
            }
            guard let value = Double(number) else {
                number = ""
                continue
            }
            switch character {
            case "h":
                minutes += value * 60
                number = ""
            case "m":
                minutes += value
                number = ""
            case "s":
                minutes += value / 60
                number = ""
            default:
                number = ""
            }
        }
        return minutes
    }

    /// Первое число в строке.
    static func firstNumber(in text: String) -> Double? {
        var number = ""
        var found: Double?
        for character in text {
            if character.isNumber {
                number.append(character)
            } else if !number.isEmpty {
                found = Double(number)
                break
            }
        }
        if found == nil, !number.isEmpty {
            found = Double(number)
        }
        return found
    }
}
