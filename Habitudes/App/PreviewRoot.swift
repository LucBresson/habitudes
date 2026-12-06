import SwiftUI

struct PreviewRoot<Content: View>: View {
    var empty: Bool = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .modelContainer(empty ? PreviewStore.empty : PreviewStore.container)
            .environment(\.locale, Locale(identifier: "fr_FR"))
            .environment(\.calendar, HabitCalendar.french)
    }
}
