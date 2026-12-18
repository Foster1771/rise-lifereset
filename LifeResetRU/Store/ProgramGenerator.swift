import Foundation

/// Генератор 10-недельной программы на 66 дней. Чистая логика, без UI.
enum ProgramGenerator {

    /// Строит программу по профилю и выбранным привычкам.
    static func generate(profile: UserProfile, habits: [Habit], startDate: Date = Date()) -> Program {
        let activeHabits = habits.filter { $0.isActive }
        var weeks: [WeekPlan] = []
        for weekNumber in 1...Program.weekCount {
            let intensity = intensityForWeek(weekNumber, base: profile.intensity, progression: true)
            let weekHabits = habitsForWeek(weekNumber, base: activeHabits, intensity: intensity)
            weeks.append(
                WeekPlan(
                    id: UUID(),
                    week: weekNumber,
                    habits: weekHabits,
                    intensity: intensity,
                    focus: focusForWeek(weekNumber)
                )
            )
        }
        var program = Program(weeks: weeks)
        program.startDate = startDate
        program.totalDays = Program.totalProgramDays
        return program
    }

    /// Интенсивность недели с прогрессией: первые недели легче, последние — сложнее.
    static func intensityForWeek(_ week: Int, base: Intensity, progression: Bool) -> Intensity {
        guard progression else { return base }
        switch week {
        case 1...2: return .easy
        case 3...6: return base == .hard ? .medium : base
        case 7...10: return base == .easy ? .medium : (base == .medium ? .hard : .hard)
        default: return base
        }
    }

    /// Привычки, входящие в конкретную неделю.
    /// Привычки с областью «только текущая неделя» попадают только в первую неделю.
    static func habitsForWeek(_ week: Int, base: [Habit], intensity: Intensity) -> [Habit] {
        var result: [Habit] = []
        for habit in base {
            var copy = habit
            copy.intensity = intensity
            if habit.scope == .currentWeek && week != 1 { continue }
            result.append(copy)
        }
        return result
    }

    /// Фокус недели — короткий текст для экрана «Неделя».
    static func focusForWeek(_ week: Int) -> String {
        let focuses = [
            "Запуск: настройка режима и базовые привычки",
            "Режим сна и вода — фундамент восстановления",
            "Движение: спорт, прогулки, активность",
            "Питание и регулярность",
            "Учёба и конспекты",
            "Фокус и экранное время",
            "Уверенность: сложные квесты",
            "Серия: 30+ дней подряд",
            "Итоги и рефлексия",
            "Финал: закрепление привычки"
        ]
        let index = min(focuses.count - 1, max(0, week - 1))
        return focuses[index]
    }

    /// Создаёт квесты на все 66 дней программы.
    static func makeQuests(program: Program, habits: [Habit]) -> [Quest] {
        var quests: [Quest] = []
        for day in 1...Program.totalProgramDays {
            let week = GameEngine.week(forDay: day)
            guard let plan = program.week(week) else { continue }
            for habit in plan.habits where habit.isActive {
                guard includesOnDay(habit, day: day) else { continue }
                // Квесты по показателям здоровья получают метрику.
                // Цель берётся из привычки: 8000 шагов, 7+ часов сна, 400 ккал.
                let target: Double = habit.healthMetric == nil ? habit.targetValue : habit.targetValue
                quests.append(
                    Quest(
                        id: UUID(),
                        habitId: habit.id,
                        day: day,
                        week: week,
                        targetValue: target,
                        isBoolean: habit.kind == .boolean,
                        completed: false,
                        completedDate: nil,
                        xp: 0,
                        metric: habit.healthMetric,
                        progress: 0
                    )
                )
            }
        }
        return quests
    }

    /// Попадает ли привычка с частотой timesPerWeek в заданный день.
    static func includesOnDay(_ habit: Habit, day: Int) -> Bool {
        if habit.isDaily { return true }
        let perWeek = max(1, min(Program.daysPerWeek, habit.timesPerWeek))
        if perWeek >= Program.daysPerWeek { return true }
        let index = (day - 1) % Program.daysPerWeek
        let step = Double(Program.daysPerWeek) / Double(perWeek)
        let current = floor(Double(index) / step)
        let previous = index == 0 ? -1.0 : floor(Double(index - 1) / step)
        return current != previous
    }

    /// Квесты конкретного дня.
    static func quests(forDay day: Int, from quests: [Quest]) -> [Quest] {
        quests.filter { $0.day == day }
    }

    /// Квесты конкретной недели.
    static func quests(forWeek week: Int, from quests: [Quest]) -> [Quest] {
        quests.filter { $0.week == week }
    }
}
