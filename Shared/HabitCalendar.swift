import Foundation

enum HabitCalendar {
    static var french: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "fr_FR")
        calendar.firstWeekday = 2
        calendar.timeZone = .current
        return calendar
    }

    static func startOfDay(_ date: Date, calendar: Calendar = french) -> Date {
        calendar.startOfDay(for: date)
    }

    static func startOfWeek(for date: Date, calendar: Calendar = french) -> Date {
        let day = calendar.startOfDay(for: date)
        let weekday = calendar.component(.weekday, from: day)
        let delta = (weekday - calendar.firstWeekday + 7) % 7
        guard let shifted = calendar.date(byAdding: .day, value: -delta, to: day) else { return day }
        return calendar.startOfDay(for: shifted)
    }

    static func isSameWeek(_ lhs: Date, _ rhs: Date, calendar: Calendar = french) -> Bool {
        startOfWeek(for: lhs, calendar: calendar) == startOfWeek(for: rhs, calendar: calendar)
    }

    static func date(hour: Int, minute: Int, on day: Date = Date(), calendar: Calendar = french) -> Date {
        var parts = calendar.dateComponents([.year, .month, .day], from: day)
        parts.hour = hour
        parts.minute = minute
        return calendar.date(from: parts) ?? day
    }
}
