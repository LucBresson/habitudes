import Foundation

struct SymbolChoice: Identifiable, Hashable {
    var name: String
    var label: String
    var id: String { name }
}

enum SymbolCatalog {
    static let all: [SymbolChoice] = [
        SymbolChoice(name: "figure.run", label: "Course"),
        SymbolChoice(name: "figure.walk", label: "Marche"),
        SymbolChoice(name: "bicycle", label: "Vélo"),
        SymbolChoice(name: "dumbbell.fill", label: "Musculation"),
        SymbolChoice(name: "figure.mind.and.body", label: "Méditation"),
        SymbolChoice(name: "lungs.fill", label: "Respiration"),
        SymbolChoice(name: "drop.fill", label: "Eau"),
        SymbolChoice(name: "cup.and.saucer.fill", label: "Boisson"),
        SymbolChoice(name: "fork.knife", label: "Repas"),
        SymbolChoice(name: "leaf.fill", label: "Plein air"),
        SymbolChoice(name: "sun.max.fill", label: "Matin"),
        SymbolChoice(name: "moon.stars.fill", label: "Sommeil"),
        SymbolChoice(name: "bed.double.fill", label: "Coucher"),
        SymbolChoice(name: "book.closed.fill", label: "Lecture"),
        SymbolChoice(name: "pencil", label: "Écriture"),
        SymbolChoice(name: "brain.head.profile", label: "Apprentissage"),
        SymbolChoice(name: "music.note", label: "Musique"),
        SymbolChoice(name: "heart.fill", label: "Santé"),
        SymbolChoice(name: "pills.fill", label: "Traitement"),
        SymbolChoice(name: "cross.case.fill", label: "Soin"),
        SymbolChoice(name: "house.fill", label: "Maison"),
        SymbolChoice(name: "flame.fill", label: "Énergie"),
        SymbolChoice(name: "sparkles", label: "Beauté"),
        SymbolChoice(name: "checkmark.circle", label: "Général")
    ]

    static func label(for symbol: String) -> String {
        all.first { $0.name == symbol }?.label ?? "Icône"
    }
}
