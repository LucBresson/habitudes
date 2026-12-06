import Foundation
import SwiftData

@Model
final class Habit {
    var uuid: UUID
    var name: String
    var symbolName: String
    var colorKey: String
    var cadenceRaw: String
    var targetCount: Int
    var reminderEnabled: Bool
    var reminderHour: Int
    var reminderMinute: Int
    var reminderWeekdayMask: Int
    var createdAt: Date
    var sortOrder: Int

    @Relationship(deleteRule: .cascade, inverse: \CheckIn.habit)
    var checkIns: [CheckIn] = []

    init(
        uuid: UUID,
        name: String,
        symbolName: String,
        colorKey: String,
        cadence: Cadence,
        targetCount: Int,
        reminderEnabled: Bool,
        reminderHour: Int,
        reminderMinute: Int,
        reminderWeekdayMask: Int,
        createdAt: Date,
        sortOrder: Int
    ) {
        self.uuid = uuid
        self.name = name
        self.symbolName = symbolName
        self.colorKey = colorKey
        self.cadenceRaw = cadence.rawValue
        self.targetCount = targetCount
        self.reminderEnabled = reminderEnabled
        self.reminderHour = reminderHour
        self.reminderMinute = reminderMinute
        self.reminderWeekdayMask = reminderWeekdayMask
        self.createdAt = createdAt
        self.sortOrder = sortOrder
        self.checkIns = []
    }

    var cadence: Cadence {
        get { Cadence(rawValue: cadenceRaw) ?? .daily }
        set { cadenceRaw = newValue.rawValue }
    }

    var habitColor: HabitColor {
        get { HabitColor(rawValue: colorKey) ?? .sauge }
        set { colorKey = newValue.rawValue }
    }

    var goal: Int { max(1, targetCount) }

    func counts(calendar: Calendar) -> [Date: Int] {
        var result: [Date: Int] = [:]
        for checkIn in checkIns {
            let day = calendar.startOfDay(for: checkIn.day)
            result[day, default: 0] += checkIn.count
        }
        return result
    }

    func count(on day: Date, calendar: Calendar) -> Int {
        let start = calendar.startOfDay(for: day)
        return checkIns.reduce(0) { partial, item in
            calendar.isDate(item.day, inSameDayAs: start) ? partial + item.count : partial
        }
    }
}

extension Array where Element == Habit {
    func bySortOrder() -> [Habit] {
        sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
            return lhs.uuid.uuidString < rhs.uuid.uuidString
        }
    }
}
