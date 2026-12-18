import Foundation

/// Чистая сборка программы и квестов вне главного актора.
///
/// Вынесено отдельно, чтобы тяжёлое перестроение программы
/// (10 недель, 66 дней, все привычки) можно было посчитать
/// в фоновой задаче и не блокировать интерфейс на слабых iPhone.
enum ProgramBuilder {

    /// Результат сборки: новая программа и новые квесты.
    struct Result: Sendable {
        var program: Program
        var quests: [Quest]
    }

    /// Строит программу и квесты, сохраняя отметки выполнения.
    ///
    /// Функция чистая и не зависит от UI, поэтому её можно вызывать
    /// из `Task.detached` без опасений за изоляцию акторов.
    static func build(
        profile: UserProfile,
        habits: [Habit],
        startDate: Date,
        oldQuests: [Quest],
        now: Date = Date()
    ) -> Result {
        let newProgram = ProgramGenerator.generate(profile: profile, habits: habits, startDate: startDate)
        // Ключ — строка, потому что кортеж (UUID, Int) не является Hashable.
        let oldCompletions = Set(
            oldQuests.filter { $0.completed }.map { "\($0.habitId.uuidString)-\($0.day)" }
        )
        var newQuests = ProgramGenerator.makeQuests(program: newProgram, habits: habits)
        for index in newQuests.indices {
            let key = "\(newQuests[index].habitId.uuidString)-\(newQuests[index].day)"
            if oldCompletions.contains(key) {
                newQuests[index].completed = true
                newQuests[index].completedDate = now
            }
        }
        return Result(program: newProgram, quests: newQuests)
    }
}
