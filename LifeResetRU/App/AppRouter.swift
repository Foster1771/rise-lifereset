import SwiftUI

/// Маршруты навигации внутри приложения.
enum AppRoute: Hashable {
    case tool(ToolKind)
    case settings
    case analytics
    case profile
    case week
}

/// Перечисление мини-инструментов.
enum ToolKind: String, CaseIterable, Identifiable {
    case focus
    case meditation
    case calories
    case books
    case blocker

    var id: String { rawValue }

    var title: String {
        switch self {
        case .focus: return "Таймер фокуса"
        case .meditation: return "Медитация"
        case .calories: return "Счётчик калорий"
        case .books: return "Мои заметки"
        case .blocker: return "Блокировщик экрана"
        }
    }

    var icon: String {
        switch self {
        case .focus: return "timer"
        case .meditation: return "figure.mind.and.body"
        case .calories: return "flame.fill"
        case .books: return "books.vertical.fill"
        case .blocker: return "iphone.slash"
        }
    }

    var subtitle: String {
        switch self {
        case .focus: return "25/5 помодоро и опыт за каждую сессию"
        case .meditation: return "Дыхание 4-7-8 и счётчик циклов"
        case .calories: return "Бюджет дня по формуле Миффлина — Сан Жеора"
        case .books: return "Заметки о книгах и переход к библиотеке"
        case .blocker: return "Мягкий таймер без системной блокировки"
        }
    }
}

/// Помощник навигации: быстрый переход к разделам.
struct AppRouter {
    /// Разделы быстрого доступа с главного экрана.
    static let quickLinks: [(title: String, icon: String, route: AppRoute)] = [
        ("Недельная доска", "calendar", .week),
        ("Таймер фокуса", "timer", .tool(.focus)),
        ("Дневник", "book.closed.fill", .profile),
        ("Настройки", "gearshape.fill", .settings)
    ]
}
