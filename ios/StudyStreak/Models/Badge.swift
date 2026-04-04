import Foundation

nonisolated struct Badge: Identifiable, Codable, Hashable, Sendable {
    var id: String
    var name: String
    var description: String
    var iconName: String
    var requirement: Int
    var type: BadgeType

    nonisolated enum BadgeType: String, Codable, Sendable {
        case streak
        case totalHours
        case sessions
        case subjects
    }

    static let allBadges: [Badge] = [
        Badge(id: "streak_3", name: "Getting Started", description: "3-day study streak", iconName: "flame.fill", requirement: 3, type: .streak),
        Badge(id: "streak_7", name: "Weekly Warrior", description: "7-day study streak", iconName: "flame.fill", requirement: 7, type: .streak),
        Badge(id: "streak_14", name: "Fortnight Focus", description: "14-day study streak", iconName: "flame.fill", requirement: 14, type: .streak),
        Badge(id: "streak_30", name: "Monthly Master", description: "30-day study streak", iconName: "flame.fill", requirement: 30, type: .streak),
        Badge(id: "streak_100", name: "Century Scholar", description: "100-day study streak", iconName: "flame.fill", requirement: 100, type: .streak),
        Badge(id: "hours_1", name: "First Hour", description: "Study for 1 total hour", iconName: "clock.fill", requirement: 1, type: .totalHours),
        Badge(id: "hours_10", name: "Dedicated", description: "Study for 10 total hours", iconName: "clock.fill", requirement: 10, type: .totalHours),
        Badge(id: "hours_50", name: "Bookworm", description: "Study for 50 total hours", iconName: "clock.fill", requirement: 50, type: .totalHours),
        Badge(id: "hours_100", name: "Scholar", description: "Study for 100 total hours", iconName: "clock.fill", requirement: 100, type: .totalHours),
        Badge(id: "sessions_5", name: "Getting into It", description: "Complete 5 study sessions", iconName: "checkmark.circle.fill", requirement: 5, type: .sessions),
        Badge(id: "sessions_25", name: "Consistent", description: "Complete 25 study sessions", iconName: "checkmark.circle.fill", requirement: 25, type: .sessions),
        Badge(id: "sessions_100", name: "Unstoppable", description: "Complete 100 study sessions", iconName: "checkmark.circle.fill", requirement: 100, type: .sessions),
        Badge(id: "subjects_3", name: "Well-Rounded", description: "Study 3 different subjects", iconName: "books.vertical.fill", requirement: 3, type: .subjects),
        Badge(id: "subjects_5", name: "Renaissance", description: "Study 5 different subjects", iconName: "books.vertical.fill", requirement: 5, type: .subjects),
    ]
}
