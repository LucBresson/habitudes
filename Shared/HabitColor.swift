import SwiftUI
import UIKit

enum HabitColor: String, CaseIterable, Identifiable {
    case encre
    case sauge
    case terre
    case ocean
    case prune
    case miel
    case corail
    case ardoise

    var id: String { rawValue }

    var titre: String {
        switch self {
        case .encre: "Encre"
        case .sauge: "Sauge"
        case .terre: "Terre"
        case .ocean: "Océan"
        case .prune: "Prune"
        case .miel: "Miel"
        case .corail: "Corail"
        case .ardoise: "Ardoise"
        }
    }

    var color: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? Self.ui(self.darkHex) : Self.ui(self.lightHex)
        })
    }

    /// Texte posé sur le disque plein. Les teintes claires sont profondes, les teintes sombres sont pâles.
    var onColor: Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? .black : .white
        })
    }

    static func color(forKey key: String) -> Color {
        (HabitColor(rawValue: key) ?? .sauge).color
    }

    static func onColor(forKey key: String) -> Color {
        (HabitColor(rawValue: key) ?? .sauge).onColor
    }

    private var lightHex: UInt32 {
        switch self {
        case .encre: 0x243F36
        case .sauge: 0x2F5D49
        case .terre: 0x7A3E2E
        case .ocean: 0x1B4A58
        case .prune: 0x5A3148
        case .miel: 0x7A5410
        case .corail: 0xA33B34
        case .ardoise: 0x343F4C
        }
    }

    private var darkHex: UInt32 {
        switch self {
        case .encre: 0xE4EDE8
        case .sauge: 0xC5DDD0
        case .terre: 0xF0C2B0
        case .ocean: 0xB7D7E1
        case .prune: 0xE4C6D4
        case .miel: 0xF3D7A4
        case .corail: 0xF6C1BA
        case .ardoise: 0xC9D3DC
        }
    }

    private static func ui(_ hex: UInt32) -> UIColor {
        let red = CGFloat((hex >> 16) & 0xFF) / 255
        let green = CGFloat((hex >> 8) & 0xFF) / 255
        let blue = CGFloat(hex & 0xFF) / 255
        return UIColor(red: red, green: green, blue: blue, alpha: 1)
    }
}

extension Color {
    static var surface: Color { Color(uiColor: .systemBackground) }
    static var page: Color { Color(uiColor: .systemGroupedBackground) }
    static var card: Color { Color(uiColor: .secondarySystemGroupedBackground) }
}
