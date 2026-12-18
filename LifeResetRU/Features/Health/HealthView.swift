import Foundation
import SwiftUI
import UIKit

/// Раздел «Здоровье»: сводка за сегодня, ручной ввод, цели, источники данных.
struct HealthView: View {
    @Environment(Store.self) private var store
    @State private var steps = 0.0
    @State private var activeCalories = 0.0
    @State private var sleepHours = 0.0
    @State private var showManual = false
    @State private var showAlarmy = false
    @State private var alarmyText = ""
    @State private var showDeepSleep = false
    @State private var showRemSleep = false
    @State private var showCoreSleep = false
    @State private var showAwakeSleep = false
    @State private var stepGoal = 10000.0
    @State private var sleepGoal = 7.5
    @State private var calorieGoal = 2500.0
    @State private var didLoad = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                summaryCard
                sourceCard
                sleepCard
                caloriesCard
                goalsCard
                healthKitCard
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Здоровье")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { loadFromStore() }
        .sheet(isPresented: $showManual) { manualSheet }
        .sheet(isPresented: $showAlarmy) { alarmySheet }
    }

    // MARK: - Сводка

    private var metrics: HealthMetrics {
        store.todayMetrics
    }

    private var summaryCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 14) {
                SectionHeader(title: "Сегодня", subtitle: sourceLabel)
                HStack(spacing: 18) {
                    ProgressRing(
                        progress: stepGoal > 0 ? Double(metrics.steps) / stepGoal : 0,
                        lineWidth: 8,
                        label: "\(metrics.steps)",
                        caption: "шагов"
                    )
                    .frame(width: 88, height: 88)
                    VStack(alignment: .leading, spacing: 8) {
                        StatRow(icon: "figure.walk", title: "Шаги", value: "\(metrics.steps) / \(Int(stepGoal))")
                        StatRow(icon: "flame.fill", title: "Активные ккал", value: "\(Int(metrics.activeEnergyBurned)) / \(Int(calorieGoal))")
                        StatRow(icon: "moon.zzz.fill", title: "Сон", value: String(format: "%.1f ч", metrics.sleepHours))
                    }
                }
                HStack(spacing: 10) {
                    SecondaryButton(title: "Ввести вручную", icon: "hand.tap") {
                        loadFromStore()
                        showManual = true
                    }
                    SecondaryButton(title: "Импорт из Alarmy", icon: "alarm.fill") {
                        showAlarmy = true
                    }
                }
            }
        }
    }

    private var sourceLabel: String {
        switch metrics.sleepSource {
        case .healthKit: return "Данные: 🩺 Здоровье"
        case .alarmy: return "Данные: ⏰ Alarmy"
        case .manual: return "Данные: ✍️ вручную"
        }
    }

    private var sourceCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Источник данных", subtitle: nil)
                ToggleRow(
                    title: "Использовать Apple Health",
                    subtitle: HealthKitFeature.isEnabled
                        ? "Данные подтягиваются с разрешения пользователя"
                        : HealthKitFeature.unavailableReason,
                    isOn: $useHealthKitBinding
                )
                .disabled(!HealthKitFeature.isEnabled)
                Button {
                    Task { await store.refreshFromHealthKit() }
                } label: {
                    HStack {
                        if isRefreshing {
                            ProgressView()
                        } else {
                            Image(systemName: "arrow.clockwise")
                        }
                        Text("Обновить из Здоровья")
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
                    .foregroundStyle(Theme.textPrimary)
                }
                .buttonStyle(.plain)
                if let message = store.healthErrorMessage {
                    InfoBadge(text: message, icon: "exclamationmark.triangle")
                }
            }
        }
    }

    @State private var isRefreshing = false

    private var useHealthKitBinding: Binding<Bool> {
        Binding(
            get: { store.healthSettings.useHealthKit },
            set: {
                store.healthSettings.useHealthKit = $0
                store.save()
            }
        )
    }

    // MARK: - Сон

    private var sleepCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Сон", subtitle: String(format: "%.1f ч из %.1f ч цели", metrics.sleepHours, sleepGoal))
                let quality = store.sleepQuality(for: Date())
                ProgressView(value: quality / 100)
                    .tint(Theme.accent)
                Text("\(Int(quality)) из 100 — \(SleepQualityScorer.comment(for: quality))")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                ForEach(SleepStage.allCases) { stage in
                    stageRow(stage)
                }
                if metrics.sleepSource == .healthKit {
                    Text("Источник: 🩺 Здоровье. Если ты синхронизируешь с Alarmy в самом «Здоровье», стадии придут оттуда.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private func stageRow(_ stage: SleepStage) -> some View {
        let minutes = metrics.sleepStages[stage] ?? 0
        let share = metrics.timeInBedMinutes > 0 ? minutes / metrics.timeInBedMinutes : 0
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Label(stage.title, systemImage: stage.icon)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text("\(Int(minutes)) мин · \(Int(share * 100))%")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            ProgressView(value: share)
                .tint(Theme.accentSoft)
        }
    }

    // MARK: - Калории

    private var caloriesCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Калории", subtitle: "Формула Миффлина — Сан Жеора")
                StatRow(icon: "heart", title: "База (BMR)", value: "\(Int(store.currentBMR)) ккал")
                StatRow(icon: "figure.run", title: "Активность", value: "\(Int(metrics.activeEnergyBurned)) ккал")
                StatRow(icon: "sum", title: "Итого расход (TDEE)", value: "\(Int(store.currentTDEE)) ккал")
                StatRow(icon: "target", title: "Цель расхода", value: "\(Int(calorieGoal)) ккал")
                Text("Формула: 10 × вес + 6,25 × рост − 5 × возраст, затем поправка на пол и коэффициент активности.")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // MARK: - Цели

    private var goalsCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 12) {
                SectionHeader(title: "Цели", subtitle: nil)
                LabeledNumberField(title: "Шагов в день", value: $stepGoal, suffix: "шагов")
                LabeledNumberField(title: "Сон", value: $sleepGoal, suffix: "часов")
                LabeledNumberField(title: "Расход калорий", value: $calorieGoal, suffix: "ккал")
                SecondaryButton(title: "Сохранить цели", icon: "checkmark") {
                    store.healthSettings.stepGoal = Int(stepGoal)
                    store.healthSettings.sleepGoalHours = sleepGoal
                    store.healthSettings.calorieGoal = Int(calorieGoal)
                    store.save()
                }
            }
        }
    }

    // MARK: - HealthKit

    private var healthKitCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "Автоматическая загрузка", subtitle: nil)
                Text(HealthKitFeature.explanation)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - Ручной ввод

    private var manualSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    LabeledNumberField(title: "Шаги", value: $steps, suffix: "шагов")
                    LabeledNumberField(title: "Активные ккал", value: $activeCalories, suffix: "ккал")
                    LabeledNumberField(title: "Сон", value: $sleepHours, suffix: "часов")
                    SectionHeader(title: "Стадии сна (минуты)", subtitle: "Можно не заполнять")
                    LabeledNumberField(title: "Глубокий сон", value: $deepSleep, suffix: "мин")
                    LabeledNumberField(title: "REM", value: $remSleep, suffix: "мин")
                    LabeledNumberField(title: "Основной сон", value: $coreSleep, suffix: "мин")
                    LabeledNumberField(title: "Бодрствование", value: $awakeSleep, suffix: "мин")
                    PrimaryButton(title: "Сохранить", icon: "checkmark") {
                        var stages: [SleepStage: Double] = [:]
                        if deepSleep > 0 { stages[.deep] = deepSleep }
                        if remSleep > 0 { stages[.rem] = remSleep }
                        if coreSleep > 0 { stages[.core] = coreSleep }
                        if awakeSleep > 0 { stages[.awake] = awakeSleep }
                        store.setManualMetrics(
                            steps: Int(steps),
                            activeEnergy: activeCalories,
                            sleepHours: sleepHours,
                            sleepStages: stages.isEmpty ? nil : stages,
                            sleepSource: .manual
                        )
                        showManual = false
                    }
                }
                .padding(20)
            }
            .background(Theme.background)
            .navigationTitle("Ручной ввод")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    // MARK: - Импорт Alarmy

    private var alarmySheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Скопируй отчёт из приложения Alarmy и вставь сюда. Приложение разберёт стадии сна.")
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                TextEditor(text: $alarmyText)
                    .scrollContentBackground(.hidden)
                    .background(Theme.surfaceAlt, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .frame(minHeight: 180)
                    .foregroundStyle(Theme.textPrimary)
                Button {
                    if let clipboard = UIPasteboard.general.string {
                        alarmyText = clipboard
                    }
                } label: {
                    Label("Вставить из буфера", systemImage: "doc.on.clipboard")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
                PrimaryButton(title: "Импортировать", icon: "square.and.arrow.down", isEnabled: !alarmyText.isEmpty) {
                    let text = alarmyText
                    Task {
                        let result = await store.importAlarmyReportInBackground(text)
                        if result.hasData {
                            alarmyMessage = "Импортировано: сон \(String(format: "%.1f", result.sleepHours)) ч"
                        } else if result.hasUnsupportedLanguage {
                            alarmyMessage = "Отчёт Alarmy англоязычный — русские строки пропущены. Скопируй оригинал отчёта."
                        } else {
                            alarmyMessage = "Не удалось распознать отчёт"
                        }
                        showAlarmy = false
                    }
                }
                if let alarmyMessage {
                    InfoBadge(text: alarmyMessage, icon: "checkmark.circle")
                }
                Button {
                    if let url = URL(string: "alarmy://") {
                        UIApplication.shared.open(url)
                    }
                } label: {
                    Label("Открыть Alarmy", systemImage: "arrow.up.forward.app")
                        .font(.subheadline)
                        .foregroundStyle(Theme.textSecondary)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(20)
            .background(Theme.background)
            .navigationTitle("Импорт из Alarmy")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    @State private var alarmyMessage: String?

    // MARK: - Данные

    private func loadFromStore() {
        guard !didLoad else { return }
        didLoad = true
        let current = metrics
        steps = Double(current.steps)
        activeCalories = current.activeEnergyBurned
        sleepHours = current.sleepHours
        deepSleep = current.sleepStages[.deep] ?? 0
        remSleep = current.sleepStages[.rem] ?? 0
        coreSleep = current.sleepStages[.core] ?? 0
        awakeSleep = current.sleepStages[.awake] ?? 0
        stepGoal = Double(store.healthSettings.stepGoal)
        sleepGoal = store.healthSettings.sleepGoalHours
        calorieGoal = Double(store.healthSettings.calorieGoal)
    }
}
