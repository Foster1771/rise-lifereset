import Foundation
import SwiftUI

/// Аналитика: тепловая карта 66 дней и сводка по программе.
struct AnalyticsView: View {
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                heatmapCard
                attributesCard
                exportCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Аналитика")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var summaryCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Итоги программы", subtitle: "День \(store.currentProgramDay) из 66")
                HStack(spacing: 18) {
                    ProgressRing(
                        progress: store.programProgress,
                        lineWidth: 10,
                        label: "\(Int(store.programProgress * 100))%",
                        caption: "программы"
                    )
                    .frame(width: 96, height: 96)
                    VStack(alignment: .leading, spacing: 6) {
                        StatRow(icon: "flame.fill", title: "Текущая серия", value: "\(store.gameState.streak) дн.")
                        StatRow(icon: "trophy.fill", title: "Рекорд", value: "\(store.gameState.bestStreak) дн.")
                        StatRow(icon: "sparkles", title: "Опыт", value: "\(store.gameState.xp) XP")
                        StatRow(icon: "arrow.down.circle", title: "Пропущено дней", value: "\(store.gameState.missedDays.count)")
                    }
                }
                if store.gameState.programCompleted {
                    InfoBadge(text: "Программа из 66 дней пройдена — можно начать новый цикл.", icon: "checkmark.seal.fill")
                }
            }
        }
    }

    private var heatmapCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Карта 66 дней", subtitle: "Насыщенность — число выполненных задач")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 11), spacing: 6) {
                    ForEach(1...GameEngine.programDays, id: \.self) { day in
                        let quests = store.quests(forDay: day)
                        let done = quests.filter { $0.completed }.count
                        let ratio = quests.isEmpty ? 0.0 : Double(done) / Double(quests.count)
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .fill(color(for: ratio))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay(
                                Text("\(day)")
                                    .font(.system(size: 7, weight: .medium))
                                    .foregroundStyle(ratio > 0.5 ? Color.white : Theme.textSecondary)
                            )
                            .accessibilityLabel("День \(day): выполнено \(done) из \(quests.count)")
                    }
                }
                HStack(spacing: 6) {
                    Text("меньше").font(.caption2).foregroundStyle(Theme.textSecondary)
                    ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { value in
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(color(for: value))
                            .frame(width: 16, height: 16)
                    }
                    Text("больше").font(.caption2).foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private func color(for ratio: Double) -> Color {
        switch ratio {
        case 0.001...0.34: return Theme.accent.opacity(0.35)
        case 0.34...0.67: return Theme.accent.opacity(0.6)
        case 0.67...0.999: return Theme.accent.opacity(0.85)
        default: return Theme.accent
        }
    }

    private var attributesCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Характеристики", subtitle: nil)
                RadarChart(attributes: store.gameState.attributes)
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
            }
        }
    }

    private var exportCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Экспорт", subtitle: "JSON — полное сохранение, CSV — таблица по дням")
                Text("Экспорт доступен в разделе «Настройки».")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}
