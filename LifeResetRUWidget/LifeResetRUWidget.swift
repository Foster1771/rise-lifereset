import WidgetKit
import SwiftUI

// MARK: - Данные

/// Провайдер данных виджета.
struct LifeResetEntry: TimelineEntry {
    var date: Date
    var snapshot: WidgetSnapshot?
}

// MARK: - Провайдер

struct LifeResetProvider: TimelineProvider {
    /// Заглушка для галереи виджетов.
    func placeholder(in context: Context) -> LifeResetEntry {
        LifeResetEntry(date: Date(), snapshot: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (LifeResetEntry) -> Void) {
        completion(LifeResetEntry(date: Date(), snapshot: WidgetSnapshot.load()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<LifeResetEntry>) -> Void) {
        let entry = LifeResetEntry(date: Date(), snapshot: WidgetSnapshot.load())
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date(timeIntervalSinceNow: 3600)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Оформление

private enum WidgetStyle {
    static let accent = Color(red: 1.0, green: 0.478, blue: 0.102)
    static let accentSoft = Color(red: 1.0, green: 0.624, blue: 0.271)

    static let background = Color(red: 0.07, green: 0.07, blue: 0.09)
    static let surface = Color(red: 0.13, green: 0.13, blue: 0.16)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.7)
}

/// Общий фон виджета.
private struct WidgetBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(WidgetStyle.background)
    }
}

// MARK: - Виджет «Сегодня»

/// Виджет с задачами на сегодня.
struct TodayWidgetView: View {
    var entry: LifeResetProvider.Entry

    var body: some View {
        let snapshot = entry.snapshot
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("День \(snapshot?.day ?? 1)")
                    .font(.headline)
                    .foregroundStyle(WidgetStyle.textPrimary)
                Spacer()
                Image(systemName: "sun.max.fill")
                    .foregroundStyle(WidgetStyle.accent)
            }
            if let snapshot {
                Text("\(snapshot.done) из \(snapshot.total) задач")
                    .font(.subheadline)
                    .foregroundStyle(WidgetStyle.textSecondary)
                ProgressView(value: snapshot.total > 0 ? Double(snapshot.done) / Double(snapshot.total) : 0)
                    .tint(WidgetStyle.accent)
                Text("Серия: \(snapshot.streak) дн.")
                    .font(.caption)
                    .foregroundStyle(WidgetStyle.textSecondary)
            } else {
                Text("Открой приложение, чтобы увидеть задачи")
                    .font(.caption)
                    .foregroundStyle(WidgetStyle.textSecondary)
            }
        }
        .padding()
        .containerBackground(for: .widget) {
            WidgetBackground()
        }
    }
}

// MARK: - Виджет «Серия»

/// Виджет с текущей серией и уровнем.
struct StreakWidgetView: View {
    var entry: LifeResetProvider.Entry

    var body: some View {
        let snapshot = entry.snapshot
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundStyle(WidgetStyle.accent)
                Text("\(snapshot?.streak ?? 0)")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(WidgetStyle.textPrimary)
                Text("дней")
                    .font(.caption)
                    .foregroundStyle(WidgetStyle.textSecondary)
            }
            if let snapshot {
                Text("Уровень \(snapshot.level) · \(snapshot.xp) XP")
                    .font(.caption)
                    .foregroundStyle(WidgetStyle.textSecondary)
            } else {
                Text("Данные появятся после первого запуска")
                    .font(.caption)
                    .foregroundStyle(WidgetStyle.textSecondary)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .containerBackground(for: .widget) {
            WidgetBackground()
        }
    }
}

// MARK: - Точки входа

struct TodayWidget: Widget {
    let kind = "LifeResetTodayWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LifeResetProvider()) { entry in
            TodayWidgetView(entry: entry)
        }
        .configurationDisplayName("Задачи на сегодня")
        .description("Сколько задач выполнено сегодня и какой день программы.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct StreakWidget: Widget {
    let kind = "LifeResetStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: LifeResetProvider()) { entry in
            StreakWidgetView(entry: entry)
        }
        .configurationDisplayName("Серия и уровень")
        .description("Текущая серия дней и уровень героя.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

@main
struct LifeResetWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodayWidget()
        StreakWidget()
    }
}
