import Foundation
import SwiftUI

/// Недельная доска: программа по неделям, дни и статусы.
struct WeekBoardView: View {
    @Environment(Store.self) private var store
    @State private var selectedWeek = 1

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                weekPicker
                programSummary
                daysGrid
                weekQuests
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Неделя")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            selectedWeek = min(10, max(1, GameEngine.week(forDay: store.currentProgramDay)))
        }
    }

    private var weekPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(1...Program.weekCount, id: \.self) { week in
                    Button {
                        selectedWeek = week
                    } label: {
                        VStack(spacing: 4) {
                            Text("\(week)")
                                .font(.headline)
                            Text("нед.")
                                .font(.caption2)
                        }
                        .frame(width: 48, height: 48)
                        .foregroundStyle(week == selectedWeek ? Color.white : Theme.textSecondary)
                        .background(
                            week == selectedWeek ? Theme.accent : Theme.surface,
                            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var programSummary: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(
                    title: "Неделя \(selectedWeek)",
                    subtitle: store.program.week(selectedWeek)?.focus.isEmpty == false
                        ? store.program.week(selectedWeek)?.focus
                        : "Программа из 10 недель и 66 дней"
                )
                HStack {
                    ProgressRing(
                        progress: weekProgress,
                        lineWidth: 8,
                        label: "\(Int(weekProgress * 100))%",
                        caption: "недели"
                    )
                    .frame(width: 72, height: 72)
                    VStack(alignment: .leading, spacing: 4) {
                        StatRow(icon: "checkmark.circle", title: "Выполнено", value: "\(completedInWeek) из \(questsInWeek.count)")
                        StatRow(icon: "list.bullet", title: "Привычки", value: "\(store.program.week(selectedWeek)?.habits.count ?? 0)")
                        StatRow(icon: "speedometer", title: "Интенсивность", value: (store.program.week(selectedWeek)?.intensity ?? .medium).title)
                    }
                }
            }
        }
    }

    private var questsInWeek: [Quest] {
        store.quests(forWeek: selectedWeek)
    }

    private var completedInWeek: Int {
        questsInWeek.filter { $0.completed }.count
    }

    private var weekProgress: Double {
        guard !questsInWeek.isEmpty else { return 0 }
        return Double(completedInWeek) / Double(questsInWeek.count)
    }

    private var daysGrid: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Дни программы", subtitle: "Зелёный — день выполнен полностью")
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 7), spacing: 8) {
                    ForEach(1...GameEngine.programDays, id: \.self) { day in
                        let quests = store.quests(forDay: day)
                        let done = quests.filter { $0.completed }.count
                        let isFull = !quests.isEmpty && done == quests.count
                        let isCurrent = day == store.currentProgramDay
                        Text("\(day)")
                            .font(.caption.weight(.semibold))
                            .frame(width: 34, height: 34)
                            .foregroundStyle(isFull ? Color.white : (isCurrent ? Theme.accent : Theme.textSecondary))
                            .background(
                                isFull ? Theme.accent : (isCurrent ? Theme.accent.opacity(0.15) : Theme.surfaceAlt),
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .stroke(isCurrent ? Theme.accent : Color.clear, lineWidth: 1.5)
                            )
                            .accessibilityLabel("День \(day)")
                    }
                }
            }
        }
    }

    private var weekQuests: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Задачи недели", subtitle: nil)
                if questsInWeek.isEmpty {
                    Text("На эту неделю задач нет.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(questsInWeek.sorted { ($0.day, $0.habitId) < ($1.day, $1.habitId) }) { quest in
                        HStack {
                            Image(systemName: quest.completed ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(quest.completed ? Theme.accent : Theme.textSecondary)
                            Text(store.habit(id: quest.habitId)?.title ?? "Задача")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text("День \(quest.day)")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            }
        }
    }
}
