import Foundation
import SwiftUI
import UIKit
import AudioToolbox

/// Список мини-инструментов.
struct ToolsView: View {
    @Environment(Store.self) private var store

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Инструменты", subtitle: "Всё работает офлайн, данные остаются на устройстве")
                ForEach(ToolKind.allCases) { tool in
                    NavigationLink {
                        toolDestination(tool)
                    } label: {
                        CardButton(title: tool.title, subtitle: tool.subtitle, icon: tool.icon) {}
                    }
                    .buttonStyle(.plain)
                }
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Сегодня", subtitle: nil)
                        StatRow(icon: "timer", title: "Фокус", value: "\(store.toolState.focusMinutesToday) мин")
                        StatRow(icon: "figure.mind.and.body", title: "Медитации", value: "\(store.toolState.meditationSessions.count)")
                        StatRow(icon: "flame.fill", title: "Съедено", value: "\(store.toolState.caloriesToday()) ккал")
                        StatRow(icon: "books.vertical.fill", title: "Книг прочитано", value: "\(store.toolState.books.filter { $0.status == .finished }.count)")
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Инструменты")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func toolDestination(_ tool: ToolKind) -> some View {
        switch tool {
        case .focus: FocusToolView()
        case .meditation: MeditationToolView()
        case .calories: CalorieCounterView()
        case .books: MyNotesView()
        case .blocker: ScreenBlockerView()
        }
    }
}

/// Таймер фокуса (помодоро) с звуком.
struct FocusToolView: View {
    @Environment(Store.self) private var store
    @State private var workMinutes = 25
    @State private var breakMinutes = 5
    @State private var remaining = 25 * 60
    @State private var isRunning = false
    @State private var cycles = 0
    @State private var soundOn = true
    @State private var timer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                timerRing
                controls
                sessionList
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Таймер фокуса")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { timer?.invalidate() }
    }

    private var timerRing: some View {
        ProgressRing(
            progress: workMinutes > 0 ? Double(remaining) / Double(workMinutes * 60) : 0,
            lineWidth: 12,
            label: timeText,
            caption: isRunning ? "идёт работа" : "пауза"
        )
        .frame(width: 220, height: 220)
        .padding(.top, 12)
    }

    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private var controls: some View {
        CardContainer {
            VStack(spacing: 14) {
                HStack(spacing: 12) {
                    stepper(title: "Работа", value: $workMinutes, range: 5...60)
                    stepper(title: "Отдых", value: $breakMinutes, range: 1...30)
                }
                ToggleRow(title: "Звук в конце", subtitle: "Системный сигнал о завершении", isOn: $soundOn)
                HStack(spacing: 12) {
                    SecondaryButton(title: isRunning ? "Пауза" : "Старт", icon: isRunning ? "pause.fill" : "play.fill") {
                        toggleRun()
                    }
                    PrimaryButton(title: "Завершить цикл", icon: "checkmark") {
                        finishCycle()
                    }
                }
            }
        }
    }

    private func stepper(title: String, value: Binding<Int>, range: ClosedRange<Int>) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
            HStack(spacing: 8) {
                Button {
                    value.wrappedValue = max(range.lowerBound, value.wrappedValue - 5)
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                Text("\(value.wrappedValue) мин")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Button {
                    value.wrappedValue = min(range.upperBound, value.wrappedValue + 5)
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var sessionList: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Сессии", subtitle: "За каждую минуту начисляется опыт")
                if store.toolState.focusSessions.isEmpty {
                    Text("Пока нет завершённых сессий.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(store.toolState.focusSessions.prefix(20)) { session in
                        HStack {
                            Image(systemName: "timer")
                                .foregroundStyle(Theme.accent)
                            Text("\(session.workMinutes) мин · циклов \(session.completedCycles)")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text("+\(session.xpAwarded) XP")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Theme.accent)
                        }
                    }
                }
            }
        }
    }

    private func toggleRun() {
        isRunning.toggle()
        if isRunning {
            startTimer()
        } else {
            timer?.invalidate()
            timer = nil
        }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            Task { @MainActor in
                if remaining > 0 {
                    remaining -= 1
                } else {
                    finishCycle()
                }
            }
        }
    }

    private func finishCycle() {
        timer?.invalidate()
        timer = nil
        isRunning = false
        cycles += 1
        remaining = workMinutes * 60
        store.addFocusSession(minutes: workMinutes, cycles: cycles)
        if soundOn {
            playSound()
        }
    }

    private func playSound() {
        AudioServicesPlaySystemSound(1104)
    }
}

