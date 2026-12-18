import Foundation
import SwiftUI
import UIKit

/// Раздел «Тренировки»: расчёт сожжённых калорий и история.
struct TrainingView: View {
    @Environment(Store.self) private var store
    @State private var exercise = ""
    @State private var minutes = 30.0
    @State private var intensity: WorkoutIntensity = .moderate
    @State private var answer: CalorieAnswer?
    @State private var errorMessage: String?
    @State private var isCalculating = false
    @State private var provider: CalorieSource = .metLocal
    @State private var showSpruSheet = false
    @State private var spruText = ""
    @State private var ownBotEnabled = false
    @State private var botToken = ""
    @State private var chatId = ""
    @State private var botStatus: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                inputCard
                resultCard
                totalsCard
                historyCard
                providerCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Тренировки")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showSpruSheet) { spruSheet }
    }

    // MARK: - Ввод

    private var inputCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Тренировка", subtitle: "Упражнение, минуты и интенсивность")
                LabeledField(title: "Упражнение", placeholder: "Бег, ходьба, силовая", text: $exercise)
                LabeledNumberField(title: "Минуты", value: $minutes, suffix: "мин")
                VStack(alignment: .leading, spacing: 6) {
                    Text("Интенсивность")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    HStack(spacing: 8) {
                        ForEach(WorkoutIntensity.allCases) { item in
                            Button {
                                intensity = item
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: item.icon)
                                    Text(item.title)
                                        .font(.caption2)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .foregroundStyle(intensity == item ? Color.white : Theme.textSecondary)
                                .background(
                                    intensity == item ? Theme.accent : Theme.surfaceAlt,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                HStack(spacing: 10) {
                    PrimaryButton(title: "Посчитать", icon: "function") {
                        calculateLocal()
                    }
                    SecondaryButton(title: "DeepSeek", icon: "sparkles") {
                        calculateDeepSeek()
                    }
                }
                SecondaryButton(title: "Спросить Spru", icon: "bubble.left.and.text.bubble.right.fill") {
                    spruText = ""
                    showSpruSheet = true
                }
                if let errorMessage {
                    InfoBadge(text: errorMessage, icon: "exclamationmark.triangle")
                }
            }
        }
    }

    // MARK: - Результат

    private var resultCard: some View {
        Group {
            if let answer {
                CardContainer {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(Int(answer.calories.rounded()))")
                                .font(.system(size: 52, weight: .bold, design: .rounded))
                                .foregroundStyle(Theme.accent)
                            Text("ккал")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(Theme.textSecondary)
                            Spacer()
                            InfoBadge(text: answer.source.title, icon: answer.source.icon)
                        }
                        if !answer.explanation.isEmpty {
                            Text(answer.explanation)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if let met = answer.metValue {
                            StatRow(icon: "gauge", title: "MET", value: String(format: "%.1f", met))
                        }
                        if !answer.sources.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Источники")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                ForEach(answer.sources, id: \.self) { link in
                                    LinkButton(title: link, url: link)
                                }
                            }
                        }
                        if answer.fromCache {
                            Text("Ответ взят из локального кэша — повторный запрос не отправлялся.")
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        SecondaryButton(title: "Добавить в историю", icon: "plus.circle") {
                            store.addExerciseSession(
                                exercise: exercise,
                                minutes: minutes,
                                intensity: intensity,
                                date: Date(),
                                answer: answer
                            )
                            self.answer = nil
                        }
                    }
                }
            }
        }
    }

    // MARK: - Итоги

    private var totalsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Сожжено", subtitle: "Сумма активных калорий по тренировкам")
                StatRow(icon: "calendar", title: "За неделю", value: "\(Int(weekTotal)) ккал")
                StatRow(icon: "calendar.badge.clock", title: "За месяц", value: "\(Int(monthTotal)) ккал")
                StatRow(icon: "sum", title: "Всего", value: "\(Int(store.totalCalories(sessions: store.exerciseSessions, since: Date(timeIntervalSince1970: 0)))) ккал")
            }
        }
    }

    private var weekTotal: Double {
        store.totalCalories(sessions: store.exerciseSessions, since: Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date())
    }

    private var monthTotal: Double {
        store.totalCalories(sessions: store.exerciseSessions, since: Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date())
    }

    // MARK: - История

    private var historyCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "История", subtitle: nil)
                if store.exerciseSessions.isEmpty {
                    Text("Тренировок пока нет.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    ForEach(store.exerciseSessions.prefix(30)) { session in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.exercise)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(Int(session.minutes)) мин · \(session.intensity.title) · \(dateText(session.date))")
                                    .font(.caption)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer()
                            if let calories = session.calories {
                                Text("\(Int(calories.rounded())) ккал")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    SecondaryButton(title: "Экспорт CSV", icon: "square.and.arrow.up") {
                        exportCSV()
                    }
                    .sheet(isPresented: $showShare) {
                        ShareSheet(items: shareItems)
                    }
                }
            }
        }
    }

    private func dateText(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "dd.MM.yyyy"
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }

    // MARK: - Провайдеры и приватность

    private var providerCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Расчёт и приватность", subtitle: nil)
                ToggleRow(
                    title: "Разрешить сетевые запросы",
                    subtitle: "По умолчанию выключено: приложение работает офлайн. В сеть уходят только параметры тела и тренировки — без имени и истории.",
                    isOn: $networkEnabled
                )
                ToggleRow(
                    title: "Использовать DeepSeek",
                    subtitle: "Нужен твой ключ API (аккаунт DeepSeek). Ключ хранится в Keychain.",
                    isOn: $deepSeekEnabled
                )
                LabeledField(title: "Ключ DeepSeek", placeholder: "sk-…", text: $deepSeekKey)
                HStack(spacing: 10) {
                    SecondaryButton(title: "Сохранить ключ", icon: "key") {
                        saveDeepSeekKey()
                    }
                    SecondaryButton(title: "Удалить ключ", icon: "trash") {
                        deleteDeepSeekKey()
                    }
                }
                ToggleRow(
                    title: "Свой Telegram-бот (автоматически)",
                    subtitle: "Вариант B: токен и chat_id в Keychain. getUpdates не работает, если у бота настроен вебхук, и обновления живут 24 часа.",
                    isOn: $ownBotEnabled
                )
                LabeledField(title: "Токен бота", placeholder: "123456:ABC", text: $botToken)
                LabeledField(title: "chat_id", placeholder: "123456789", text: $chatId)
                SecondaryButton(title: "Сохранить настройки бота", icon: "checkmark") {
                    saveBotSettings()
                }
                if let botStatus {
                    InfoBadge(text: botStatus, icon: "checkmark.circle")
                }
                LinkButton(
                    title: "Источник метода MET (Wikipedia)",
                    url: "https://en.wikipedia.org/wiki/Metabolic_equivalent_of_task"
                )
            }
        }
    }

    @State private var deepSeekKey = ""

    private var networkEnabled: Binding<Bool> {
        Binding(
            get: { store.aiSettings.networkEnabled },
            set: {
                store.aiSettings.networkEnabled = $0
                store.save()
            }
        )
    }

    private var deepSeekEnabled: Binding<Bool> {
        Binding(
            get: { store.aiSettings.deepSeekEnabled },
            set: {
                store.aiSettings.deepSeekEnabled = $0
                store.save()
            }
        )
    }

    // MARK: - Расчёты

    private var query: CalorieQuery {
        CalorieQuery(
            exercise: exercise,
            minutes: minutes,
            intensity: intensity,
            sex: store.profile.gender,
            age: store.profile.computedAge,
            heightCm: store.profile.heightCm,
            weightKg: store.profile.weightKg
        )
    }

    private func calculateLocal() {
        errorMessage = nil
        if let cached = store.cachedAnswer(for: query), cached.source == .metLocal {
            answer = cached
            provider = .metLocal
            return
        }
        guard let result = store.calculateLocalCalories(exercise: exercise, minutes: minutes, intensity: intensity) else {
            errorMessage = "Не удалось найти упражнение в таблице MET. Уточни название или считай вручную."
            return
        }
        store.cacheAnswer(result, for: query)
        answer = result
        provider = .metLocal
    }

    private func calculateDeepSeek() {
        errorMessage = nil
        isCalculating = true
        Task {
            do {
                let result = try await store.requestDeepSeek(query: query)
                answer = result
                provider = .deepSeek
            } catch let error as AICalorieError {
                switch error {
                case .noKey:
                    errorMessage = "Добавь ключ DeepSeek в настройках ниже — или используй локальный расчёт по MET."
                case .unauthorized:
                    errorMessage = "Ключ отклонён. Проверь его в настройках ниже."
                case .rateLimited:
                    errorMessage = "Слишком много запросов. Попробуй позже или используй локальный расчёт."
                case .network(let text):
                    errorMessage = "Сеть недоступна: \(text). Локальный расчёт по MET работает всегда."
                case .badResponse(let text):
                    errorMessage = "Не удалось разобрать ответ: \(text)"
                case .disabled:
                    errorMessage = "Сетевые запросы выключены. Включи их в настройках ниже или используй локальный расчёт."
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            isCalculating = false
        }
    }

    private func saveDeepSeekKey() {
        let trimmed = deepSeekKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            KeychainStore.remove(KeychainStore.deepSeekKeyItem)
            deepSeekKey = ""
            errorMessage = "Ключ удалён."
        } else {
            let ok = KeychainStore.set(trimmed, for: KeychainStore.deepSeekKeyItem)
            errorMessage = ok ? "Ключ сохранён в Keychain." : "Не удалось сохранить ключ."
        }
    }

    private func deleteDeepSeekKey() {
        KeychainStore.remove(KeychainStore.deepSeekKeyItem)
        deepSeekKey = ""
        errorMessage = "Ключ удалён."
    }

    private func saveBotSettings() {
        let trimmedToken = botToken.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedToken.isEmpty {
            _ = KeychainStore.set(trimmedToken, for: KeychainStore.telegramBotTokenItem)
        }
        store.aiSettings.ownBotEnabled = ownBotEnabled
        store.aiSettings.chatId = chatId.trimmingCharacters(in: .whitespacesAndNewlines)
        store.save()
        botStatus = "Настройки бота сохранены."
    }

    // MARK: - Экспорт

    @State private var showShare = false
    @State private var shareItems: [Any] = []

    private func exportCSV() {
        let csv = store.exportWorkoutsCSV()
        let name = "life-reset-workouts.csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        if let data = csv.data(using: .utf8) {
            try? data.write(to: url, options: .atomic)
            shareItems = [url]
            showShare = true
        }
    }

    // MARK: - Spru

    private var spruSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Вариант A: открой Telegram с готовым вопросом, ответ скопируй и вставь сюда.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                if let url = spruService.deepLinkURL(for: query) {
                    Link(destination: url) {
                        Label("Открыть Telegram", systemImage: "paperplane.fill")
                            .font(.headline)
                            .foregroundStyle(Theme.accent)
                    }
                }
                TextEditor(text: $spruText)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 140)
                    .foregroundStyle(Theme.textPrimary)
                Button {
                    if let clipboard = UIPasteboard.general.string {
                        spruText = clipboard
                    }
                } label: {
                    Label("Вставить из буфера", systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                PrimaryButton(title: "Применить ответ", icon: "checkmark", isEnabled: !spruText.isEmpty) {
                    applySpruAnswer()
                }
                if let spruError {
                    InfoBadge(text: spruError, icon: "exclamationmark.triangle")
                }
                Text("Ожидаемый формат ответа: «калорий: 320» и «источник: https://…».")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Спросить Spru")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @State private var spruError: String?

    private var spruService: SpruConsultService {
        var service = SpruConsultService()
        service.botToken = KeychainStore.get(KeychainStore.telegramBotTokenItem)
        service.chatId = store.aiSettings.chatId
        service.ownBotEnabled = store.aiSettings.ownBotEnabled
        return service
    }

    private func applySpruAnswer() {
        do {
            let parsed = try SpruConsultService.parseAnswer(spruText)
            answer = CalorieAnswer(
                calories: parsed.calories,
                explanation: parsed.explanation,
                metValue: nil,
                sources: parsed.sources,
                source: .spru,
                fromCache: false,
                createdAt: Date()
            )
            provider = .spru
            spruError = nil
            showSpruSheet = false
        } catch {
            spruError = "Не удалось разобрать ответ. Ожидается строка «калорий: <число>»."
        }
    }
}
