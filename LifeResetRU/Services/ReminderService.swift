import Foundation
import UserNotifications

/// Локальные напоминания о начале дня.
///
/// Работает без сети и без аккаунта: используется только системный
/// планировщик уведомлений на устройстве.
enum ReminderService {

    /// Идентификатор ежедневного напоминания.
    static let dailyIdentifier = "lifereset.daily.reminder"

    /// Запрашивает разрешение на уведомления.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Планирует ежедневное напоминание на указанный час и минуту.
    static func scheduleDaily(hour: Int, minute: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [dailyIdentifier])

        var components = DateComponents()
        components.hour = hour
        components.minute = minute

        let content = UNMutableNotificationContent()
        content.title = "Твой день ждёт"
        content.body = "Открой «Сегодня» и выполни задачи дня — серия растёт."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: dailyIdentifier, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    /// Планирует напоминание раз в неделю (экономичный режим).
    ///
    /// Реже срабатывающее уведомление экономнее для старых iPhone:
    /// система будит приложение реже.
    static func scheduleWeekly(hour: Int, minute: Int, weekday: Int = 2) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [dailyIdentifier])

        var components = DateComponents()
        components.weekday = weekday
        components.hour = hour
        components.minute = minute

        let content = UNMutableNotificationContent()
        content.title = "Твой день ждёт"
        content.body = "Открой «Сегодня» и выполни задачи дня — серия растёт."
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: dailyIdentifier, content: content, trigger: trigger)
        center.add(request, withCompletionHandler: nil)
    }

    /// Отключает напоминания.
    static func cancelDaily() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [dailyIdentifier])
    }

    /// Текущий статус разрешения.
    static func authorizationStatus() -> UNAuthorizationStatus {
        UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}
