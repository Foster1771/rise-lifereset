import Foundation
import SwiftUI

/// Экран «Библиотека книг»: каталог, поиск, фильтр по разделу.
struct BookLibraryView: View {
    @Environment(Store.self) private var store
    @State private var query = ""
    @State private var section: BookSection? = nil
    @State private var showAnalyzer = false
    /// Отфильтрованный список считается один раз на изменение запроса,
    /// а не на каждом перерисовывании экрана.
    @State private var books: [BookSummary] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                quoteCard
                controls
                sectionCovers
                catalog
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Конспекты книг")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: searchKey) {
            books = BookCatalog.search(query, section: section)
        }
        .economySafeAnimation()
        .sheet(isPresented: $showAnalyzer) {
            NavigationStack {
                BookAnalyzerView()
            }
        }
    }

    /// Ключ пересчёта списка: запрос + выбранный раздел.
    private var searchKey: String {
        "\(query)|\(section?.rawValue ?? "-")"
    }

    // MARK: - Цитата дня

    private var quoteCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "quote.opening")
                        .foregroundStyle(Theme.accent)
                    Text("Цитата дня")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if store.dailyQuote?.isGenerated == true {
                        InfoBadge(text: "DeepSeek")
                    }
                }
                Text(store.quoteOfDay().text)
                    .font(.body)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("— \(store.quoteOfDay().author)")
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                Button {
                    Task { await requestQuote() }
                } label: {
                    Label("Новая цитата через DeepSeek", systemImage: "wand.and.stars")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func requestQuote() async {
        guard store.aiSettings.networkEnabled else {
            store.lastErrorMessage = "Сеть выключена. Включи её в настройках, чтобы запросить цитату."
            return
        }
        do {
            _ = try await store.requestDailyQuote()
        } catch BookAIError.noKey {
            store.lastErrorMessage = "Добавь ключ DeepSeek, чтобы получать новые цитаты. Пока доступен встроенный набор."
        } catch {
            store.lastErrorMessage = "Не удалось получить цитату. Показан встроенный набор."
        }
    }

    // MARK: - Управление каталогом

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            LabeledField(title: "Поиск", placeholder: "Название или автор", text: $query)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    sectionChip(title: "Все", active: section == nil) { section = nil }
                    ForEach(BookSection.allCases) { item in
                        sectionChip(
                            title: "\(item.title) · \(BookCatalog.sectionCounts[item] ?? 0)",
                            active: section == item
                        ) {
                            section = (section == item) ? nil : item
                        }
                    }
                }
            }
            PrimaryButton(title: "Разобрать любую книгу", icon: "wand.and.stars") {
                showAnalyzer = true
            }
        }
    }

    private func sectionChip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button {
            action()
        } label: {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(active ? Color.black : Theme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(active ? Theme.accent : Theme.surfaceAlt, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Обложки разделов

    private var sectionCovers: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Разделы", subtitle: "Выбери направление мышления")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(BookSection.allCases) { item in
                        NavigationLink {
                            BookSectionView(section: item)
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Image(item.coverAssetName)
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                                    .frame(width: 120, height: 180)
                                    .clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                Text(item.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(BookCatalog.sectionCounts[item] ?? 0) книг")
                                    .font(.caption2)
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: - Каталог

    private var catalog: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Книги", subtitle: "\(books.count) в каталоге")
            if books.isEmpty {
                Text("Ничего не найдено. Попробуй другой запрос или сбрось фильтр раздела.")
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            } else {
                ForEach(books) { book in
                    NavigationLink {
                        BookDetailView(book: book)
                    } label: {
                        BookRow(book: book)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// Строка книги в каталоге: обложка-заглушка, название, автор, раздел.
struct BookRow: View {
    let book: BookSummary

    var body: some View {
        HStack(spacing: 12) {
            BookCoverPlaceholder(book: book)
                .frame(width: 58, height: 86)
            VStack(alignment: .leading, spacing: 4) {
                Text(book.title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)
                Text(book.author)
                    .font(.caption)
                    .foregroundStyle(Theme.textSecondary)
                HStack(spacing: 6) {
                    Image(systemName: book.section.icon)
                        .font(.caption2)
                    Text(book.section.title)
                        .font(.caption2)
                }
                .foregroundStyle(Theme.accent)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(10)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

/// Обложка-заглушка: цветной градиент по хэшу названия и инициалы автора.
struct BookCoverPlaceholder: View {
    let book: BookSummary

    var body: some View {
        ZStack {
            if AppPerformance.shared.gradientsEnabled {
                LinearGradient(
                    colors: gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                gradientColors.first ?? Theme.accent
            }
            VStack(spacing: 2) {
                Text(book.authorInitials)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                Text(book.title)
                    .font(.system(size: 7))
                    .foregroundStyle(.white.opacity(0.85))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .padding(.horizontal, 4)
            }
            .padding(4)
        }
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    /// Цвета градиента выбираются по хэшу названия — стабильно для одной книги.
    private var gradientColors: [Color] {
        let hash = abs(book.title.unicodeScalars.reduce(0) { $0 &* 31 &+ Int($1.value) })
        let hue = Double(hash % 360) / 360.0
        let first = Color(hue: hue, saturation: 0.55, brightness: 0.45)
        let second = Color(hue: (hue + 0.12).truncatingRemainder(dividingBy: 1.0), saturation: 0.75, brightness: 0.85)
        return [first, second]
    }
}

/// Экран раздела каталога.
struct BookSectionView: View {
    let section: BookSection

    private var books: [BookSummary] {
        BookCatalog.books(in: section)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Image(section.coverAssetName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(height: 200)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                SectionHeader(title: section.title, subtitle: "\(books.count) книг")
                ForEach(books) { book in
                    NavigationLink {
                        BookDetailView(book: book)
                    } label: {
                        BookRow(book: book)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle(section.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Экран книги: пересказ, ключевые идеи, практическое действие.
struct BookDetailView: View {
    @Environment(Store.self) private var store
    let book: BookSummary
    @State private var added = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                summaryBlock
                ideasBlock
                actionBlock
                addButton
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            BookCoverPlaceholder(book: book)
                .frame(width: 120, height: 180)
            Text(book.title)
                .font(.title2.weight(.bold))
                .foregroundStyle(Theme.textPrimary)
            Text(book.author)
                .font(.subheadline)
                .foregroundStyle(Theme.textSecondary)
            InfoBadge(text: book.section.title)
        }
    }

    private var summaryBlock: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Краткий пересказ", subtitle: "Своими словами")
                Text(book.summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var ideasBlock: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Ключевые идеи", subtitle: nil)
                ForEach(book.keyIdeas, id: \.self) { idea in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "circle.fill")
                            .font(.system(size: 6))
                            .foregroundStyle(Theme.accent)
                            .padding(.top, 6)
                        Text(idea)
                            .font(.subheadline)
                            .foregroundStyle(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var actionBlock: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                SectionHeader(title: "Практическое действие", subtitle: "Сделай это сегодня")
                Text(book.action)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var addButton: some View {
        PrimaryButton(
            title: added ? "Добавлено в конспекты (+30 опыта)" : "Добавить в конспекты (+30 опыта)",
            icon: added ? "checkmark" : "plus",
            isEnabled: !added
        ) {
            _ = store.addLibraryBook(book)
            added = true
        }
    }
}

/// Экран «Разобрать любую книгу»: запрос к DeepSeek.
struct BookAnalyzerView: View {
    @Environment(Store.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var author = ""
    @State private var insight: BookInsight? = nil
    @State private var isLoading = false
    @State private var errorMessage: String? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeader(title: "Название книги", subtitle: "Анализ делает DeepSeek с веб-поиском")
                        LabeledField(title: "Название", placeholder: "Например, Искусство любить", text: $title)
                        LabeledField(title: "Автор (необязательно)", placeholder: "Эрих Фромм", text: $author)
                        PrimaryButton(title: isLoading ? "Запрос…" : "Разобрать", icon: "wand.and.stars", isEnabled: !title.isEmpty && !isLoading) {
                            Task { await analyze() }
                        }
                    }
                }

                if let message = errorMessage {
                    CardContainer {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(message)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                            SecondaryButton(title: "Закрыть", icon: "xmark") {
                                errorMessage = nil
                            }
                        }
                    }
                }

                if let insight {
                    CardContainer {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeader(title: insight.title.isEmpty ? "Разбор" : insight.title, subtitle: "Источник: DeepSeek")
                            Text(insight.summary)
                                .font(.subheadline)
                                .foregroundStyle(Theme.textPrimary)
                                .fixedSize(horizontal: false, vertical: true)
                            if !insight.keyIdeas.isEmpty {
                                Text("Ключевые идеи")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                ForEach(insight.keyIdeas, id: \.self) { idea in
                                    Text("• \(idea)")
                                        .font(.subheadline)
                                        .foregroundStyle(Theme.textPrimary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            if !insight.action.isEmpty {
                                Text("Действие")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                Text(insight.action)
                                    .font(.subheadline)
                                    .foregroundStyle(Theme.textPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            if !insight.sources.isEmpty {
                                Text("Источники")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                ForEach(insight.sources, id: \.self) { link in
                                    LinkButton(title: link, url: link)
                                }
                            }
                        }
                    }
                }

                CardContainer {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Без ключа DeepSeek работает встроенная библиотека: \(BookCatalog.allBooks.count) книг с пересказами.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                        Text("Сеть по умолчанию выключена — запрос уходит только по твоей команде.")
                            .font(.caption)
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .navigationTitle("Разобрать книгу")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Готово") { dismiss() }
            }
        }
    }

    private func analyze() async {
        errorMessage = nil
        isLoading = true
        defer { isLoading = false }
        do {
            insight = try await store.requestBookInsight(title: title, author: author)
        } catch BookAIError.noKey {
            errorMessage = "Добавь ключ DeepSeek в разделе «Тренировки» — и разбор любой книги станет доступен. До этого работает встроенная библиотека."
        } catch BookAIError.disabled {
            errorMessage = "Сеть выключена. Включи её в настройках, чтобы отправлять запросы."
        } catch BookAIError.unauthorized {
            errorMessage = "Ключ DeepSeek отклонён. Проверь ключ в разделе «Тренировки»."
        } catch BookAIError.rateLimited {
            errorMessage = "Слишком много запросов. Попробуй позже."
        } catch {
            errorMessage = "Не удалось получить разбор. Встроенная библиотека доступна всегда."
        }
    }
}
