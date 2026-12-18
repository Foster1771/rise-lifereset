import Foundation
import Observation

/// Главное хранилище состояния приложения. Один экземпляр живёт в @State на уровне App.
@MainActor
@Observable
final class Store {

    // MARK: - Данные

    var profile: UserProfile = UserProfile()
    var gameState: GameState = GameState()
    var program: Program = Program()
    var habits: [Habit] = []
    var quests: [Quest] = []
    var toolState: ToolState = ToolState()
    var settings: AppSettings = AppSettings()
    var shownCardIds: [UUID] = []
    var lastEvaluatedDay: Int = 0

    // MARK: - Здоровье и тренировки

    /// Показатели здоровья по дням (ключ — дата yyyy-MM-dd).
    var healthMetrics: [String: HealthMetrics] = [:]
    /// Настройки раздела «Здоровье».
    var healthSettings: HealthSettings = HealthSettings()
    /// История тренировок.
    var exerciseSessions: [ExerciseSession] = []
    /// Кэш ответов внешних провайдеров.
    var calorieCache: [CalorieCacheEntry] = []
    /// Настройки сети и провайдеров.
    var aiSettings: AISettings = AISettings()
    /// Кэш разборов книг от DeepSeek.
    var bookInsightCache: [BookInsight] = []
    /// Цитата дня, сгенерированная провайдером.
    var dailyQuote: DailyQuote? = nil
    /// Статус доступа к Здоровью.
    var healthAuthStatus: HealthAuthStatus = .notDetermined
    /// Последнее сообщение об ошибке раздела «Здоровье».
    var healthErrorMessage: String? = nil

    /// Карточка дня (мотивационная).
    var todayCard: MotivationalCard = MotivationalCard(text: "Начни с одного шага сегодня.", category: .discipline)

    /// Последняя ошибка сохранения (показывается баннером, не роняет приложение).
    var lastErrorMessage: String? = nil

    /// Загружены ли данные (первый запуск).
    private(set) var isLoaded = false

    // MARK: - Инициализация

    /// Инициализация не трогает актор-изоляцию: данные загружаются позже,
    /// когда Store уже живёт в MainActor.
    nonisolated init() {
    }

    // MARK: - Сохранение и загрузка

    /// Загружает данные с диска (идемпотентно).
    func load() {
        guard !isLoaded else { return }
        if let saved = Persistence.load() {
            profile = saved.profile
            gameState = saved.gameState
            program = saved.program
            habits = saved.habits
            quests = saved.quests
            toolState = saved.toolState
            settings = saved.settings
            shownCardIds = saved.shownCardIds
            lastEvaluatedDay = saved.lastEvaluatedDay
            healthMetrics = saved.healthMetrics
            healthSettings = saved.healthSettings
            exerciseSessions = saved.exerciseSessions
            calorieCache = saved.calorieCache
            aiSettings = saved.aiSettings
            bookInsightCache = saved.bookInsightCache ?? []
            dailyQuote = saved.dailyQuote
        }
        isLoaded = true
        applyPerformanceSettings()
        refreshTodayCard()
        syncDays()
    }

    /// Сохраняет состояние на диск. Ошибки не роняют приложение.
    func save() {
        let payload = SaveData(
            profile: profile,
            gameState: gameState,
            program: program,
            habits: habits,
            quests: quests,
            toolState: toolState,
            settings: settings,
            shownCardIds: shownCardIds,
            lastEvaluatedDay: lastEvaluatedDay,
            healthMetrics: healthMetrics,
            healthSettings: healthSettings,
            exerciseSessions: exerciseSessions,
            calorieCache: calorieCache,
            aiSettings: aiSettings,
            bookInsightCache: bookInsightCache,
            dailyQuote: dailyQuote
        )
        do {
            applyPerformanceSettings()
            try Persistence.save(payload)
            lastErrorMessage = nil
            publishWidgetSnapshot()
        } catch {
            lastErrorMessage = "Не удалось сохранить данные: \(error.localizedDescription)"
        }
    }

