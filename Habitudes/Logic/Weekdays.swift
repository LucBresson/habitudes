import Foundation

enum Weekdays {
    static let symbols = ["L", "M", "M", "J", "V", "S", "D"]
    static let names = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]
    static let everyDay = 0b1111111

    static func contains(_ mask: Int, index: Int) -> Bool {
        mask & (1 << index) != 0
    }

    /// Garde au moins un jour : décocher le dernier ne fait rien.
    static func toggled(_ mask: Int, index: Int) -> Int {
        let next = mask ^ (1 << index)
        return next == 0 ? mask : next
    }

    static func calendarWeekday(mondayIndex: Int) -> Int {
        mondayIndex == 6 ? 1 : mondayIndex + 2
    }

    static func summary(_ mask: Int) -> String {
        let selected = (0..<7).filter { contains(mask, index: $0) }
        if selected.count == 7 { return "tous les jours" }
        if selected.isEmpty { return "aucun jour" }
        return selected.map { names[$0] }.joined(separator: ", ")
    }
}
