import Foundation

enum French {
    static func jours(_ count: Int) -> String {
        count > 1 ? "\(count) jours" : "\(count) jour"
    }

    static func semaines(_ count: Int) -> String {
        count > 1 ? "\(count) semaines" : "\(count) semaine"
    }

    static func joursTenus(_ count: Int) -> String {
        if count == 0 { return "Aucun jour tenu" }
        return count > 1 ? "\(count) jours tenus" : "1 jour tenu"
    }

    static func sur(_ done: Int, _ total: Int) -> String {
        "\(done) sur \(total)"
    }

    static func pourcent(_ rate: Double) -> String {
        let value = Int((rate * 100).rounded())
        return "\(value) %"
    }

    static func heure(hour: Int, minute: Int) -> String {
        "\(hour) h \(String(format: "%02d", minute))"
    }

    static func salutation(for date: Date, calendar: Calendar) -> String {
        switch calendar.component(.hour, from: date) {
        case 5..<12: "Bonjour"
        case 12..<18: "Bon après-midi"
        default: "Bonsoir"
        }
    }

    static func rythme(cadence: Cadence, target: Int) -> String {
        let goal = max(1, target)
        switch cadence {
        case .daily:
            return goal == 1 ? "Chaque jour" : "\(goal) fois par jour"
        case .weekly:
            return goal == 1 ? "1 jour par semaine" : "\(goal) jours par semaine"
        }
    }

    static func objectif(_ cadence: Cadence, target: Int) -> String {
        let goal = max(1, target)
        switch cadence {
        case .daily:
            return goal == 1 ? "1 fois par jour" : "\(goal) fois par jour"
        case .weekly:
            return goal == 1 ? "1 jour par semaine" : "\(goal) jours par semaine"
        }
    }

    static func ligneDuJour(cadence: Cadence, done: Int, target: Int, complete: Bool, streak: Int) -> String {
        if cadence == .weekly {
            return complete ? "Semaine tenue" : "\(done) sur \(target) cette semaine"
        }
        if complete {
            return streak > 1 ? "Tenu · \(jours(streak))" : "Tenu"
        }
        if target > 1 {
            return sur(done, target)
        }
        if streak > 1 {
            return "Série de \(jours(streak))"
        }
        return "Aujourd’hui"
    }

    static func ligneWidget(cadence: Cadence, periodCount: Int, target: Int, complete: Bool) -> String {
        if cadence == .weekly {
            return complete ? "Semaine tenue" : "\(periodCount) sur \(target) cette semaine"
        }
        if complete { return "Tenu" }
        if target > 1 { return sur(periodCount, target) }
        return "Aujourd’hui"
    }

    static func dateLongue(_ date: Date, calendar: Calendar) -> String {
        formatted(date, template: "EEEEdMMMM", calendar: calendar)
    }

    static func dateCourte(_ date: Date, calendar: Calendar) -> String {
        formatted(date, template: "EEEdMMM", calendar: calendar)
    }

    static func dateAjout(_ date: Date, calendar: Calendar) -> String {
        formatted(date, template: "dMMMMy", calendar: calendar)
    }

    static func moisAbrege(_ date: Date, calendar: Calendar) -> String {
        formatted(date, template: "MMM", calendar: calendar)
    }

    static func dateHistorique(_ date: Date, today: Date, calendar: Calendar) -> String {
        if calendar.isDate(date, inSameDayAs: today) { return "Aujourd’hui" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: today)),
           calendar.isDate(date, inSameDayAs: yesterday) {
            return "Hier"
        }
        return dateCourte(date, calendar: calendar)
    }

    private static func formatted(_ date: Date, template: String, calendar: Calendar) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "fr_FR")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}