    /// Применяет настройки производительности оформления.
    func applyPerformanceSettings() {
        let changed = lastAppliedEconomyMode != settings.economyMode
        lastAppliedEconomyMode = settings.economyMode
        AppPerformance.shared.setEconomyMode(settings.economyMode)
        // В экономичном режиме напоминание срабатывает раз в неделю.
        if changed, settings.notificationsEnabled, settings.economyMode {
            ReminderService.scheduleWeekly(hour: settings.reminderHour, minute: settings.reminderMinute)
        }
    }

    /// Последний применённый режим экономии (чтобы не перепланировать напоминание при каждом сохранении).
    private var lastAppliedEconomyMode: Bool?

    /// Полный сброс прогресса (с подтверждением в UI).
    func resetAllProgress() {
        let name = profile.name
        let start = profile.startDate
        let intensity = profile.intensity
        let hardMode = profile.hardMode
        let goal = profile.streakGoalDays

        profile = UserProfile()
        profile.name = name
        profile.startDate = start
        profile.intensity = intensity
        profile.hardMode = hardMode
        profile.streakGoalDays = goal
        profile.onboardingCompleted = false

        gameState = GameState()
        program = Program()
        habits = []
        quests = []
        toolState = ToolState()
        settings = AppSettings()
        shownCardIds = []
        lastEvaluatedDay = 0
        healthMetrics = [:]
        healthSettings = HealthSettings()
        exerciseSessions = []
        calorieCache = []
        aiSettings = AISettings()
        save()
    }

    /// Сброс только игрового прогресса (профиль и настройки сохраняются).
    func resetGameProgress() {
        gameState = GameState()
        lastEvaluatedDay = 0
        quests = quests.map { quest in
            var copy = quest
            copy.completed = false
            copy.completedDate = nil
            copy.xp = 0
            return copy
        }
        save()
    }

    // MARK: - Производные значения

    /// Текущий день программы (1…66). Если программа ещё не начата — 1.
    var currentProgramDay: Int {
        program.day(for: Date()) ?? min(GameEngine.programDays, max(1, gameState.currentDay))
    }

    /// Дней прошло по программе.
    var daysPassed: Int {
        gameState.completedDays.count
    }

    /// Прогресс программы 0…1.
    var programProgress: Double {
        GameEngine.programProgress(state: gameState)
    }

    /// Квесты текущего дня.
    var todayQuests: [Quest] {
        quests.filter { $0.day == currentProgramDay }
    }

    /// Квесты конкретного дня.
    func quests(forDay day: Int) -> [Quest] {
        quests.filter { $0.day == day }
    }

    /// Квесты конкретной недели.
    func quests(forWeek week: Int) -> [Quest] {
        quests.filter { $0.week == week }
    }

    /// Привычка по идентификатору.
    func habit(id: UUID) -> Habit? {
        habits.first { $0.id == id }
    }

    /// XP до следующего уровня.
    var xpToNextLevel: Int {
        LevelSystem.xpToNextLevel(xp: gameState.xp)
    }

    /// Прогресс уровня 0…1.
    var levelProgress: Double {
        LevelSystem.levelProgress(xp: gameState.xp)
    }

    // MARK: - Квесты

    /// Переключает выполнение квеста и пересчитывает игровое состояние.
    func toggleQuest(_ quest: Quest) {
        guard let index = quests.firstIndex(where: { $0.id == quest.id }) else { return }
        if quests[index].completed {
            undoQuest(at: index)
        } else {
            completeQuest(at: index)
        }
        save()
    }

    /// Отметка выполнения.
    func completeQuest(at index: Int) {
        guard index >= 0, index < quests.count else { return }
        let quest = quests[index]
        guard let habit = habit(id: quest.habitId) else { return }

        let gained = GameEngine.completeQuest(habit: habit, day: quest.day, state: &gameState)
        quests[index].completed = true
        quests[index].completedDate = Date()
        quests[index].xp = gained
        lastEvaluatedDay = max(lastEvaluatedDay, quest.day)
    }

