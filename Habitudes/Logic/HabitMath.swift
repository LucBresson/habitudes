import Foundation

struct HeatmapDay: Equatable, Identifiable {
    var date: Date
    var count: Int
    var ratio: Double
    var isToday: Bool
    var isFuture: Bool

    var id: Date { date }
}

struct HeatmapColumn: Equatable, Identifiable {
    var weekStart: Date
    var days: [HeatmapDay]
    var monthLabel: String?

    var id: Date { weekStart }
}

enum HabitMath {
    static let heatmapWeekCount = 18

    static func periodProgress(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        on day: Date,
        calendar: Calendar
    ) -> (done: Int, target: Int) {
        let goal = max(1, target)
        let start = calendar.startOfDay(for: day)
        if cadence == .daily {
            return (counts[start] ?? 0, goal)
        }
        let week = HabitCalendar.startOfWeek(for: start, calendar: calendar)
        var done = 0
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: week) else { continue }
            let key = calendar.startOfDay(for: date)
            if (counts[key] ?? 0) > 0 { done += 1 }
        }
        return (done, goal)
    }

    static func isComplete(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        on day: Date,
        calendar: Calendar
    ) -> Bool {
        let progress = periodProgress(cadence: cadence, target: target, counts: counts, on: day, calendar: calendar)
        return progress.done >= progress.target
    }

    static func ratio(cadence: Cadence, target: Int, count: Int) -> Double {
        if cadence == .weekly {
            return count > 0 ? 1 : 0
        }
        let goal = Double(max(1, target))
        return min(1, Double(max(0, count)) / goal)
    }

    static func currentStreak(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        today: Date,
        calendar: Calendar
    ) -> Int {
        switch cadence {
        case .daily:
            return currentDailyStreak(target: target, counts: counts, today: today, calendar: calendar)
        case .weekly:
            return currentWeeklyStreak(target: target, counts: counts, today: today, calendar: calendar)
        }
    }

    static func bestStreak(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        today: Date,
        calendar: Calendar
    ) -> Int {
        switch cadence {
        case .daily:
            return bestDailyStreak(target: target, counts: counts, calendar: calendar)
        case .weekly:
            return bestWeeklyStreak(target: target, counts: counts, today: today, calendar: calendar)
        }
    }

    /// Jours révolus dans la fenêtre, plus aujourd’hui.
    /// Pour l’hebdomadaire : les 4 dernières semaines terminées. La semaine en cours n’entre pas tant qu’elle n’est pas finie.
    static func regularity(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        today: Date,
        createdAt: Date,
        calendar: Calendar
    ) -> Double? {
        switch cadence {
        case .daily:
            return dailyRegularity(target: target, counts: counts, today: today, createdAt: createdAt, calendar: calendar)
        case .weekly:
            return weeklyRegularity(target: target, counts: counts, today: today, createdAt: createdAt, calendar: calendar)
        }
    }

    static func validationsThisMonth(counts: [Date: Int], today: Date, calendar: Calendar) -> Int {
        counts.reduce(0) { partial, entry in
            calendar.isDate(entry.key, equalTo: today, toGranularity: .month) ? partial + entry.value : partial
        }
    }

    static func heatmap(
        cadence: Cadence,
        target: Int,
        counts: [Date: Int],
        today: Date,
        weeks: Int = heatmapWeekCount,
        calendar: Calendar
    ) -> [HeatmapColumn] {
        let todayStart = calendar.startOfDay(for: today)
        let thisWeek = HabitCalendar.startOfWeek(for: todayStart, calendar: calendar)
        let span = max(1, weeks)
        guard let firstWeek = calendar.date(byAdding: .day, value: -7 * (span - 1), to: thisWeek) else { return [] }

        var columns: [HeatmapColumn] = []
        for index in 0..<span {
            guard let weekStart = calendar.date(byAdding: .day, value: 7 * index, to: firstWeek) else { continue }
            let start = calendar.startOfDay(for: weekStart)
            var days: [HeatmapDay] = []
            for offset in 0..<7 {
                guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { continue }
                let day = calendar.startOfDay(for: date)
                let count = counts[day] ?? 0
                let future = day > todayStart
                days.append(
                    HeatmapDay(
                        date: day,
                        count: count,
                        ratio: future ? 0 : ratio(cadence: cadence, target: target, count: count),
                        isToday: calendar.isDate(day, inSameDayAs: todayStart),
                        isFuture: future
                    )
                )
            }
            let containsFirst = days.contains { calendar.component(.day, from: $0.date) == 1 }
            let label = (index == 0 || containsFirst) ? French.moisAbrege(start, calendar: calendar) : nil
            columns.append(HeatmapColumn(weekStart: start, days: days, monthLabel: label))
        }
        return columns
    }

    static func daysHeld(_ columns: [HeatmapColumn]) -> Int {
        columns.flatMap(\.days).filter { !$0.isFuture && $0.ratio >= 1 }.count
    }

    // Aujourd’hui, s’il n’est pas encore validé, ne casse pas la série.
    private static func currentDailyStreak(
        target: Int,
        counts: [Date: Int],
        today: Date,
        calendar: Calendar
    ) -> Int {
        let goal = max(1, target)
        var day = calendar.startOfDay(for: today)
        if (counts[day] ?? 0) < goal {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = calendar.startOfDay(for: yesterday)
        }
        var streak = 0
        while (counts[day] ?? 0) >= goal {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = calendar.startOfDay(for: previous)
            if streak > 20000 { break }
        }
        return streak
    }

    private static func bestDailyStreak(target: Int, counts: [Date: Int], calendar: Calendar) -> Int {
        let goal = max(1, target)
        let days = counts.compactMap { day, count -> Date? in
            count >= goal ? calendar.startOfDay(for: day) : nil
        }.sorted()
        var best = 0
        var run = 0
        var previous: Date?
        for day in days {
            if let previous,
               let next = calendar.date(byAdding: .day, value: 1, to: previous),
               calendar.isDate(next, inSameDayAs: day) {
                run += 1
            } else {
                run = 1
            }
            best = max(best, run)
            previous = day
        }
        return best
    }

    private static func currentWeeklyStreak(
        target: Int,
        counts: [Date: Int],
        today: Date,
        calendar: Calendar
    ) -> Int {
        let goal = max(1, target)
        var week = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        if weeklyCount(counts, week: week, calendar: calendar) < goal {
            guard let previous = calendar.date(byAdding: .day, value: -7, to: week) else { return 0 }
            week = calendar.startOfDay(for: previous)
        }
        var streak = 0
        while weeklyCount(counts, week: week, calendar: calendar) >= goal {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -7, to: week) else { break }
            week = calendar.startOfDay(for: previous)
            if streak > 2000 { break }
        }
        return streak
    }

    private static func bestWeeklyStreak(
        target: Int,
        counts: [Date: Int],
        today: Date,
        calendar: Calendar
    ) -> Int {
        let goal = max(1, target)
        let active = counts.compactMap { day, count -> Date? in count > 0 ? day : nil }
        guard let earliest = active.min() else { return 0 }
        var week = HabitCalendar.startOfWeek(for: earliest, calendar: calendar)
        let end = HabitCalendar.startOfWeek(for: today, calendar: calendar)
        var best = 0
        var run = 0
        var guardrail = 0
        while week <= end && guardrail < 2000 {
            if weeklyCount(counts, week: week, calendar: calendar) >= goal {
                run += 1
                best = max(best, run)
            } else {
                run = 0
            }
            guard let next = calendar.date(byAdding: .day, value: 7, to: week) else { break }
            week = calendar.startOfDay(for: next)
            guardrail += 1
        }
        return best
    }

    private static func weeklyCount(_ counts: [Date: Int], week: Date, calendar: Calendar) -> Int {
        var done = 0
        for offset in 0..<7 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: week) else { continue }
            if (counts[calendar.startOfDay(for: date)] ?? 0) > 0 { done += 1 }
        }
        return done
    }

    private static func dailyRegularity(
        target: Int,
        counts: [Date: Int],
        today: Date,
        createdAt: Date,
        calendar: Calendar
    ) -> Double? {
        let goal = max(1, target)
        let end = calendar.startOfDay(for: today)
        let created = calendar.startOfDay(for: createdAt)
        var considered = 0
        var done = 0
        for offset in 0..<30 {
            guard let day = calendar.date(byAdding: .day, value: -offset, to: end) else { continue }
            let start = calendar.startOfDay(for: day)
            if start < created { continue }
            considered += 1
            if (counts[start] ?? 0) >= goal { done += 1 }
        }
        guard considered > 0 else { return nil }
        return Double(done) / Double(considered)
    }

    private static func weeklyRegularity(
        target: Int,
        counts: [Date: Int],
        today: Date,
        createdAt: Date,
        calendar: Calendar
    ) -> Double? {
        let goal = max(1, target)
        let created = calendar.startOfDay(for: createdAt)
        guard var week = calendar.date(byAdding: .day, value: -7, to: HabitCalendar.startOfWeek(for: today, calendar: calendar)) else {
            return nil
        }
        week = calendar.startOfDay(for: week)
        var hits = 0
        var total = 0
        for _ in 0..<4 {
            let weekEnd = calendar.date(byAdding: .day, value: 6, to: week).map { calendar.startOfDay(for: $0) } ?? week
            if weekEnd >= created {
                total += 1
                if weeklyCount(counts, week: week, calendar: calendar) >= goal { hits += 1 }
            }
            guard let previous = calendar.date(byAdding: .day, value: -7, to: week) else { break }
            week = calendar.startOfDay(for: previous)
        }
        guard total > 0 else { return nil }
        return Double(hits) / Double(total)
    }
}
