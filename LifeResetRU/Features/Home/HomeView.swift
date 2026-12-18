import Foundation
import SwiftUI

/// Главный экран «Сегодня»: день программы, квесты, прогресс, карточка дня.
struct HomeView: View {
    @Environment(Store.self) private var store
    @State private var showJournal = false
    @State private var journalText = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                programProgressCard
                questsCard
                motivationalCard
                journalCard
                quickLinks
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Сегодня")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showJournal) {
            journalSheet
                .presentationDetents([.medium])
        }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "sun.max.fill")
                        .font(.caption)
                        .foregroundStyle(.white)
                        .padding(5)
                        .background(Color.black, in: Circle())
                    Text("Rise")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                Text(greeting)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
                Text("День \(store.currentProgramDay) из \(GameEngine.programDays)")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            VStack(spacing: 2) {
                Text("\(store.gameState.level)")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.accent)
                Text(store.gameState.rankName)
                    .font(.caption2)
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = store.profile.name.isEmpty ? "герой" : store.profile.name
        switch hour {
        case 5..<12: return "Доброе утро, \(name)"
        case 12..<18: return "Добрый день, \(name)"
        default: return "Добрый вечер, \(name)"
        }
    }

    // MARK: - Прогресс программы

    private var programProgressCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    SectionHeader(title: "Прогресс", subtitle: "День \(store.currentProgramDay) · серия \(store.gameState.streak)")
                    Spacer()
                    ProgressRing(
                        progress: store.programProgress,
                        lineWidth: 8,
                        label: "\(Int(store.programProgress * 100))%",
                        caption: nil
                    )
                    .frame(width: 64, height: 64)
                }
                XPBarView(
                    progress: store.levelProgress,
                    xp: store.gameState.xp,
                    xpToNext: store.xpToNextLevel
                )
                HStack(spacing: 16) {
                    Label("\(store.gameState.streak) дн. серия", systemImage: "flame.fill")
                    Label("\(store.gameState.bestStreak) рекорд", systemImage: "trophy.fill")
                }
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // MARK: - Квесты дня

    private var questsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(
                    title: "Задачи на сегодня",
                    subtitle: doneCount == store.todayQuests.count
                        ? "Все задачи выполнены — отличная работа"
                        : "Выполнено \(doneCount) из \(store.todayQuests.count)"
                )
                if store.todayQuests.isEmpty {
                    Text("На сегодня задач нет. Добавь привычки в профиле.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(store.todayQuests) { quest in
                        QuestRow(quest: quest)
                        if quest.id != store.todayQuests.last?.id {
                            Divider().overlay(Theme.border)
                        }
                    }
                }
            }
        }
    }

    private var doneCount: Int {
        store.todayQuests.filter { $0.completed }.count
    }

    // MARK: - Карточка дня

    private var motivationalCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "quote.opening")
                        .foregroundStyle(Theme.accent)
                    Text(store.todayCard.category.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    Button {
                        store.nextCard()
                    } label: {
                        Label("Ещё одна", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                    }
                    .buttonStyle(.plain)
                }
                Text(store.todayCard.text)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Дневник

    private var journalCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Дневник", subtitle: "Записи только на этом устройстве")
                if let last = store.gameState.journal.first {
                    Text(last.text)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(3)
                }
                SecondaryButton(title: "Добавить запись", icon: "square.and.pencil") {
                    journalText = ""
                    showJournal = true
                }
            }
        }
    }

    private var journalSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Что сегодня получилось, а что нет?")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                TextEditor(text: $journalText)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 160)
                    .foregroundStyle(Theme.textPrimary)
                PrimaryButton(
                    title: "Сохранить",
                    icon: "checkmark",
                    isEnabled: !journalText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ) {
                    store.addJournalEntry(text: journalText)
                    showJournal = false
                }
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Дневник")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Быстрые переходы

    private var quickLinks: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Быстрый доступ")
            NavigationLink {
                WeekBoardView()
            } label: {
                CardButton(title: "Недельная доска", subtitle: nil, icon: "calendar") {}
            }
            .buttonStyle(.plain)
            NavigationLink {
                FocusToolView()
            } label: {
                CardButton(title: "Таймер фокуса", subtitle: nil, icon: "timer") {}
            }
            .buttonStyle(.plain)
            NavigationLink {
                SettingsView()
            } label: {
                CardButton(title: "Настройки", subtitle: nil, icon: "gearshape.fill") {}
            }
            .buttonStyle(.plain)
            NavigationLink {
                AnalyticsView()
            } label: {
                CardButton(title: "Аналитика", subtitle: nil, icon: "chart.bar.fill") {}
            }
            .buttonStyle(.plain)
        }
    }
}

/// Строка одного квеста.
struct QuestRow: View {
    @Environment(Store.self) private var store
    var quest: Quest

    var body: some View {
        HStack(spacing: 12) {
            Button {
                guard store.canToggleManually(quest) else { return }
                store.toggleQuest(quest)
            } label: {
                Image(systemName: quest.completed ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(quest.completed ? Theme.accent : Theme.textSecondary)
            }
            .buttonStyle(.plain)
            .disabled(!store.canToggleManually(quest))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .strikethrough(quest.completed)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                if quest.metric != nil && quest.progress > 0 && !quest.completed {
                    ProgressView(value: quest.progress)
                        .tint(Theme.accent)
                }
            }
            Spacer(minLength: 8)
            if quest.xp > 0 {
                Text("+\(quest.xp) XP")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
            }
        }
        .padding(.vertical, 6)
    }

    private var habit: Habit? {
        store.habit(id: quest.habitId)
    }

    private var title: String {
        habit?.title ?? "Задача"
    }

    private var subtitle: String {
        if let metric = quest.metric {
            let value = metric.value(in: store.todayMetrics)
            let target = quest.targetValue == quest.targetValue.rounded() ? String(Int(quest.targetValue)) : String(format: "%.1f", quest.targetValue)
            let current = value == value.rounded() ? String(Int(value)) : String(format: "%.1f", value)
            return "\(current) из \(target) \(metric.unit)"
        }
        return quest.targetValue > 1 ? "Цель: \(quest.targetValue)" : "Выполнить"
    }
}
