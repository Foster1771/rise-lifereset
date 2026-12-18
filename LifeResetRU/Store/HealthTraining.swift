import Foundation

/// Логика раздела «Здоровье» и «Тренировки» (расширение Store).
extension Store {

    // MARK: - Показатели здоровья

    /// Ключ дня в словаре показателей.
    static func dayKey(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.string(from: date)
    }

    /// Показатели за день (если есть).
    func metrics(for date: Date) -> HealthMetrics? {
        healthMetrics[Store.dayKey(for: date)]
    }

    /// Показатели за сегодня.
    var todayMetrics: HealthMetrics {
        metrics(for: Date()) ?? HealthMetrics(date: Calendar.current.startOfDay(for: Date()))
    }

    /// Сохраняет показатели за день и пересчитывает автоматические квесты.
    func updateMetrics(_ metrics: HealthMetrics) {
        var copy = metrics
        copy.date = Calendar.current.startOfDay(for: copy.date)
        healthMetrics[Store.dayKey(for: copy.date)] = copy
        applyMetricsToQuests(day: copy.date)
        save()
    }

    /// Ручной ввод показателей за сегодня.
    func setManualMetrics(
        steps: Int? = nil,
        activeEnergy: Double? = nil,
        sleepHours: Double? = nil,
        sleepStages: [SleepStage: Double]? = nil,
        sleepSource: SleepSource = .manual
    ) {
        var current = todayMetrics
        if let steps { current.steps = steps }
        if let activeEnergy { current.activeEnergyBurned = activeEnergy }
        if let sleepHours { current.sleepHours = sleepHours }
        if let sleepStages { current.sleepStages = sleepStages }
        current.sleepSource = sleepSource
        current.bmr = currentBMR
        current.tdee = currentTDEE
        updateMetrics(current)
    }

    /// Импорт отчёта Alarmy из буфера обмена.
    @discardableResult
    func importAlarmyReport(_ text: String) -> AlarmyParseResult {
        let result = AlarmyReportParser.parse(text)
        guard result.hasData else { return result }
        var current = todayMetrics
        for (stage, minutes) in result.stages {
            current.sleepStages[stage] = (current.sleepStages[stage] ?? 0) + minutes
        }
        current.sleepHours = result.sleepHours
        current.sleepSource = .alarmy
        current.bmr = currentBMR
        current.tdee = currentTDEE
        updateMetrics(current)
        return result
    }

    /// Импорт отчёта Alarmy с разбором в фоновой задаче.
    ///
    /// Разбор длинного отчёта не блокирует главный актор —
    /// полезно на старых iPhone.
    @discardableResult
    func importAlarmyReportInBackground(_ text: String) async -> AlarmyParseResult {
        let result = await Task.detached(priority: .userInitiated) {
            AlarmyReportParser.parse(text)
        }.value
        guard result.hasData else { return result }
        var current = todayMetrics
        for (stage, minutes) in result.stages {
            current.sleepStages[stage] = (current.sleepStages[stage] ?? 0) + minutes
        }
        current.sleepHours = result.sleepHours
        current.sleepSource = .alarmy
        current.bmr = currentBMR
        current.tdee = currentTDEE
        updateMetrics(current)
        return result
    }

    /// Базовый метаболизм по профилю (или по данным Здоровья).
    var currentBMR: Double {
        CalorieCalculator.bmr(
            weightKg: profile.weightKg,
            heightCm: profile.heightCm,
            age: profile.computedAge,
            gender: profile.gender
        )
    }

    /// Расход с учётом активности.
    var currentTDEE: Double {
        CalorieCalculator.tdee(
            weightKg: profile.weightKg,
            heightCm: profile.heightCm,
            age: profile.computedAge,
            gender: profile.gender,
            activityLevel: profile.activityLevel
        )
    }

    /// Качество сна за день (0…100).
    func sleepQuality(for date: Date) -> Double {
        guard let metrics = metrics(for: date) else { return 0 }
        return SleepQualityScorer.score(stages: metrics.sleepStages)
    }

    /// Пересчитывает прогресс автоматических квестов по показателям.
    func applyMetricsToQuests(day: Date) {
        let programDay = program.day(for: day) ?? currentProgramDay
        guard let metrics = metrics(for: day) else { return }
        for index in quests.indices where quests[index].day == programDay {
            let quest = quests[index]
            guard let metric = quest.metric else { continue }
            let value = metric.value(in: metrics)
            let target = max(0.001, quest.targetValue)
            let progress = min(1, max(0, value / target))
            quests[index].progress = progress
            // Автозачёт только если источник данных не ручной
            // (в ручном режиме пользователь отмечает квест сам).
            if progress >= 1, !quest.completed, metrics.sleepSource != .manual || metric != .sleepHours {
                completeQuest(at: index)
            }
        }
    }

    /// Можно ли отмечать квест вручную (для квестов с метрикой — только при ручном источнике).
    func canToggleManually(_ quest: Quest) -> Bool {
        guard quest.metric != nil else { return true }
        return todayMetrics.sleepSource == .manual
    }

    // MARK: - HealthKit

