import Foundation

nonisolated struct VoiceChatParticipant: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var isMuted: Bool
    var isSpeaking: Bool
    var isCurrentUser: Bool
    var isHandRaised: Bool

    init(id: UUID = UUID(), name: String, avatarEmoji: String, isMuted: Bool = false, isSpeaking: Bool = false, isCurrentUser: Bool = false, isHandRaised: Bool = false) {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.isMuted = isMuted
        self.isSpeaking = isSpeaking
        self.isCurrentUser = isCurrentUser
        self.isHandRaised = isHandRaised
    }
}

nonisolated struct SharedHomework: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var assignmentTitle: String
    var className: String
    var dueDate: Date
    var sharedBy: String
    var sharedByEmoji: String
    var sharedAt: Date
    var type: String

    init(id: UUID = UUID(), assignmentTitle: String, className: String, dueDate: Date, sharedBy: String, sharedByEmoji: String, sharedAt: Date = Date(), type: String = "Homework") {
        self.id = id
        self.assignmentTitle = assignmentTitle
        self.className = className
        self.dueDate = dueDate
        self.sharedBy = sharedBy
        self.sharedByEmoji = sharedByEmoji
        self.sharedAt = sharedAt
        self.type = type
    }

    var isDueSoon: Bool {
        dueDate.timeIntervalSince(Date()) < 48 * 3600 && dueDate > Date()
    }
}

nonisolated struct SharedClass: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var className: String
    var teacher: String
    var schedule: String
    var colorName: String
    var sharedBy: String
    var sharedByEmoji: String
    var sharedAt: Date

    init(id: UUID = UUID(), className: String, teacher: String, schedule: String, colorName: String = "blue", sharedBy: String, sharedByEmoji: String, sharedAt: Date = Date()) {
        self.id = id
        self.className = className
        self.teacher = teacher
        self.schedule = schedule
        self.colorName = colorName
        self.sharedBy = sharedBy
        self.sharedByEmoji = sharedByEmoji
        self.sharedAt = sharedAt
    }
}
