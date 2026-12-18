import Foundation
import Observation

/// Глобальные переключатели производительности оформления.
///
/// «Экономичный режим» нужен для слабых Mac (сборка) и старых iPhone:
/// он отключает анимации и тени, упрощает градиенты, реже обновляет виджет
/// и снижает частоту напоминаний. Значение хранится в настройках
/// (`AppSettings.economyMode`), а здесь живёт его «быстрая» копия,
/// чтобы компоненты оформления не тянули весь Store.
@Observable
final class AppPerformance {

    /// Общий экземпляр.
    static let shared = AppPerformance()

    /// Режим экономии включён.
    var economyMode: Bool = false

    /// Анимации разрешены.
    var animationsEnabled: Bool { !economyMode }

    /// Тени и мягкие переходы разрешены.
    var shadowsEnabled: Bool { !economyMode }

    /// Градиенты разрешены (в экономном режиме — плоская заливка).
    var gradientsEnabled: Bool { !economyMode }

    /// Применяет режим экономии.
    func setEconomyMode(_ enabled: Bool) {
        economyMode = enabled
    }
}
