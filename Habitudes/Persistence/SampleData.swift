import Foundation
import SwiftData

@MainActor
enum SampleData {
    static func seedIfRequested(in context: ModelContext, calendar: Calendar = HabitCalendar.french) {
        guard ProcessInfo.processInfo.arguments.contains("-donneesExemple") else { return }
        let existing = (try? context.fetch(FetchDescriptor<Habit>())) ?? []
        guard existing.isEmpty else { return }
        insertDemo(into: context, calendar: calendar)
    }

    static func insertDemo(into context: ModelContext, calendar: Calendar = HabitCalendar.french) {
        let today = calendar.startOfDay(for: Date())
        let created = calendar.date(byAdding: .day, value: -90, to: today) ?? today

        let course = make(
            name: "Course",
            symbol: "figure.run",
            color: .terre,
            cadence: .daily,
            target: 1,
            reminder: true,
            hour: 7,
            minute: 30,
            createdAt: created,
            order: 0
        )
        let lecture = make(
            name: "Lecture",
            symbol: "book.closed.fill",
            color: .prune,
            cadence: .daily,
            target: 1,
            reminder: false,
            hour: 21,
            minute: 0,
            createdAt: created,
            order: 1
        )
        let eau = make(
            name: "Eau",
            symbol: "drop.fill",
            color: .ocean,
            cadence: .daily,
            target: 6,
            reminder: false,
            hour: 12,
            minute: 0,
            createdAt: created,
            order: 2
        )
        let meditation = make(
            name: "Méditation",
            symbol: "figure.mind.and.body",
            color: .sauge,
            cadence: .weekly,
            target: 3,
            reminder: false,
            hour: 8,
            minute: 0,
            createdAt: created,
            order: 3
        )
        let ecriture = make(
            name: "Écriture",
            symbol: "pencil",
            color: .miel,
            cadence: .daily,
            target: 1,
            reminder: false,
            hour: 18,
            minute: 30,
            createdAt: today,
            order: 4
        )

        for habit in [course, lecture, eau, meditation, ecriture] {
            context.insert(habit)
        }

        add(course, offsets: Array(1...4) + Array(6...14), count: 1, today: today, context: context, calendar: calendar)
        add(lecture, offsets: Array(0...11), count: 1, today: today, context: context, calendar: calendar)
        for offset in 0..<21 {
            let count = offset == 0 ? 2 : (offset % 5 == 0 ? 3 : 6)
            add(eau, offsets: [offset], count: count, today: today, context: context, calendar: calendar)
        }
        addWeekly(meditation, today: today, context: context, calendar: calendar)
        try? context.save()
    }

    private static func make(
        name: String,
        symbol: String,
        color: HabitColor,
        cadence: Cadence,
        target: Int,
        reminder: Bool,
        hour: Int,
        minute: Int,
        createdAt: Date,
        order: Int
    ) -> Habit {
        Habit(
            uuid: UUID(),
            name: name,
            symbolName: symbol,
            colorKey: color.rawValue,
            cadence: cadence,
            targetCount: target,
            reminderEnabled: reminder,
            reminderHour: hour,
            reminderMinute: minute,
            reminderWeekdayMask: Weekdays.everyDay,
            createdAt: createdAt,
            sortOrder: order
        )
    }

    private static func add(
        _ habit: Habit,
        offsets: [Int],
        count: Int,
        today: Date,
        context: ModelContext,
        calendar: Calendar
    ) {
        for offset in offsets {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let checkIn = CheckIn(day: calendar.startOfDay(for: day), count: count)
            context.insert(checkIn)
            checkIn.habit = habit
            if !habit.checkIns.contains(where: { $0 === checkIn }) {
                habit.checkIns.append(checkIn)
            }
        }
    }

    private static func addWeekly(
        _ habit: Habit,
        today: Date,
        context: ModelContext,
        calendar: Calendar
    ) {
        let thisWeek = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        for weekOffset in 0..<5 {
            guard let week = calendar.date(byAdding: .day, value: -7 * weekOffset, to: thisWeek) else { continue }
            let limit = weekOffset == 0 ? 2 : 3
            var added = 0
            for dayOffset in 0..<7 where added < limit {
                guard let day = calendar.date(byAdding: .day, value: dayOffset, to: week) else { continue }
                let start = calendar.startOfDay(for: day)
                guard start < today else { continue }
                let checkIn = CheckIn(day: start, count: 1)
                context.insert(checkIn)
                checkIn.habit = habit
                if !habit.checkIns.contains(where: { $0 === checkIn }) {
                    habit.checkIns.append(checkIn)
                }
                added += 1
            }
        }
    }
}