    /// Обновляет показатели из Apple Health (если сборка с HealthKit и есть доступ).
    func refreshFromHealthKit() async {
        guard HealthKitFeature.isEnabled else {
            healthErrorMessage = HealthKitFeature.unavailableReason
            return
        }
        let service = HealthKitService()
        guard service.isAvailable() else {
            healthErrorMessage = "HealthKit недоступен на этом устройстве."
            healthAuthStatus = .unavailable
            return
        }
        do {
            try await service.requestAuthorization()
        } catch {
            healthAuthStatus = .denied
            healthErrorMessage = (error as? HealthKitError)?.message ?? error.localizedDescription
            return
        }
        healthAuthStatus = await service.authorizationStatus()

        let today = Date()
        var current = todayMetrics
        current.steps = await service.steps(for: today)
        current.activeEnergyBurned = await service.activeEnergy(for: today)
        current.restingEnergyBurned = await service.restingEnergy(for: today)

        let samples = await service.sleepSamples(for: today)
        if !samples.isEmpty {
            var stages: [SleepStage: Double] = [:]
            for sample in samples {
                stages[sample.stage, default: 0] += sample.minutes
            }
            current.sleepStages = stages
            current.sleepHours = (stages[.rem] ?? 0) + (stages[.core] ?? 0) + (stages[.deep] ?? 0)
            current.sleepHours /= 60
            current.sleepSource = .healthKit
        }

        if let weight = await service.bodyMass(latest: nil) {
            profile.weightKg = weight
        }
        if let height = await service.height(latest: nil) {
            profile.heightCm = height
        }

        current.bmr = currentBMR
        current.tdee = currentTDEE
        healthErrorMessage = nil
        updateMetrics(current)
    }

    // MARK: - Тренировки

    /// Локальный расчёт по таблице MET.
    func calculateLocalCalories(exercise: String, minutes: Double, intensity: WorkoutIntensity) -> CalorieAnswer? {
        guard let met = MetCalculator.metValue(exercise: exercise, intensity: intensity) else { return nil }
        guard let calories = MetCalculator.calories(
            met: met,
            weightKg: profile.weightKg,
            minutes: minutes,
            kind: MetCalculator.kind(for: exercise)
        ) else { return nil }
        let entry = MetCalculator.find(exercise: exercise)
        return CalorieAnswer(
            calories: calories,
            explanation: MetCalculator.formulaText(met: met, weightKg: profile.weightKg, minutes: minutes),
            metValue: met,
            sources: entry.map { [$0.source] } ?? [],
            source: .metLocal,
            fromCache: false,
            createdAt: Date()
        )
    }

    /// Ответ из кэша (если такой запрос уже выполнялся).
    func cachedAnswer(for query: CalorieQuery) -> CalorieAnswer? {
        guard let entry = calorieCache.first(where: { $0.key == query.cacheKey }) else { return nil }
        return CalorieAnswer(
            calories: entry.calories,
            explanation: entry.explanation,
            metValue: entry.metValue,
            sources: entry.sources,
            source: entry.source,
            fromCache: true,
            createdAt: entry.createdAt
        )
    }

    /// Сохраняет ответ в кэш.
    func cacheAnswer(_ answer: CalorieAnswer, for query: CalorieQuery) {
        let entry = CalorieCacheEntry(
            key: query.cacheKey,
            calories: answer.calories,
            explanation: answer.explanation,
            metValue: answer.metValue,
            sources: answer.sources,
            source: answer.source,
            createdAt: answer.createdAt
        )
        calorieCache.removeAll { $0.key == query.cacheKey }
        calorieCache.append(entry)
        if calorieCache.count > 100 {
            calorieCache.removeFirst(calorieCache.count - 100)
        }
    }

    /// Запрос к DeepSeek (только при включённой сети и наличии ключа).
    func requestDeepSeek(query: CalorieQuery) async throws -> CalorieAnswer {
        guard aiSettings.networkEnabled else { throw AICalorieError.disabled }
        guard let key = KeychainStore.get(KeychainStore.deepSeekKeyItem), !key.isEmpty else {
            throw AICalorieError.noKey
        }
        let service = DeepSeekCalorieService(apiKey: key)
        let answer = try await service.calculate(query: query)
        cacheAnswer(answer, for: query)
        return answer
    }

    /// Добавляет тренировку и засчитывает активные калории за день.
    func addExerciseSession(
        exercise: String,
        minutes: Double,
        intensity: WorkoutIntensity,
        date: Date = Date(),
        answer: CalorieAnswer?
    ) {
        var session = ExerciseSession()
        session.exercise = exercise
        session.minutes = minutes
        session.intensity = intensity
        session.date = Calendar.current.startOfDay(for: date)
        session.calories = answer?.calories
        session.source = answer?.source ?? .manual
        session.metValue = answer?.metValue
        session.sources = answer?.sources ?? []
        session.calculatedAt = Date()
        session.fromCache = answer?.fromCache ?? false
        exerciseSessions.insert(session, at: 0)

        // Активные калории попадают в показатели дня.
        var metrics = self.metrics(for: session.date) ?? HealthMetrics(date: session.date)
        if let calories = answer?.calories {
            metrics.activeEnergyBurned += calories
        }
        metrics.bmr = currentBMR
        metrics.tdee = currentTDEE
        healthMetrics[Store.dayKey(for: session.date)] = metrics
        applyMetricsToQuests(day: session.date)

        // Небольшой XP за тренировку.
        gameState.xp += 10
        GameEngine.refreshLevel(&gameState)
        save()
    }

    /// Сумма калорий за период.
    func totalCalories(sessions: [ExerciseSession], since date: Date) -> Double {
        sessions
            .filter { $0.date >= date }
            .compactMap { $0.calories }
            .reduce(0, +)
    }

    /// CSV истории тренировок.
    func exportWorkoutsCSV() -> String {
        Persistence.exportWorkoutsCSV(exerciseSessions)
    }
}
