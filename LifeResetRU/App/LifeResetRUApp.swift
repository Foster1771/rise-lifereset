import SwiftUI

/// Точка входа приложения.
@main
struct LifeResetRUApp: App {
    @State private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(store)
        }
    }
}
