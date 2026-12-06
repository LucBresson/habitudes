import SwiftData
import SwiftUI

struct HabitDetailView: View {
    var habit: Habit

    @Environment(\.modelContext) private var context
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    @State private var showEditor = false
    @State private var selectionTick = 0

    private var calendar: Calendar { HabitCalendar.french }
    private var today: Date { Date() }
    private var counts: [Date: Int] { habit.counts(calendar: calendar) }

    private var current: Int {
        HabitMath.currentStreak(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            calendar: calendar
        )
    }

    private var best: Int {
        HabitMath.bestStreak(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            calendar: calendar
        )
    }

    private var columns: [HeatmapColumn] {
        HabitMath.heatmap(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            today: today,
            calendar: calendar
        )
    }

    private var recentDays: [Date] {
        let start = calendar.startOfDay(for: today)
        return (0..<10).compactMap { offset in
            calendar.date(byAdding: .day, value: -offset, to: start).map { calendar.startOfDay(for: $0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                identity
                stats
                heatmapCard
                history
                Text("Ajoutée le \(French.dateAjout(habit.createdAt, calendar: calendar)).")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 28)
            .columnWidth()
        }
        .background(Color.page)
        .navigationTitle(habit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Button("Modifier") { showEditor = true }
        }
        .sheet(isPresented: $showEditor) {
            HabitEditorView(habit: habit)
        }
        .sensoryFeedback(.selection, trigger: selectionTick)
    }

    private var identity: some View {
        VStack(alignment: .leading, spacing: 14) {
            IconBadge(symbol: habit.symbolName, tint: habit.habitColor.color, size: 64)
            Text(habit.name)
                .font(.system(.largeTitle, design: .serif))
                .foregroundStyle(.primary)
            Text(French.rythme(cadence: habit.cadence, target: habit.goal))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if habit.reminderEnabled {
                Text(reminderLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 8)
    }

    private var reminderLine: String {
        let hour = French.heure(hour: habit.reminderHour, minute: habit.reminderMinute)
        if habit.cadence == .weekly {
            return "Rappel à \(hour), \(Weekdays.summary(habit.reminderWeekdayMask))."
        }
        return "Rappel à \(hour), tous les jours."
    }

    private var stats: some View {
        HStack(spacing: 12) {
            statBlock(title: "Série", value: current, weekly: habit.cadence == .weekly)
            statBlock(title: "Record", value: best, weekly: habit.cadence == .weekly)
        }
    }

    private func statBlock(title: String, value: Int, weekly: Bool) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            if value == 0 {
                Text("—")
                    .font(.system(.title, design: .serif))
            } else {
                Text(weekly ? French.semaines(value) : French.jours(value))
                    .font(.system(.title3, design: .serif))
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .cardPadding()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(value == 0 ? "Aucune" : (weekly ? French.semaines(value) : French.jours(value)))
    }

    private var heatmapCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(HabitMath.heatmapWeekCount) semaines")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(French.joursTenus(HabitMath.daysHeld(columns)))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            HeatmapView(columns: columns, tint: habit.habitColor.color) { day in
                toggle(day)
            }
            Text("Touchez un jour pour le corriger.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .cardPadding()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Derniers jours")
                .font(.subheadline.weight(.semibold))
                .padding(.bottom, 4)
            ForEach(recentDays, id: \.self) { day in
                HStack(spacing: 12) {
                    Text(French.dateHistorique(day, today: today, calendar: calendar))
                        .font(.body)
                    Spacer(minLength: 8)
                    if habit.cadence == .daily && habit.goal > 1 {
                        Stepper(value: countBinding(day), in: 0...habit.goal) {
                            Text(French.sur(habit.count(on: day, calendar: calendar), habit.goal))
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .frame(minWidth: 52, alignment: .trailing)
                        }
                        .accessibilityLabel(French.dateHistorique(day, today: today, calendar: calendar))
                    } else {
                        dayToggle(day)
                    }
                }
                .frame(minHeight: 44)
            }
        }
        .cardPadding()
    }

    private func dayToggle(_ day: Date) -> some View {
        let done = habit.count(on: day, calendar: calendar) > 0
        return Button {
            HabitActions.setCount(habit, on: day, to: done ? 0 : 1, context: context, habits: habits, calendar: calendar)
            selectionTick += 1
        } label: {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(done ? habit.habitColor.color : Color.secondary)
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "Retirer" : "Marquer comme tenu")
        .accessibilityValue(French.dateHistorique(day, today: today, calendar: calendar))
    }

    private func countBinding(_ day: Date) -> Binding<Int> {
        Binding(
            get: { habit.count(on: day, calendar: calendar) },
            set: { newValue in
                HabitActions.setCount(habit, on: day, to: newValue, context: context, habits: habits, calendar: calendar)
                selectionTick += 1
            }
        )
    }

    private func toggle(_ day: Date) {
        let count = habit.count(on: day, calendar: calendar)
        let held = HabitMath.ratio(cadence: habit.cadence, target: habit.goal, count: count) >= 1
        let next = held ? 0 : (habit.cadence == .weekly ? 1 : habit.goal)
        HabitActions.setCount(habit, on: day, to: next, context: context, habits: habits, calendar: calendar)
        selectionTick += 1
    }
}

#Preview("Détail") {
    PreviewRoot {
        DetailPreview()
    }
}

private struct DetailPreview: View {
    @Query(sort: \Habit.sortOrder) private var habits: [Habit]

    var body: some View {
        NavigationStack {
            if let habit = habits.first(where: { $0.name == "Lecture" }) ?? habits.first {
                HabitDetailView(habit: habit)
            }
        }
    }
}
