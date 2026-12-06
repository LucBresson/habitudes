import Foundation

enum Cadence: String, CaseIterable, Identifiable, Codable {
    case daily
    case weekly

    var id: String { rawValue }

    var titre: String {
        switch self {
        case .daily: "Chaque jour"
        case .weekly: "Chaque semaine"
        }
    }
}
