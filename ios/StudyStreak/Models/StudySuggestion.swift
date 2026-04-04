import Foundation

nonisolated enum SuggestionType: Sendable {
    case neglectedSubject
    case nearGoal
    case streakRisk
    case improvement
    case consistency
}

nonisolated struct StudySuggestion: Identifiable, Sendable {
    let id: UUID = UUID()
    let type: SuggestionType
    let title: String
    let message: String
    let iconName: String
    let colorName: String
    let priority: Int
}
