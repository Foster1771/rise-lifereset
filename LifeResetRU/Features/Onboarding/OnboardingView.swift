import SwiftUI
import LocalAuthentication

/// Пошаговая анкета для настройки программы.
struct OnboardingView: View {
    @Environment(Store.self) private var store

    @State private var step: OnboardingStep = .welcome
    @State private var draft = UserProfile()
    @State private var selectedHabits: [Habit] = []
    @State private var editingHabit: Habit?
    @State private var showCustomHabit = false
    @State private var customHabitTitle = ""
    @State private var biometricStatus: String?
    @State private var wantsCommitment: Bool?
    @State private var showNamePrompt = false

    private let maxHabits = 12

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                OnboardingProgress(current: step.rawValue + 1, total: step.total)

                switch step {
                case .welcome: welcomeStep
                case .gender: genderStep
                case .mood: moodStep
                case .motivation: motivationStep
                case .character: characterStep
                case .age: ageStep
                case .heroMoment: heroMomentStep
                case .dailyDriver: dailyDriverStep
                case .badHabits: badHabitsStep
                case .promise: promiseStep
                case .goal: goalStep
                case .distractionHours: distractionStep
                case .hourlyRate: hourlyRateStep
                case .habitTheory: theoryStep
                case .sports: sportsStep
                case .screenAndStudy: screenAndStudyStep
                case .habitSelection: habitSelectionStep
                case .habitConfig: habitConfigStep
                case .intensity: intensityStep
                case .hardMode: hardModeStep
                case .commitment: commitmentStep
                case .final: finalStep
                }

