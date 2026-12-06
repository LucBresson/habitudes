import SwiftData
import SwiftUI

struct TodayHabitRow: View {
    var habit: Habit

    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicType
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var impactTick = 0
    @State private var successTick = 0
    @State private var retreatTick = 0

    private var calendar: Calendar { HabitCalendar.french }
    private var today: Date { calendar.startOfDay(for: Date()) }

    private var counts: [Date: Int] { habit.counts(calendar: calendar) }
    private var todayCount: Int { counts[today] ?? 0 }

    private var progress: (done: Int, target: Int) {
        HabitMath.periodProgress(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            on: today,
            calendar: calendar
        )
    }

    private var periodComplete: Bool { progress.done >= progress.target }

    private var buttonComplete: Bool {
        if habit.cadence == .weekly { return todayCount > 0 }
        return todayCount >= habit.goal
    }

    private var streak: Int {
        HabitMath.currentStreak(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            calendar: calendar
        )
    }

    private var subtitle: String {
        French.ligneDuJour(
            cadence: habit.cadence,
            done: progress.done,
            target: progress.target,
            complete: periodComplete,
            streak: streak
        )
    }

    private var showsCount: Bool { habit.cadence == .daily && habit.goal > 1 }

    var body: some View {
        Group {
            if dynamicType.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 12) {
                    link
                    HStack {
                        Spacer()
                        checkButton
                    }
                }
            } else {
                HStack(spacing: 12) {
                    link
                    checkButton
                }
            }
        }
        .accessibilityAction(named: Text(buttonComplete ? "Retirer une validation" : "Valider")) {
            validate()
        }
        .sensoryFeedback(.impact(weight: .light), trigger: impactTick)
        .sensoryFeedback(.success, trigger: successTick)
        .sensoryFeedback(.selection, trigger: retreatTick)
    }

    private var link: some View {
        NavigationLink(value: habit.uuid) {
            HStack(spacing: 12) {
                IconBadge(symbol: habit.symbolName, tint: habit.habitColor.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(habit.name)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Text(subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .accessibilityHint("Affiche le détail")
    }

    private var checkButton: some View {
        Button(action: validate) {
            ZStack {
                Circle()
                    .fill(buttonComplete ? habit.habitColor.color : Color.clear)
                Circle()
                    .strokeBorder(habit.habitColor.color, lineWidth: buttonComplete ? 0 : 1.5)
                mark
            }
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.25), value: buttonComplete)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel(buttonComplete ? "Retirer une validation" : "Valider")
        .accessibilityHint(habit.name)
        .accessibilityValue(buttonComplete ? "Tenu" : French.sur(todayCount, habit.goal))
    }

    @ViewBuilder
    private var mark: some View {
        if buttonComplete {
            Image(systemName: "checkmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(habit.habitColor.onColor)
                .symbolEffect(.bounce, value: todayCount)
        } else if showsCount && todayCount > 0 {
            Text("\(todayCount)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(habit.habitColor.color)
                .contentTransition(.numericText())
        } else {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(habit.habitColor.color)
                .symbolEffect(.bounce, value: todayCount)
        }
    }

    private func validate() {
        let feedback = HabitActions.incrementToday(habit, context: context, habits: habits, calendar: calendar)
        switch feedback {
        case .advance:
            impactTick += 1
        case .complete:
            successTick += 1
        case .retreat:
            retreatTick += 1
        }
    }
}