/// Медитация 4-7-8 со счётчиком циклов.
struct MeditationToolView: View {
    @Environment(Store.self) private var store
    @State private var cycles = 0
    @State private var minutes = 0
    @State private var isRunning = false
    @State private var phase = "Вдох 4"
    @State private var timer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                CardContainer {
                    VStack(spacing: 14) {
                        ProgressRing(
                            progress: Double(cycles % 4) / 4.0,
                            lineWidth: 12,
                            label: phase,
                            caption: "циклов: \(cycles)"
                        )
                        .frame(width: 220, height: 220)
                        Text("Дыхание: вдох 4 секунды — задержка 7 — выдох 8. Один цикл — 19 секунд.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                        PrimaryButton(title: isRunning ? "Пауза" : "Начать цикл", icon: isRunning ? "pause.fill" : "play.fill") {
                            toggle()
                        }
                    }
                }
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Сессии", subtitle: "5 опыта за каждый завершённый цикл")
                        if store.toolState.meditationSessions.isEmpty {
                            Text("Пока нет завершённых сессий.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        } else {
                            ForEach(store.toolState.meditationSessions.prefix(20)) { session in
                                HStack {
                                    Image(systemName: "figure.mind.and.body")
                                        .foregroundStyle(Theme.accent)
                                    Text("\(session.cycles) циклов · \(session.minutes) мин")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Медитация")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { timer?.invalidate() }
    }

    private func toggle() {
        isRunning.toggle()
        if isRunning {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                Task { @MainActor in
                    minutes += 1
                    phase = ["Вдох 4", "Задержка 7", "Выдох 8"][minutes % 3]
                    if minutes % 4 == 0 {
                        cycles += 1
                    }
                }
            }
        } else {
            timer?.invalidate()
            timer = nil
            store.addMeditationSession(minutes: minutes, cycles: cycles)
        }
    }
}

/// Счётчик калорий за день.
struct CalorieCounterView: View {
    @Environment(Store.self) private var store
    @State private var name = ""
    @State private var calories = 0

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardContainer {
                    VStack(spacing: 12) {
                        ProgressRing(
                            progress: budget > 0 ? Double(store.toolState.caloriesToday()) / Double(budget) : 0,
                            lineWidth: 12,
                            label: "\(store.toolState.caloriesToday())",
                            caption: "из \(budget) ккал"
                        )
                        .frame(width: 180, height: 180)
                        Text("Базовый обмен: \(Int(store.currentBMR)) ккал · с учётом активности: \(Int(store.currentTDEE)) ккал")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }
                CardContainer {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Добавить приём пищи", subtitle: nil)
                        LabeledField(title: "Название", placeholder: "Завтрак", text: $name)
                        LabeledNumberField(title: "Калории", placeholder: "350", value: $caloriesBinding, suffix: "ккал")
                        PrimaryButton(title: "Добавить", icon: "plus", isEnabled: !name.isEmpty && calories > 0) {
                            store.addCalorieEntry(name: name, calories: calories)
                            name = ""
                            calories = 0
                        }
                    }
                }
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Сегодня", subtitle: nil)
                        if todayEntries.isEmpty {
                            Text("Записей пока нет.")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                        } else {
                            ForEach(todayEntries) { entry in
                                HStack {
                                    Text(entry.name)
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                    Spacer()
                                    Text("\(entry.calories) ккал")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Theme.accent)
                                    Button {
                                        store.deleteCalorieEntry(id: entry.id)
                                    } label: {
                                        Image(systemName: "trash")
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Счётчик калорий")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var budget: Int {
        max(store.toolState.dailyCalorieBudget, Int(store.currentTDEE))
    }

    private var todayEntries: [CalorieEntry] {
        store.toolState.calorieEntries.filter { Calendar.current.isDateInToday($0.date) }
    }

    private var caloriesBinding: Binding<Double> {
        Binding(
            get: { Double(calories) },
            set: { calories = Int($0.rounded()) }
        )
    }
}

/// Конспекты книг.
/// Мои заметки: пользовательские записи о книгах.
struct MyNotesView: View {
    @Environment(Store.self) private var store
    @State private var title = ""
    @State private var author = ""
    @State private var notes = ""
    @State private var adding = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                NavigationLink {
                    BookLibraryView()
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "books.vertical.fill")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 40, height: 40)
                            .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Библиотека книг")
                                .font(.headline)
                                .foregroundStyle(Theme.textPrimary)
                            Text("36 книг с краткими пересказами и цитата дня")
                                .font(.subheadline)
                                .foregroundStyle(Theme.textSecondary)
                                .multilineTextAlignment(.leading)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                CardContainer {
                    VStack(alignment: .leading, spacing: 12) {
                        SectionHeader(title: "Добавить книгу", subtitle: "30 опыта за прочитанную книгу")
                        LabeledField(title: "Название", placeholder: "Атомные привычки", text: $title)
                        LabeledField(title: "Автор", placeholder: "Джеймс Клир", text: $author)
                        LabeledField(title: "Заметки", placeholder: "Главные идеи", text: $notes)
                        PrimaryButton(title: "Добавить книгу", icon: "plus", isEnabled: !title.isEmpty) {
                            var book = BookNote()
                            book.title = title
                            book.author = author
                            book.notes = notes
                            book.status = .reading
                            store.addBook(book)
                            title = ""
                            author = ""
                            notes = ""
                        }
                    }
                }
                ForEach(store.toolState.books) { book in
                    CardContainer {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(book.title)
                                        .font(.headline)
                                        .foregroundStyle(Theme.textPrimary)
                                    if !book.author.isEmpty {
                                        Text(book.author)
                                            .font(.caption)
                                            .foregroundStyle(Theme.textSecondary)
                                    }
                                }
                                Spacer()
                                InfoBadge(text: book.status.title)
                            }
                            if !book.notes.isEmpty {
                                Text(book.notes)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            HStack(spacing: 10) {
                                if book.status != .finished {
                                    SecondaryButton(title: "Прочитал", icon: "checkmark") {
                                        store.finishBook(id: book.id)
                                    }
                                }
                                Button {
                                    store.deleteBook(id: book.id)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Мои заметки")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Мягкий блокировщик экрана: обычный таймер без FamilyControls.
struct ScreenBlockerView: View {
    @Environment(Store.self) private var store
    @State private var remaining = 30 * 60
    @State private var isRunning = false
    @State private var timer: Timer?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                CardContainer {
                    VStack(spacing: 12) {
                        ProgressRing(
                            progress: limit > 0 ? Double(remaining) / Double(limit * 60) : 0,
                            lineWidth: 12,
                            label: timeText,
                            caption: isRunning ? "таймер идёт" : "таймер остановлен"
                        )
                        .frame(width: 200, height: 200)
                        Text("Мягкий режим: приложение напоминает о перерыве, но не блокирует другие приложения. Системная блокировка требует отдельного разрешения Apple и в эту сборку не входит — она доступна как мягкий таймер.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                            .multilineTextAlignment(.center)
                    }
                }
                CardContainer {
                    VStack(spacing: 12) {
                        Stepper(value: $limit, in: 5...240, step: 5) {
                            Text("Лимит: \(limit) мин")
                                .foregroundStyle(Theme.textPrimary)
                        }
                        ToggleRow(title: "Сигнал в конце", subtitle: nil, isOn: $soundBinding)
                        PrimaryButton(title: isRunning ? "Остановить" : "Запустить", icon: isRunning ? "stop.fill" : "play.fill") {
                            toggle()
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Блокировщик экрана")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { timer?.invalidate() }
    }

    private var limit: Int {
        get { store.toolState.screenBlocker.limitMinutes }
        set {
            store.toolState.screenBlocker.limitMinutes = newValue
            remaining = newValue * 60
            store.save()
        }
    }

    private var soundBinding: Binding<Bool> {
        Binding(
            get: { store.toolState.screenBlocker.soundEnabled },
            set: {
                store.toolState.screenBlocker.soundEnabled = $0
                store.save()
            }
        )
    }

    private var timeText: String {
        String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private func toggle() {
        isRunning.toggle()
        if isRunning {
            timer?.invalidate()
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                Task { @MainActor in
                    if remaining > 0 {
                        remaining -= 1
                    } else {
                        isRunning = false
                        timer?.invalidate()
                        if store.toolState.screenBlocker.soundEnabled {
                            AudioServicesPlaySystemSound(1104)
                        }
                    }
                }
            }
        } else {
            timer?.invalidate()
            timer = nil
        }
    }
}
