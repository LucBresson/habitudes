import Foundation

enum CheckInRules {
    /// Prochaine valeur du jour.
    /// Quotidien à objectif 1, ou hebdomadaire : bascule 0 / 1.
    /// Quotidien à objectif plus haut : on avance jusqu’à l’objectif, puis un cran en arrière.
    static func nextCount(current: Int, target: Int, weekly: Bool) -> Int {
        let goal = max(1, target)
        if weekly || goal == 1 {
            return current > 0 ? 0 : 1
        }
        if current >= goal {
            return goal - 1
        }
        return max(0, current) + 1
    }
}
