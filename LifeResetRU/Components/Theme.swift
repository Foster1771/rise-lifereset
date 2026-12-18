import SwiftUI
import UIKit

/// Фирменная палитра: почти чёрный фон, оранжевый акцент.
enum Theme {

    /// Оранжевый акцент (#FF7A1A).
    static let accent = Color(red: 1.0, green: 0.478, blue: 0.102)
    /// Светлый оттенок акцента (#FF9F45).
    static let accentSoft = Color(red: 1.0, green: 0.624, blue: 0.271)

    /// Фон экрана (тёмный / светлый).
    static let background = Color.appBackground
    /// Фон карточки.
    static let surface = Color.appSurface
    /// Фон вложенного элемента.
    static let surfaceAlt = Color.appSurfaceAlt
    /// Граница карточки.
    static let border = Color.appBorder
    /// Основной текст.
    static let textPrimary = Color.appTextPrimary
    /// Вторичный текст.
    static let textSecondary = Color.appTextSecondary

    /// Скругление для карточек.
    static let cornerRadius: CGFloat = 18
    /// Скругление для кнопок.
    static let buttonRadius: CGFloat = 14
}

extension Color {
    /// Динамический фон приложения.
    static let appBackground = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.055, green: 0.055, blue: 0.063, alpha: 1)
            : UIColor(red: 0.965, green: 0.965, blue: 0.973, alpha: 1)
    })

    /// Динамический фон карточки.
    static let appSurface = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.106, green: 0.106, blue: 0.122, alpha: 1)
            : UIColor.white
    })

    /// Динамический фон вложенного элемента.
    static let appSurfaceAlt = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.161, green: 0.161, blue: 0.180, alpha: 1)
            : UIColor(red: 0.925, green: 0.925, blue: 0.937, alpha: 1)
    })

    /// Динамическая граница.
    static let appBorder = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(red: 0.22, green: 0.22, blue: 0.25, alpha: 1)
            : UIColor(red: 0.87, green: 0.87, blue: 0.89, alpha: 1)
    })

    /// Динамический основной текст.
    static let appTextPrimary = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.96, alpha: 1)
            : UIColor(white: 0.09, alpha: 1)
    })

    /// Динамический вторичный текст.
    static let appTextSecondary = Color(uiColor: UIColor { trait in
        trait.userInterfaceStyle == .dark
            ? UIColor(white: 0.62, alpha: 1)
            : UIColor(white: 0.38, alpha: 1)
    })
}

/// Общий модификатор оформления экрана.
struct ScreenBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Theme.background.ignoresSafeArea())
            .tint(Theme.accent)
    }
}

extension View {
    /// Единый фон для всех экранов.
    func screenBackground() -> some View {
        modifier(ScreenBackground())
    }

    /// Отключает неявные анимации в экономичном режиме.
    ///
    /// На старых iPhone любая анимация вызывает перерисовку всего экрана,
    /// поэтому в экономном режиме транзакции без анимации.
    func economySafeAnimation() -> some View {
        modifier(EconomySafeAnimation())
    }
}

/// Модификатор, снимающий анимации в экономичном режиме.
struct EconomySafeAnimation: ViewModifier {
    func body(content: Content) -> some View {
        content.transaction { transaction in
            if !AppPerformance.shared.animationsEnabled {
                transaction.animation = nil
            }
        }
    }
}