                navigationButtons
            }
            .padding(20)
            .padding(.bottom, 40)
        }
        .scrollDismissesKeyboard(.interactively)
        .sheet(item: $editingHabit) { habit in
            HabitEditorView(habit: habit) { updated in
                apply(updated)
                editingHabit = nil
            }
        }
        .sheet(isPresented: $showCustomHabit) {
            CustomHabitSheet(title: $customHabitTitle) { newHabit in
                if let newHabit {
                    addHabit(newHabit)
                }
                showCustomHabit = false
            }
            .presentationDetents([.medium])
        }
    }

    // MARK: - Шаги

    private var welcomeStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "sun.max.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(Color.black, in: Circle())
                Text("Rise")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Theme.textPrimary)
            }
            OnboardingTitle(
                title: "Привет! Как тебя зовут?",
                subtitle: "66 дней. Один честный шаг в день. Начнём с имени."
            )
            TextField("Твоё имя", text: $draft.name)
                .textFieldStyle(.plain)
                .padding(14)
                .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                        .stroke(Theme.border, lineWidth: 1)
                )
                .foregroundStyle(Theme.textPrimary)
                .submitLabel(.done)
                .accessibilityLabel("Имя")
            Text("Имя используется только внутри приложения — никакой регистрации и серверов.")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var genderStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Твой пол", subtitle: "Нужен для расчёта калорий и рекомендаций по нагрузке.")
            ForEach(Gender.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    isSelected: draft.gender == option,
                    action: { draft.gender = option }
                )
                .onTapGesture { draft.gender = option }
            }
        }
    }

    private var moodStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Как бы ты описал свою жизнь сейчас?", subtitle: "От этого зависит, с чего начнём программу.")
            ForEach(LifeMood.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    subtitle: option.subtitle,
                    isSelected: draft.mood == option,
                    action: { draft.mood = option }
                )
                .onTapGesture { draft.mood = option }
            }
        }
    }

    private var motivationStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Главная мотивация", subtitle: "Что ты хочешь получить в первую очередь?")
            ForEach(Motivation.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    isSelected: draft.motivation == option,
                    action: { draft.motivation = option }
                )
                .onTapGesture { draft.motivation = option }
            }
        }
    }

    private var characterStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Выбери персонажа", subtitle: "От него зависит подача и акцент в статистике.")
            ForEach(Character.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    subtitle: option.subtitle,
                    icon: option == .warrior ? "shield.fill" : (option == .scholar ? "sparkles" : "person.fill"),
                    isSelected: draft.character == option,
                    action: { draft.character = option }
                )
                .onTapGesture { draft.character = option }
            }
            if draft.character == .custom {
                TextField("Название персонажа", text: $draft.customCharacterName)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                    .foregroundStyle(Theme.textPrimary)
            }
        }
    }

    private var ageStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle(title: "Сколько тебе лет?", subtitle: "Возраст влияет на расчёт калорий и безопасную нагрузку.")
            Stepper(value: $draft.age, in: 14...90, step: 1) {
                HStack {
                    Text("Возраст").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(draft.age)").font(.title3.weight(.bold)).foregroundStyle(Theme.accent)
                }
            }
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))

            Stepper(value: $draft.heightCm, in: 140...210, step: 1) {
                HStack {
                    Text("Рост").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(Int(draft.heightCm)) см").font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
                }
            }
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))

            Stepper(value: $draft.weightKg, in: 35...180, step: 1) {
                HStack {
                    Text("Вес").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(Int(draft.weightKg)) кг").font(.subheadline.weight(.bold)).foregroundStyle(Theme.accent)
                }
            }
            .padding(14)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        }
    }

    private var heroMomentStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Когда ты последний раз чувствовал себя главным героем?", subtitle: "Мы найдём точку, с которой начнём.")
            ForEach(HeroMoment.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    isSelected: draft.heroMoment == option,
                    action: { draft.heroMoment = option }
                )
                .onTapGesture { draft.heroMoment = option }
            }
        }
    }

    private var dailyDriverStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Что тебя двигает каждый день?", subtitle: "Это станет твоим главным мотивом в карточках.")
            ForEach(DailyDriver.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    isSelected: draft.dailyDriver == option,
                    action: { draft.dailyDriver = option }
                )
                .onTapGesture { draft.dailyDriver = option }
            }
        }
    }

    private var badHabitsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Вредные привычки", subtitle: "Отметь всё, что хочешь убрать. Можно выбрать несколько.")
            ForEach(BadHabit.allCases) { option in
                MultiChoiceRow(
                    title: option.title,
                    icon: "exclamationmark.circle",
                    isSelected: draft.badHabits.contains(option)
                )
                .onTapGesture { toggleBadHabit(option) }
            }
        }
    }

    private var promiseStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: OnboardingCopy.promiseTitle, subtitle: "Вот что произойдёт, если ты пройдёшь 66 дней.")
            ForEach(OnboardingCopy.promisePoints, id: \.title) { point in
                CardContainer {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: point.icon)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 38, height: 38)
                            .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(point.title)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(point.text)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            Text("Это не магия. Это 66 дней последовательных решений, которые складываются в новую личность.")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var goalStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Конечная цель", subtitle: "Куда ты идёшь в эти 66 дней?")
            ForEach(LifeGoal.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    isSelected: draft.lifeGoal == option,
                    action: { draft.lifeGoal = option }
                )
                .onTapGesture { draft.lifeGoal = option }
            }
        }
    }

    private var distractionStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle(title: "Сколько часов в неделю уходит на отвлечения?", subtitle: "Сериалы, соцсети, игры, сон в дни, когда нужно работать.")
            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("\(Int(draft.distractionHoursPerWeek)) ч в неделю")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Spacer()
                        Text("≈ \(Int(draft.distractionHoursPerWeek * 4.33)) ч в месяц")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Slider(value: $draft.distractionHoursPerWeek, in: 0...40, step: 1)
                        .tint(Theme.accent)
                        .accessibilityLabel("Часов отвлечений в неделю")
                        .accessibilityValue("\(Int(draft.distractionHoursPerWeek))")
                }
            }
        }
    }

    private var hourlyRateStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle(title: "Сколько стоит твой час?", subtitle: "Ставка в рублях — чтобы посчитать реальную выгоду.")
            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("\(Int(draft.hourlyRate)) ₽/час")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(Theme.accent)
                        Spacer()
                    }
                    Slider(value: $draft.hourlyRate, in: 100...3000, step: 50)
                        .tint(Theme.accent)
                        .accessibilityLabel("Стоимость часа в рублях")
                        .accessibilityValue("\(Int(draft.hourlyRate))")
                }
            }
            CardContainer {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Если эти часы вернутся тебе")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("За 66 дней: ≈ \(String(format: "%.0f", draft.savedHoursOverProgram)) часов")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                    Text("≈ \(String(format: "%.0f", draft.potentialMonthlySavings)) ₽ в месяц")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Theme.accent)
                    Text("Это верхняя оценка. Реальная выгода — в дисциплине, сне и энергии.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var theoryStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "66 дней = привычка", subtitle: "Почему именно столько.")
            ForEach(OnboardingCopy.theoryPoints, id: \.self) { point in
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Theme.accent)
                    Text(point)
                        .font(.subheadline)
                        .foregroundStyle(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            CardContainer {
                VStack(alignment: .leading, spacing: 6) {
                    Text("10 недель · 66 дней · 1 привычка в день")
                        .font(.headline)
                        .foregroundStyle(Theme.accent)
                    Text("День программы считается от даты старта, которую ты выберешь при фиксации.")
                        .font(.caption)
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var sportsStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Ты занимаешься спортом?", subtitle: "От этого зависит нагрузка в неделю «Движение».")
            ChoiceRow(title: "Да, занимаюсь", isSelected: draft.doesSports) { draft.doesSports = true }
                .onTapGesture { draft.doesSports = true }
            ChoiceRow(title: "Нет, пока не занимаюсь", isSelected: !draft.doesSports) { draft.doesSports = false }
                .onTapGesture { draft.doesSports = false }
            if draft.doesSports {
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Какой вид кардио?").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.textPrimary)
                        ForEach(["Бег", "Ходьба", "Плавание", "Велосипед", "Другое"], id: \.self) { option in
                            MultiChoiceRow(title: option, isSelected: draft.cardioType == option)
                                .onTapGesture { draft.cardioType = option }
                        }
                    }
                }
            }
        }
    }

    private var screenAndStudyStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Экранное время и учёба", subtitle: "Два вопроса, которые сильно влияют на программу.")
            Text("Ограничивать ли экранное время?")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            ChoiceRow(title: "Да, ограничивать", isSelected: draft.limitsScreenTime) { draft.limitsScreenTime = true }
                .onTapGesture { draft.limitsScreenTime = true }
            ChoiceRow(title: "Нет, пока не ограничивать", isSelected: !draft.limitsScreenTime) { draft.limitsScreenTime = false }
                .onTapGesture { draft.limitsScreenTime = false }

            Text("Ты строго относишься к учёбе?")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
            ChoiceRow(title: "Да, дисциплина есть", isSelected: draft.strongStudyDiscipline) { draft.strongStudyDiscipline = true }
                .onTapGesture { draft.strongStudyDiscipline = true }
            ChoiceRow(title: "Пока нет", isSelected: !draft.strongStudyDiscipline) { draft.strongStudyDiscipline = false }
                .onTapGesture { draft.strongStudyDiscipline = false }
        }
    }

    private var habitSelectionStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                OnboardingTitle(title: "Выбери привычки", subtitle: "Не больше 12 — иначе программу не выдержать.")
                Spacer(minLength: 0)
            }
            HStack {
                Text("\(selectedHabits.count)/\(maxHabits)")
                    .font(.headline)
                    .foregroundStyle(selectedHabits.count >= maxHabits ? Theme.accentSoft : Theme.accent)
                Spacer()
                Button {
                    showCustomHabit = true
                } label: {
                    Label("Своя привычка", systemImage: "plus.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
            }
            ForEach(SeedData.habitCatalog) { habit in
                MultiChoiceRow(
                    title: habit.title,
                    icon: habit.icon,
                    isSelected: selectedHabits.contains { $0.id == habit.id }
                )
                .onTapGesture { toggleHabit(habit) }
            }
        }
    }

    private var habitConfigStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Настрой привычки", subtitle: "Частота, объём и цель. Можно пропустить — вернёшься позже в разделе «Неделя».")
            if selectedHabits.isEmpty {
                Text("Привычки не выбраны. Вернись на шаг назад и добавь хотя бы одну.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
            ForEach(selectedHabits) { habit in
                Button {
                    editingHabit = habit
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: habit.icon)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 34, height: 34)
                            .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(habit.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(summary(for: habit))
                                .font(.caption)
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "slider.horizontal.3")
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var intensityStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Интенсивность", subtitle: "Сколько нагрузки ты готов взять на себя.")
            ForEach(Intensity.allCases) { option in
                ChoiceRow(
                    title: option.title,
                    subtitle: option.subtitle,
                    isSelected: draft.intensity == option,
                    action: { draft.intensity = option }
                )
                .onTapGesture { draft.intensity = option }
            }
            CardContainer {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Прогрессия")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Первые 2 недели программа идёт в режиме «Легко», дальше сложность растёт по выбранному уровню. Так новичок не срывается на третий день.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var hardModeStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Жёсткий режим", subtitle: "Для тех, кому нужна жёсткая рамка.")
            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle(isOn: $draft.hardMode) {
                        Text("Включить жёсткий режим")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .tint(Theme.accent)
                    ForEach(HardMode.rules, id: \.self) { rule in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(Theme.accent)
                            Text(rule)
                                .font(.footnote)
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            Text("Целевая серия")
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            ForEach([7, 21, 30, 66], id: \.self) { days in
                ChoiceRow(
                    title: "\(days) дней подряд",
                    subtitle: HardMode.streakGoalText(days: days),
                    isSelected: draft.streakGoalDays == days,
                    action: { draft.streakGoalDays = days }
                )
                .onTapGesture { draft.streakGoalDays = days }
            }
        }
    }

    private var commitmentStep: some View {
        VStack(alignment: .leading, spacing: 14) {
            OnboardingTitle(title: "Готов зафиксироваться?", subtitle: "После фиксации начинается День 1 и запускается таймер серии.")
            ChoiceRow(title: "Да, начинаем", subtitle: "Программа стартует сегодня", isSelected: wantsCommitment == true) {
                wantsCommitment = true
            }
            .onTapGesture { wantsCommitment = true }
            ChoiceRow(title: "Пока не готов", subtitle: "Можно вернуться позже и пройти анкету заново", isSelected: wantsCommitment == false) {
                wantsCommitment = false
            }
            .onTapGesture { wantsCommitment = false }

            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Биометрия (необязательно)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    Text("Отпечаток подтверждает, что фиксацию сделал именно ты. Если откажешься или устройство не поддерживает — программа всё равно запустится.")
                        .font(.footnote)
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    SecondaryButton(title: "Подтвердить отпечатком", icon: "faceid") {
                        Task { await authenticate() }
                    }
                    if let biometricStatus {
                        Text(biometricStatus)
                            .font(.caption)
                            .foregroundStyle(Theme.accentSoft)
                    }
                }
            }
        }
    }

    private var finalStep: some View {
        VStack(alignment: .leading, spacing: 16) {
            OnboardingTitle(title: OnboardingCopy.finalText, subtitle: "Коротко о твоей программе.")
            CardContainer {
                VStack(alignment: .leading, spacing: 10) {
                    infoRow(title: "Имя", value: draft.name.isEmpty ? "Герой" : draft.name)
                    infoRow(title: "Персонаж", value: draft.characterTitle)
                    infoRow(title: "Цель", value: draft.lifeGoal.title)
                    infoRow(title: "Интенсивность", value: draft.intensity.title)
                    infoRow(title: "Серия", value: "\(draft.streakGoalDays) дней")
                    infoRow(title: "Жёсткий режим", value: draft.hardMode ? "включён" : "выключен")
                    infoRow(title: "Привычек", value: "\(selectedHabits.count)")
                    infoRow(
                        title: "Дата старта",
                        value: RuDateFormatter.ruDate.string(from: Date())
                    )
                }
            }
            CardContainer {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Твои атрибуты на старте")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(Theme.textPrimary)
                    RadarChart(attributes: GameAttributes(), size: 220)
                }
            }
            Text("Дальше — каждый день: отмечай квесты, следи за серией и копи опыт. Удачи, \(draft.name.isEmpty ? "герой" : draft.name).")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
            Spacer()
            Text(value)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.textPrimary)
        }
    }

    // MARK: - Кнопки навигации

    private var navigationButtons: some View {
        VStack(spacing: 10) {
            if step == .final {
                PrimaryButton(title: "Начать День 1", icon: "flame.fill") {
                    finish()
                }
            } else {
                PrimaryButton(title: "Далее", icon: "arrow.right") {
                    goForward()
                }
                .disabled(!step.canContinue(profile: draft, selectedHabitCount: selectedHabits.count))
                if step != .welcome {
                    SecondaryButton(title: "Назад", icon: "arrow.left") {
                        goBack()
                    }
                }
            }
        }
        .padding(.top, 6)
    }

    private func goForward() {
        guard let next = OnboardingStep(rawValue: step.rawValue + 1) else { return }
        step = next
    }

    private func goBack() {
        guard let previous = OnboardingStep(rawValue: step.rawValue - 1) else { return }
        step = previous
    }

    // MARK: - Действия

    private func toggleBadHabit(_ option: BadHabit) {
        if let index = draft.badHabits.firstIndex(of: option) {
            draft.badHabits.remove(at: index)
        } else {
            draft.badHabits.append(option)
        }
    }

    private func toggleHabit(_ habit: Habit) {
        if let index = selectedHabits.firstIndex(where: { $0.id == habit.id }) {
            selectedHabits.remove(at: index)
        } else if selectedHabits.count < maxHabits {
            selectedHabits.append(habit)
        }
    }

    private func addHabit(_ habit: Habit) {
        guard selectedHabits.count < maxHabits else { return }
        selectedHabits.append(habit)
    }

    private func apply(_ habit: Habit) {
        if let index = selectedHabits.firstIndex(where: { $0.id == habit.id }) {
            selectedHabits[index] = habit
        } else {
            selectedHabits.append(habit)
        }
    }

    private func summary(for habit: Habit) -> String {
        let frequency = habit.isDaily ? "каждый день" : "\(habit.timesPerWeek) раз в неделю"
        return "\(habit.category.title) · \(frequency) · \(habit.targetText)"
    }

    private func authenticate() async {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            biometricStatus = "Биометрия недоступна на этом устройстве. Продолжаем без неё."
            return
        }
        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Подтверди фиксацию программы Rise"
            )
            biometricStatus = success ? "Отпечаток принят. Программа зафиксирована." : "Отпечаток не распознан. Продолжаем без подтверждения."
        } catch {
            biometricStatus = "Биометрия отменена. Продолжаем без подтверждения."
        }
    }

    private func finish() {
        var profile = draft
        profile.onboardingCompleted = true
        store.profile = profile
        store.habits = selectedHabits
        store.settings.hardMode = profile.hardMode
        store.settings.defaultIntensity = profile.intensity
        store.completeOnboarding()
    }
}

/// Формат даты по-русски.
enum RuDateFormatter {
    static let ruDate: Foundation.DateFormatter = {
        let formatter = Foundation.DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMMM yyyy"
        return formatter
    }()
}

/// Диалог создания своей привычки.
struct CustomHabitSheet: View {
    @Binding var title: String
    var onSave: (Habit?) -> Void

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text("Своя привычка")
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                TextField("Например: пить воду перед каждым приёмом пищи", text: $title)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                            .stroke(Theme.border, lineWidth: 1)
                    )
                    .foregroundStyle(Theme.textPrimary)
                PrimaryButton(title: "Добавить") {
                    let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    guard !trimmed.isEmpty else { return }
                    onSave(Habit(title: trimmed, category: .other, kind: .boolean, icon: "sparkles"))
                    title = ""
                }
                Spacer()
            }
            .padding(20)
            .screenBackground()
            .navigationTitle("Новая привычка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { onSave(nil) }
                }
            }
        }
    }
}
