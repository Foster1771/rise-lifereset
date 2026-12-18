import Foundation
import SwiftUI
import UIKit

/// Настройки: тема, напоминания, интенсивность, жёсткий режим, экспорт, сброс.
struct SettingsView: View {
    @Environment(Store.self) private var store
    @State private var showResetAlert = false
    @State private var showImport = false
    @State private var importText = ""
    @State private var importResult: String?
    @State private var showShare = false
    @State private var shareItems: [Any] = []
    @State private var reminderPermission: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                appearanceCard
                reminderCard
                gameCard
                dataCard
                aboutCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Сбросить прогресс?", isPresented: $showResetAlert) {
            Button("Отмена", role: .cancel) {}
            Button("Сбросить", role: .destructive) { store.resetAllProgress() }
        } message: {
            Text("Профиль и привычки сохранятся, а прогресс программы, XP и журнал будут удалены.")
        }
        .sheet(isPresented: $showImport) { importSheet }
        .sheet(isPresented: $showShare) { ShareSheet(items: shareItems) }
    }

    // MARK: - Внешний вид

    private var appearanceCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Внешний вид", subtitle: "Тёмная тема — основная")
                ForEach(AppSettings.ThemeMode.allCases) { mode in
                    ChoiceRow(
                        title: mode.title,
                        subtitle: nil,
                        icon: nil,
                        isSelected: store.settings.themeMode == mode
                    ) {
                        store.settings.themeMode = mode
                        store.save()
                    }
                }
                ToggleRow(
                    title: "Вибрация",
                    subtitle: "Тактильный отклик на действия",
                    isOn: $haptics
                )
                ToggleRow(
                    title: "Экономичный режим",
                    subtitle: "Меньше анимаций и градиентов, реже обновляется виджет, напоминание раз в неделю. Полезно на старых iPhone.",
                    isOn: $economyMode
                )
            }
        }
    }

    private var haptics: Binding<Bool> {
        Binding(
            get: { store.settings.hapticsEnabled },
            set: {
                store.settings.hapticsEnabled = $0
                store.save()
            }
        )
    }

    /// Экономичный режим: меньше анимаций, реже виджет и напоминания.
    private var economyMode: Binding<Bool> {
        Binding(
            get: { store.settings.economyMode },
            set: { newValue in
                store.settings.economyMode = newValue
                store.save()
                Task { await applyReminder() }
            }
        )
    }

    // MARK: - Напоминания

    private var reminderCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Напоминания", subtitle: "Локальные, без сервера и аккаунта")
                ToggleRow(
                    title: "Ежедневное напоминание",
                    subtitle: "Приложение напомнит о задачах дня",
                    isOn: $remindersEnabled
                )
                if store.settings.notificationsEnabled {
                    DatePicker(
                        "Время напоминания",
                        selection: $reminderTime,
                        displayedComponents: .hourAndMinute
                    )
                    .foregroundStyle(Theme.textPrimary)
                }
                if let reminderPermission {
                    InfoBadge(text: reminderPermission, icon: "bell.badge")
                }
            }
        }
    }

    private var remindersEnabled: Binding<Bool> {
        Binding(
            get: { store.settings.notificationsEnabled },
            set: { newValue in
                store.settings.notificationsEnabled = newValue
                store.save()
                if newValue {
                    Task { await applyReminder() }
                } else {
                    ReminderService.cancelDaily()
                }
            }
        )
    }

    @State private var reminderTime = Date()

    private func applyReminder() async {
        let granted = await ReminderService.requestAuthorization()
        guard granted else {
            reminderPermission = "Уведомления не разрешены в системе — включи их в «Настройках» iPhone."
            return
        }
        let parts = Calendar.current.dateComponents([.hour, .minute], from: reminderTime)
        store.settings.reminderHour = parts.hour ?? 9
        store.settings.reminderMinute = parts.minute ?? 0
        store.save()
        if store.settings.economyMode {
            ReminderService.scheduleWeekly(hour: parts.hour ?? 9, minute: parts.minute ?? 0)
            reminderPermission = "Еженедельное напоминание запланировано на \(parts.hour ?? 9):\(String(format: "%02d", parts.minute ?? 0))"
        } else {
            ReminderService.scheduleDaily(hour: parts.hour ?? 9, minute: parts.minute ?? 0)
            reminderPermission = "Напоминание запланировано на \(parts.hour ?? 9):\(String(format: "%02d", parts.minute ?? 0))"
        }
    }

    // MARK: - Игра

    private var gameCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Игра", subtitle: nil)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Интенсивность по умолчанию")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    ForEach(Intensity.allCases) { item in
                        ChoiceRow(
                            title: item.title,
                            subtitle: item.subtitle,
                            icon: nil,
                            isSelected: store.settings.defaultIntensity == item
                        ) {
                            store.settings.defaultIntensity = item
                            store.save()
                        }
                    }
                }
                ToggleRow(
                    title: "Жёсткий режим",
                    subtitle: "Пропуск дня возвращает программу на День 1 (рекорд серии сохраняется)",
                    isOn: $hardMode
                )
                VStack(alignment: .leading, spacing: 6) {
                    Text("Правила жёсткого режима")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    ForEach(HardMode.rules, id: \.self) { rule in
                        Text("• " + rule)
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
        }
    }

    private var hardMode: Binding<Bool> {
        Binding(
            get: { store.settings.hardMode },
            set: {
                store.settings.hardMode = $0
                store.profile.hardMode = $0
                store.save()
            }
        )
    }

    // MARK: - Данные

    private var dataCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Данные", subtitle: "Всё хранится только на этом устройстве")
                SecondaryButton(title: "Экспорт в JSON", icon: "curlybraces") {
                    let text = store.exportJSONString()
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("life-reset-save.json")
                    if let data = text.data(using: .utf8) {
                        try? data.write(to: url, options: .atomic)
                        shareItems = [url]
                        showShare = true
                    }
                }
                SecondaryButton(title: "Экспорт в CSV", icon: "tablecells") {
                    let text = store.exportCSVString()
                    let url = FileManager.default.temporaryDirectory.appendingPathComponent("life-reset-progress.csv")
                    if let data = text.data(using: .utf8) {
                        try? data.write(to: url, options: .atomic)
                        shareItems = [url]
                        showShare = true
                    }
                }
                SecondaryButton(title: "Импорт из JSON", icon: "square.and.arrow.down") {
                    importText = ""
                    importResult = nil
                    showImport = true
                }
                if let importResult {
                    InfoBadge(text: importResult, icon: "checkmark.circle")
                }
                SecondaryButton(title: "Сбросить прогресс", icon: "trash") {
                    showResetAlert = true
                }
            }
        }
    }

    private var importSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Вставь сохранённый JSON — приложение восстановит прогресс.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                TextEditor(text: $importText)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 200)
                    .foregroundStyle(Theme.textPrimary)
                Button {
                    if let clipboard = UIPasteboard.general.string {
                        importText = clipboard
                    }
                } label: {
                    Label("Вставить из буфера", systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                PrimaryButton(title: "Импортировать", icon: "square.and.arrow.down", isEnabled: !importText.isEmpty) {
                    let ok = store.importJSONString(importText)
                    importResult = ok ? "Данные импортированы." : "Не удалось разобрать JSON."
                    showImport = false
                }
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Импорт")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - О приложении

    private var aboutCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "О приложении", subtitle: nil)
                StatRow(icon: "gift", title: "Все функции", value: "доступны сразу")
                StatRow(icon: "network.slash", title: "Аналитика и телеметрия", value: "нет")
                StatRow(icon: "lock", title: "Данные", value: "только на устройстве")
                Text("Сборка на бесплатной подписи живёт 7 дней — пересобери и установи заново, чтобы продолжить. Это ограничение подписи, а не ограничение приложения: все функции доступны с первого запуска.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Автозагрузка данных из Apple Health недоступна на этой подписи — вводи показатели вручную в разделе «Здоровье».")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}
