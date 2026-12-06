import Foundation
import SwiftData

enum CheckInFeedback {
    case advance
    case complete
    case retreat
}

@MainActor
enum HabitActions {
    @discardableResult
    static func incrementToday(
        _ habit: Habit,
        context: ModelContext,
        habits: [Habit],
        calendar: Calendar = HabitCalendar.french
    ) -> CheckInFeedback {
        let today = calendar.startOfDay(for: Date())
        var counts = habit.counts(calendar: calendar)
        let wasComplete = HabitMath.isComplete(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            on: today,
            calendar: calendar
        )
        let current = counts[today] ?? 0
        let next = CheckInRules.nextCount(current: current, target: habit.goal, weekly: habit.cadence == .weekly)
        if next == 0 {
            counts.removeValue(forKey: today)
        } else {
            counts[today] = next
        }
        let isNowComplete = HabitMath.isComplete(
            cadence: habit.cadence,
            target: habit.goal,
            counts: counts,
            on: today,
            calendar: calendar
        )
        setCount(habit, on: today, to: next, context: context, habits: habits, calendar: calendar)
        if next < current { return .retreat }
        if !wasComplete && isNowComplete { return .complete }
        return .advance
    }

    static func setCount(
        _ habit: Habit,
        on day: Date,
        to count: Int,
        context: ModelContext,
        habits: [Habit],
        calendar: Calendar = HabitCalendar.french,
        shouldPublish: Bool = true
    ) {
        let start = calendar.startOfDay(for: day)
        let cap = habit.cadence == .weekly ? 1 : habit.goal
        let stored = min(max(count, 0), cap)
        let matches = habit.checkIns.filter { calendar.isDate($0.day, inSameDayAs: start) }

        if stored == 0 {
            for match in matches {
                context.delete(match)
            }
        } else if let first = matches.first {
            first.day = start
            first.count = stored
            for extra in matches.dropFirst() {
                context.delete(extra)
            }
        } else {
            let created = CheckIn(day: start, count: stored)
            context.insert(created)
            created.habit = habit
            if !habit.checkIns.contains(where: { $0 === created }) {
                habit.checkIns.append(created)
            }
        }
        try? context.save()
        if shouldPublish {
            publish(habits, calendar: calendar)
        }
    }

    static func apply(
        _ pending: [PendingWrite],
        habits: [Habit],
        context: ModelContext,
        calendar: Calendar = HabitCalendar.french
    ) {
        for write in pending {
            guard let habit = habits.first(where: { $0.uuid == write.habitID }) else { continue }
            setCount(
                habit,
                on: write.day,
                to: write.count,
                context: context,
                habits: habits,
                calendar: calendar,
                shouldPublish: false
            )
        }
    }

    static func delete(_ habit: Habit, in habits: [Habit], context: ModelContext, calendar: Calendar = HabitCalendar.french) {
        let remaining = habits.filter { $0.uuid != habit.uuid }
        context.delete(habit)
        try? context.save()
        publish(remaining, calendar: calendar)
        Task { await ReminderScheduler.reschedule(remaining) }
    }

    static func move(
        _ habits: [Habit],
        from offsets: IndexSet,
        to offset: Int,
        context: ModelContext,
        calendar: Calendar = HabitCalendar.french
    ) {
        var ordered = habits.bySortOrder()
        ordered.move(fromOffsets: offsets, toOffset: offset)
        for (index, habit) in ordered.enumerated() {
            habit.sortOrder = index
        }
        try? context.save()
        publish(ordered, calendar: calendar)
    }

    static func publish(_ habits: [Habit], calendar: Calendar = HabitCalendar.french) {
        let today = calendar.startOfDay(for: Date())
        let items = habits.bySortOrder().map { habit in
            let counts = habit.counts(calendar: calendar)
            let progress = HabitMath.periodProgress(
                cadence: habit.cadence,
                target: habit.goal,
                counts: counts,
                on: today,
                calendar: calendar
            )
            return WidgetHabit(
                id: habit.uuid,
                name: habit.name,
                symbolName: habit.symbolName,
                colorKey: habit.colorKey,
                cadence: habit.cadenceRaw,
                target: habit.goal,
                todayCount: counts[today] ?? 0,
                periodCount: progress.done,
                complete: progress.done >= progress.target
            )
        }
        WidgetBridge.publish(items: items, day: today, calendar: calendar)
    }
}
