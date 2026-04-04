import Foundation

nonisolated struct LiveStudySession: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var hostName: String
    var hostEmoji: String
    var subject: String
    var participants: [SessionParticipant]
    var startDate: Date
    var targetMinutes: Int
    var isActive: Bool
    var inviteCode: String
    var maxParticipants: Int

    init(id: UUID = UUID(), hostName: String, hostEmoji: String, subject: String, participants: [SessionParticipant] = [], startDate: Date = Date(), targetMinutes: Int = 60, isActive: Bool = true, inviteCode: String = "", maxParticipants: Int = 8) {
        self.id = id
        self.hostName = hostName
        self.hostEmoji = hostEmoji
        self.subject = subject
        self.participants = participants
        self.startDate = startDate
        self.targetMinutes = targetMinutes
        self.isActive = isActive
        self.inviteCode = inviteCode.isEmpty ? String(UUID().uuidString.prefix(6)).uppercased() : inviteCode
        self.maxParticipants = maxParticipants
    }

    var elapsedSeconds: Int {
        Int(Date().timeIntervalSince(startDate))
    }

    var elapsedMinutes: Double {
        Double(elapsedSeconds) / 60.0
    }

    var progress: Double {
        guard targetMinutes > 0 else { return 0 }
        return min(elapsedMinutes / Double(targetMinutes), 1.0)
    }
}

nonisolated struct SessionParticipant: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var minutesStudied: Int
    var isActive: Bool
    var joinedAt: Date

    init(id: UUID = UUID(), name: String, avatarEmoji: String, minutesStudied: Int = 0, isActive: Bool = true, joinedAt: Date = Date()) {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.minutesStudied = minutesStudied
        self.isActive = isActive
        self.joinedAt = joinedAt
    }
}

nonisolated struct StreakShare: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var senderName: String
    var senderEmoji: String
    var streak: Int
    var totalHours: Double
    var message: String
    var timestamp: Date

    init(id: UUID = UUID(), senderName: String, senderEmoji: String, streak: Int, totalHours: Double, message: String = "", timestamp: Date = Date()) {
        self.id = id
        self.senderName = senderName
        self.senderEmoji = senderEmoji
        self.streak = streak
        self.totalHours = totalHours
        self.message = message
        self.timestamp = timestamp
    }
}
