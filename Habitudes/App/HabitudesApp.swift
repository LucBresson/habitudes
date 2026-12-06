import SwiftUI
import SwiftData

@main
struct HabitudesApp: App {
    init() {
        UserDefaults.standard.set(["fr"], forKey: "AppleLanguages")
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(\.locale, Locale(identifier: "fr_FR"))
                .environment(\.calendar, HabitCalendar.french)
        }
        .modelContainer(Persistence.container)
    }
}
