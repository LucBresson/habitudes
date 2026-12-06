import SwiftData
import SwiftUI

struct RootView: View {
    @AppStorage("onboarding.done") private var onboardingDone = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if onboardingDone {
                MainTabView()
            } else {
                OnboardingView {
                    onboardingDone = true
                }
            }
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.12), value: onboardingDone)
        .task { await synchronize() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await synchronize() }
        }
    }

    private func synchronize() async {
        let calendar = HabitCalendar.french
        SampleData.seedIfRequested(in: context, calendar: calendar)
        guard let habits = try? context.fetch(FetchDescriptor<Habit>()) else { return }
        let pending = WidgetBridge.consumePending()
        if !pending.isEmpty {
            HabitActions.apply(pending, habits: habits, context: context, calendar: calendar)
        }
        let refreshed = (try? context.fetch(FetchDescriptor<Habit>())) ?? habits
        HabitActions.publish(refreshed, calendar: calendar)
        await ReminderScheduler.reschedule(refreshed)
    }
}
