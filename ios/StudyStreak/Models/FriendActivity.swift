import SwiftUI

nonisolated struct FriendActivity: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var friendName: String
    var friendEmoji: String
    var type: ActivityType
    var detail: String
    var timestamp: Date

    init(id: UUID = UUID(), friendName: String, friendEmoji: String, type: ActivityType, detail: String, timestamp: Date = Date()) {
        self.id = id
        self.friendName = friendName
        self.friendEmoji = friendEmoji
        self.type = type
        self.detail = detail
        self.timestamp = timestamp
    }

    var timeAgoText: String {
        let interval = Date().timeIntervalSince(timestamp)
        if interval < 60 { return "Just now" }
        if interval < 3600 { return "\(Int(interval / 60))m ago" }
        if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        return "\(Int(interval / 86400))d ago"
    }
}

nonisolated enum ActivityType: String, Codable, Hashable, Sendable {
    case startedStudying
    case completedGoal
    case achievedStreak
    case earnedBadge
    case sharedResource
    case joinedSession
    case moodUpdate
    case challengeWon

    var icon: String {
        switch self {
        case .startedStudying: return "book.fill"
        case .completedGoal: return "checkmark.circle.fill"
        case .achievedStreak: return "flame.fill"
        case .earnedBadge: return "medal.fill"
        case .sharedResource: return "square.and.arrow.up.fill"
        case .joinedSession: return "person.2.fill"
        case .moodUpdate: return "face.smiling.fill"
        case .challengeWon: return "trophy.fill"
        }
    }

    var color: Color {
        switch self {
        case .startedStudying: return .blue
        case .completedGoal: return .green
        case .achievedStreak: return .orange
        case .earnedBadge: return .purple
        case .sharedResource: return .cyan
        case .joinedSession: return .indigo
        case .moodUpdate: return .pink
        case .challengeWon: return .yellow
        }
    }

    var verb: String {
        switch self {
        case .startedStudying: return "started studying"
        case .completedGoal: return "completed their goal"
        case .achievedStreak: return "hit a streak of"
        case .earnedBadge: return "earned"
        case .sharedResource: return "shared"
        case .joinedSession: return "joined"
        case .moodUpdate: return "is feeling"
        case .challengeWon: return "won a challenge"
        }
    }
}

nonisolated struct FriendSuggestion: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var emoji: String
    var reason: String
    var mutualFriends: Int
    var subjects: [String]

    init(id: UUID = UUID(), name: String, emoji: String, reason: String, mutualFriends: Int = 0, subjects: [String] = []) {
        self.id = id
        self.name = name
        self.emoji = emoji
        self.reason = reason
        self.mutualFriends = mutualFriends
        self.subjects = subjects
    }
}
