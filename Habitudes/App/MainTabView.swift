import SwiftUI

struct MainTabView: View {
    var body: some View {
        TabView {
            TodayView()
                .tabItem { Label("Aujourd’hui", systemImage: "sun.max") }
            HabitListView()
                .tabItem { Label("Habitudes", systemImage: "list.bullet") }
            StatsView()
                .tabItem { Label("Bilan", systemImage: "chart.bar") }
        }
    }
}
