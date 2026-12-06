import Foundation
import SwiftData

@Model
final class CheckIn {
    var day: Date
    var count: Int
    var habit: Habit?

    init(day: Date, count: Int, habit: Habit? = nil) {
        self.day = day
        self.count = count
        self.habit = habit
    }
}
