import SwiftUI

/// Корневой экран: онбординг или основное приложение.
struct RootView: View {
    @Environment(Store.self) private var store

    var body: some View {
        Group {
            if store.profile.onboardingCompleted {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .task {
            store.load()
        }
        .screenBackground()
    }
}

/// Основная навигация: шесть разделов.
struct MainTabView: View {
    @Environment(Store.self) private var store
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            NavigationStack {
                HomeView()
            }
            .tabItem { Label("Сегодня", systemImage: "sun.max.fill") }
            .tag(0)

            NavigationStack {
                WeekBoardView()
            }
            .tabItem { Label("Неделя", systemImage: "calendar") }
            .tag(1)

            NavigationStack {
                HealthView()
            }
            .tabItem { Label("Здоровье", systemImage: "heart.text.square.fill") }
            .tag(2)

            NavigationStack {
                TrainingView()
            }
            .tabItem { Label("Тренировки", systemImage: "figure.run") }
            .tag(3)

            NavigationStack {
                ToolsView()
            }
            .tabItem { Label("Инструменты", systemImage: "hammer.fill") }
            .tag(4)

            NavigationStack {
                ProfileView()
            }
            .tabItem { Label("Профиль", systemImage: "person.crop.circle.fill") }
            .tag(5)
        }
        .tint(Theme.accent)
    }
}
