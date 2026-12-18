import Foundation
import SwiftUI

/// Профиль: радар атрибутов, цели, привычки, дневник, FAQ.
struct ProfileView: View {
    @Environment(Store.self) private var store
    @State private var showAddHabit = false
    @State private var editingHabit: Habit?
    @State private var showJournal = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                heroCard
                radarCard
                goalsCard
                habitsCard
                journalCard
                faqCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Профиль")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editingHabit) { habit in
            HabitEditorView(habit: habit) { updated in
                store.upsertHabitInBackground(updated)
                editingHabit = nil
            }
        }
        .sheet(isPresented: $showAddHabit) {
            HabitEditorView(habit: Habit()) { newHabit in
                store.upsertHabitInBackground(newHabit)
                showAddHabit = false
            }
        }
    }

    // MARK: - Герой

    private var heroCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(Theme.accent)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(store.profile.name.isEmpty ? "Герой" : store.profile.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(store.profile.characterTitle)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    VStack(spacing: 0) {
                        Text("\(store.gameState.level)")
                            .font(.title2.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Text("уровень")
                            .font(.caption2)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                XPBarView(
                    progress: store.levelProgress,
                    xp: store.gameState.xp,
                    xpToNext: store.xpToNextLevel
                )
                HStack {
                    InfoBadge(text: store.gameState.rankName, icon: "rosette")
                    InfoBadge(text: "Серия \(store.gameState.streak) дн.", icon: "flame.fill")
                    InfoBadge(text: "Рекорд \(store.gameState.bestStreak)", icon: "trophy.fill")
                }
            }
        }
    }

    // MARK: - Радар

    private var radarCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Твои характеристики", subtitle: "Растут от выполнения привычек")
                RadarChart(attributes: store.gameState.attributes)
                    .frame(maxWidth: .infinity)
                    .frame(height: 280)
            }
        }
    }

    // MARK: - Цели

    private var goalsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Цели", subtitle: nil)
                StatRow(icon: "target", title: "Финальная цель", value: store.profile.lifeGoal.title)
                StatRow(icon: "bolt", title: "Мотивация", value: store.profile.motivation.title)
                StatRow(icon: "sparkles", title: "Вредные привычки", value: badHabitsText)
                StatRow(icon: "calendar", title: "Дней без пропусков", value: "\(store.profile.streakGoalDays)")
                StatRow(icon: "clock", title: "Часов отвлечений за 66 дней", value: String(format: "%.1f", store.profile.savedHoursOverProgram))
                StatRow(icon: "rublesign.circle", title: "Потенциальная экономия в месяц", value: "\(Int(store.profile.potentialMonthlySavings)) ₽")
            }
        }
    }

    private var badHabitsText: String {
        if store.profile.badHabits.isEmpty { return "не выбраны" }
        return store.profile.badHabits.map { $0.title }.joined(separator: ", ")
    }

    // MARK: - Привычки

    private var habitsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Привычки", subtitle: "\(store.habits.count) в программе")
                if store.habits.isEmpty {
                    Text("Привычек пока нет. Добавь свои — программа перестроится сама.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(store.habits) { habit in
                        HStack(spacing: 12) {
                            Image(systemName: habit.icon)
                                .foregroundStyle(Theme.accent)
                                .frame(width: 28, height: 28)
                                .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(habit.title)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(habit.category.title) · \(habit.scope.title) · \(habit.targetText)")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            Button {
                                editingHabit = habit
                            } label: {
                                Image(systemName: "slider.horizontal.3")
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                            Button {
                                store.deleteHabit(id: habit.id)
                            } label: {
                                Image(systemName: "trash")
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                SecondaryButton(title: "Добавить привычку", icon: "plus") {
                    showAddHabit = true
                }
            }
        }
    }

    // MARK: - Дневник

    private var journalCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Дневник", subtitle: "\(store.gameState.journal.count) записей")
                if store.gameState.journal.isEmpty {
                    Text("Записей пока нет.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(store.gameState.journal.prefix(10)) { entry in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("День \(entry.day) · \(dateText(entry.date))")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                            Text(entry.text)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                        }
                        .padding(.vertical, 4)
                        Divider().overlay(Theme.border)
                    }
                }
                SecondaryButton(title: "Добавить запись", icon: "square.and.pencil") {
                    showJournal = true
                }
            }
        }
        .sheet(isPresented: $showJournal) {
            journalSheet
                .presentationDetents([.medium])
        }
    }

    private var journalSheet: some View {
        JournalComposer { text in
            store.addJournalEntry(text: text)
            showJournal = false
        }
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }

    // MARK: - FAQ

    private var faqCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Частые вопросы", subtitle: nil)
                ForEach(Array(SeedData.faq.enumerated()), id: \.offset) { item in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.element.question)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(item.element.answer)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Divider().overlay(Theme.border)
                }
            }
        }
    }
}

/// Поле ввода записи дневника (переиспользуется на главной и в профиле).
struct JournalComposer: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    var onSave: (String) -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 180)
                    .foregroundStyle(Theme.textPrimary)
                PrimaryButton(
                    title: "Сохранить",
                    icon: "checkmark",
                    isEnabled: !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                ) {
                    onSave(text)
                }
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Дневник")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}

/// Редактор привычки: название, категория, цель, интенсивность.
struct HabitEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Habit
    var onSave: (Habit) -> Void

    init(habit: Habit, onSave: @escaping (Habit) -> Void) {
        _draft = State(initialValue: habit)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledField(title: "Название", placeholder: "Например: пить воду", text: $draft.title)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Категория")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        ForEach(HabitCategory.allCases) { category in
                            ChoiceRow(
                                title: category.title,
                                subtitle: nil,
                                icon: category.icon,
                                isSelected: draft.category == category
                            ) {
                                draft.category = category
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Тип")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        ForEach(HabitKind.allCases) { kind in
                            ChoiceRow(
                                title: kind.title,
                                subtitle: nil,
                                icon: nil,
                                isSelected: draft.kind == kind
                            ) {
                                draft.kind = kind
                            }
                        }
                    }
                    if draft.kind.hasValue {
                        LabeledNumberField(title: "Цель", value: $draft.targetValue, suffix: draft.unit)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Интенсивность")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        ForEach(Intensity.allCases) { item in
                            ChoiceRow(
                                title: item.title,
                                subtitle: item.subtitle,
                                icon: nil,
                                isSelected: draft.intensity == item
                            ) {
                                draft.intensity = item
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Область действия")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                        ForEach(HabitScope.allCases) { scope in
                            ChoiceRow(
                                title: scope.title,
                                subtitle: nil,
                                icon: nil,
                                isSelected: draft.scope == scope
                            ) {
                                draft.scope = scope
                            }
                        }
                    }
                    PrimaryButton(title: "Сохранить", icon: "checkmark", isEnabled: !draft.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty) {
                        onSave(draft)
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Привычка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть") { dismiss() }
                }
            }
        }
    }
}