    /// Отмена выполнения: XP и атрибуты возвращаются.
    func undoQuest(at index: Int) {
        guard index >= 0, index < quests.count else { return }
        let quest = quests[index]
        let day = quest.day
        let gained = quest.xp

        quests[index].completed = false
        quests[index].completedDate = nil
        quests[index].xp = 0

        gameState.xp = max(0, gameState.xp - gained)
        gameState.completedDays.removeAll { $0 == day }
        gameState.streak = GameEngine.computeStreak(completedDays: gameState.completedDays, upTo: day)
        gameState.bestStreak = max(gameState.bestStreak, gameState.streak)
        // Бонус за неделю снимается, если после отмены неделя снова не закрыта.
        let week = GameEngine.week(forDay: day)
        if gameState.awardedWeeks.contains(week),
           !GameEngine.isWeekCompleted(week: week, completedDays: gameState.completedDays) {
            gameState.awardedWeeks.removeAll { $0 == week }
            gameState.xp = max(0, gameState.xp - GameEngine.weekBonusXP)
        }
        if day >= GameEngine.programDays {
            gameState.programCompleted = false
            gameState.xp = max(0, gameState.xp - GameEngine.programBonusXP)
        }
        // Возвращаем атрибуты: считаем потерянный прирост заново.
        if let habit = habit(id: quest.habitId) {
            let kind = AttributeSystem.attribute(for: habit.category)
            let gain = AttributeSystem.gain(for: habit.category, intensity: habit.intensity)
            gameState.attributes = AttributeSystem.apply(gain: -gain, to: gameState.attributes, kind: kind)
        }
        GameEngine.refreshLevel(&gameState)
    }

    // MARK: - Привычки и программа

    /// Добавляет или обновляет привычку и перестраивает программу.
    func upsertHabit(_ habit: Habit) {
        if let index = habits.firstIndex(where: { $0.id == habit.id }) {
            habits[index] = habit
        } else {
            habits.append(habit)
        }
        rebuildProgram()
        save()
    }

    /// Удаляет привычку и перестраивает программу.
    func deleteHabit(id: UUID) {
        habits.removeAll { $0.id == id }
        rebuildProgram()
        save()
    }

    /// Сохраняет привычку и перестраивает программу в фоновой задаче.
    func upsertHabitInBackground(_ habit: Habit) {
        let index = habits.firstIndex { $0.id == habit.id }
        if index == nil {
            habits.append(habit)
        } else {
            habits[index] = habit
        }
        Task { [weak self] in
            await self?.rebuildProgramInBackground()
            self?.save()
        }
    }

    /// Перестраивает программу и квесты, сохраняя отметки выполнения.
    func rebuildProgram() {
        let startDate = profile.startDate ?? Date()
        let built = ProgramBuilder.build(
            profile: profile,
            habits: habits,
            startDate: startDate,
            oldQuests: quests
        )
        applyRebuiltProgram(built)
    }

    /// Перестраивает программу в фоновой задаче.
    ///
    /// Сборка 66 дней и всех квестов уходит с главного актора,
    /// чтобы старый iPhone не подвисал на перестроении.
    func rebuildProgramInBackground() async {
        let startDate = profile.startDate ?? Date()
        let snapshotProfile = profile
        let snapshotHabits = habits
        let snapshotQuests = quests
        let built = await Task.detached(priority: .userInitiated) {
            ProgramBuilder.build(
                profile: snapshotProfile,
                habits: snapshotHabits,
                startDate: startDate,
                oldQuests: snapshotQuests
            )
        }.value
        applyRebuiltProgram(built)
    }

    /// Применяет собранную программу и пересчитывает игровое состояние.
    private func applyRebuiltProgram(_ built: ProgramBuilder.Result) {
        program = built.program
        quests = built.quests
        // Пересчитываем состояние под новый набор квестов.
        gameState.completedDays = Array(Set(quests.filter { $0.completed }.map { $0.day })).sorted()
        gameState.streak = GameEngine.computeStreak(completedDays: gameState.completedDays, upTo: currentProgramDay)
        gameState.bestStreak = max(gameState.bestStreak, gameState.streak)
        GameEngine.refreshLevel(&gameState)
    }

    /// Завершает онбординг: фиксирует дату старта, строит программу и создаёт квесты.
    func completeOnboarding() {
        profile.startDate = Date()
        profile.onboardingCompleted = true
        if profile.startDate == nil {
            profile.startDate = Date()
        }
        rebuildProgram()
        gameState.currentDay = 1
        lastEvaluatedDay = 0
        refreshTodayCard()
        save()
    }

    // MARK: - Дни и пропуски

    /// Проверяет пропущенные дни между прошлой проверкой и сегодня.
    func syncDays() {
        guard profile.onboardingCompleted, program.startDate != nil else { return }
        let today = program.day(for: Date()) ?? lastEvaluatedDay
        guard today > lastEvaluatedDay else { return }
        for day in (lastEvaluatedDay + 1)...today {
            if !gameState.completedDays.contains(day) {
                GameEngine.missDay(day: day, state: &gameState)
                if HardMode.shouldReset(missedDay: day, hardModeEnabled: profile.hardMode) {
                    gameState = HardMode.resetProgram(gameState)
                }
            }
        }
        lastEvaluatedDay = today
        gameState.currentDay = max(gameState.currentDay, today)
        save()
    }

    // MARK: - Дневник

    /// Добавляет запись в дневник. Закрывает дневниковый квест дня, если он есть.
    func addJournalEntry(text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let day = currentProgramDay
        gameState.journal.insert(JournalEntry(date: Date(), day: day, text: trimmed), at: 0)
        completeJournalQuestIfNeeded(day: day)
        save()
    }

    /// Удаляет запись дневника.
    func deleteJournalEntry(id: UUID) {
        gameState.journal.removeAll { $0.id == id }
        save()
    }

    /// Закрывает квест «Дневник вечером», если такой есть на этот день.
    private func completeJournalQuestIfNeeded(day: Int) {
        guard let habit = habits.first(where: { $0.title.contains("Дневник") }) else { return }
        guard let index = quests.firstIndex(where: { $0.habitId == habit.id && $0.day == day && !$0.completed }) else { return }
        let quest = quests[index]
        let gained = GameEngine.completeQuest(habit: habit, day: quest.day, state: &gameState)
        quests[index].completed = true
        quests[index].completedDate = Date()
        quests[index].xp = gained
    }

    // MARK: - Карточки

    /// Обновляет мотивационную карточку дня.
    func refreshTodayCard() {
        todayCard = SeedData.pickCard(excluding: shownCardIds)
    }

    /// Кнопка «Ещё одна» — новая случайная карточка.
    func nextCard() {
        shownCardIds.append(todayCard.id)
        if shownCardIds.count > 30 {
            shownCardIds.removeFirst(shownCardIds.count - 30)
        }
        todayCard = SeedData.pickCard(excluding: shownCardIds)
        save()
    }

    // MARK: - Инструменты

    /// Начисляет XP за завершённую сессию фокуса.
    func addFocusSession(minutes: Int, cycles: Int) {
        let xp = minutes / 5
        toolState.focusSessions.append(FocusSession(workMinutes: minutes, completedCycles: cycles, xpAwarded: xp))
        toolState.focusMinutesToday += minutes
        gameState.xp += xp
        GameEngine.refreshLevel(&gameState)
        save()
    }

    /// Начисляет XP за завершённую сессию медитации.
    func addMeditationSession(minutes: Int, cycles: Int) {
        let xp = cycles * 5
        toolState.meditationSessions.append(MeditationSession(cycles: cycles, minutes: minutes))
        gameState.xp += xp
        GameEngine.refreshLevel(&gameState)
        save()
    }

    /// Добавляет приём пищи.
    func addCalorieEntry(name: String, calories: Int) {
        toolState.calorieEntries.append(CalorieEntry(name: name, calories: calories))
        save()
    }

    /// Удаляет приём пищи.
    func deleteCalorieEntry(id: UUID) {
        toolState.calorieEntries.removeAll { $0.id == id }
        save()
    }

    /// Добавляет книгу.
    func addBook(_ book: BookNote) {
        toolState.books.append(book)
        save()
    }

    /// Обновляет книгу.
    func updateBook(_ book: BookNote) {
        if let index = toolState.books.firstIndex(where: { $0.id == book.id }) {
            toolState.books[index] = book
        }
        save()
    }

    /// Отмечает книгу прочитанной и начисляет XP.
    func finishBook(id: UUID) {
        guard let index = toolState.books.firstIndex(where: { $0.id == id }) else { return }
        var book = toolState.books[index]
        guard book.status != .finished else { return }
        book.status = .finished
        book.finishedDate = Date()
        let alreadyAwarded = book.xpAwarded > 0
        book.xpAwarded = 30
        toolState.books[index] = book
        if !alreadyAwarded {
            gameState.xp += 30
            GameEngine.refreshLevel(&gameState)
        }
        save()
    }

    /// Удаляет книгу.
    func deleteBook(id: UUID) {
        toolState.books.removeAll { $0.id == id }
        save()
    }

    // MARK: - Экспорт и импорт

    /// JSON-выгрузка для «Поделиться».
    func exportJSONString() -> String {
        Persistence.exportJSON(makeSaveData())
    }

    /// CSV-выгрузка прогресса.
    func exportCSVString() -> String {
        Persistence.exportCSV(state: gameState, quests: quests, habits: habits)
    }

    /// Импорт из JSON-строки (восстановление прогресса).
    func importJSONString(_ text: String) -> Bool {
        guard let save = Persistence.importJSON(text) else { return false }
        profile = save.profile
        gameState = save.gameState
        program = save.program
        habits = save.habits
        quests = save.quests
        toolState = save.toolState
        settings = save.settings
        shownCardIds = save.shownCardIds
        lastEvaluatedDay = save.lastEvaluatedDay
        healthMetrics = save.healthMetrics
        healthSettings = save.healthSettings
        exerciseSessions = save.exerciseSessions
        calorieCache = save.calorieCache
        aiSettings = save.aiSettings
        bookInsightCache = save.bookInsightCache ?? []
        dailyQuote = save.dailyQuote
        save()
        return true
    }

    /// Текущие данные в виде SaveData.
    func makeSaveData() -> SaveData {
        SaveData(
            profile: profile,
            gameState: gameState,
            program: program,
            habits: habits,
            quests: quests,
            toolState: toolState,
            settings: settings,
            shownCardIds: shownCardIds,
            lastEvaluatedDay: lastEvaluatedDay,
            healthMetrics: healthMetrics,
            healthSettings: healthSettings,
            exerciseSessions: exerciseSessions,
            calorieCache: calorieCache,
            aiSettings: aiSettings,
            bookInsightCache: bookInsightCache,
            dailyQuote: dailyQuote
        )
    }

    // MARK: - Виджет

    /// Публикует сводку для виджета через общий UserDefaults (App Group).
    func publishWidgetSnapshot() {
        guard let defaults = Persistence.sharedDefaults else { return }
        // В экономичном режиме виджет обновляется реже: реже пробуждается расширение.
        if AppPerformance.shared.economyMode {
            if let last = lastWidgetPublish, Date().timeIntervalSince(last) < 900 {
                return
            }
        }
        let summary = WidgetSnapshot(
            day: currentProgramDay,
            streak: gameState.streak,
            level: gameState.level,
            xp: gameState.xp,
            done: todayQuests.filter { $0.completed }.count,
            total: todayQuests.count,
            title: profile.name.isEmpty ? "Герой" : profile.name
        )
        if let data = try? JSONEncoder().encode(summary) {
            // Не публикуем, если данные не изменились: расширение не будится зря.
            if let previous = lastWidgetSnapshot, previous == summary { return }
            defaults.set(data, forKey: WidgetSnapshot.key)
            lastWidgetSnapshot = summary
        }
        lastWidgetPublish = Date()
    }

    /// Время последней публикации снимка для виджета.
    private var lastWidgetPublish: Date?
    /// Последний опубликованный снимок — чтобы не писать те же данные повторно.
    private var lastWidgetSnapshot: WidgetSnapshot?
}

/// Сводка для виджета.
struct WidgetSnapshot: Codable, Equatable {
    static let key = "widget.snapshot.v1"

    var day: Int = 1
    var streak: Int = 0
    var level: Int = 1
    var xp: Int = 0
    var done: Int = 0
    var total: Int = 0
    var title: String = ""
}
