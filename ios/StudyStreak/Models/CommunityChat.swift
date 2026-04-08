import Foundation

nonisolated struct CommunityChannel: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var icon: String
    var description: String
    var colorName: String
    var memberCount: Int
    var unreadCount: Int
    var lastMessagePreview: String
    var lastMessageTime: Date
    var isPinned: Bool
    var category: ChannelCategory
    var messages: [CommunityMessage]

    init(id: UUID = UUID(), name: String, icon: String, description: String, colorName: String = "blue", memberCount: Int = 0, unreadCount: Int = 0, lastMessagePreview: String = "", lastMessageTime: Date = Date(), isPinned: Bool = false, category: ChannelCategory = .general, messages: [CommunityMessage] = []) {
        self.id = id
        self.name = name
        self.icon = icon
        self.description = description
        self.colorName = colorName
        self.memberCount = memberCount
        self.unreadCount = unreadCount
        self.lastMessagePreview = lastMessagePreview
        self.lastMessageTime = lastMessageTime
        self.isPinned = isPinned
        self.category = category
        self.messages = messages
    }

    nonisolated enum ChannelCategory: String, Codable, CaseIterable, Sendable {
        case general = "General"
        case subjects = "Subjects"
        case help = "Help"
        case social = "Social"
        case events = "Events"
    }
}

nonisolated struct CommunityMessage: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var senderName: String
    var senderEmoji: String
    var senderBadge: String?
    var text: String
    var timestamp: Date
    var isCurrentUser: Bool
    var reactions: [CommunityReaction]
    var replyToId: UUID?
    var replyToName: String?
    var replyToText: String?
    var messageType: MessageType
    var isEdited: Bool
    var isPinned: Bool

    nonisolated enum MessageType: String, Codable, Sendable {
        case text
        case system
        case image
        case poll
    }

    init(id: UUID = UUID(), senderName: String, senderEmoji: String, senderBadge: String? = nil, text: String, timestamp: Date = Date(), isCurrentUser: Bool = false, reactions: [CommunityReaction] = [], replyToId: UUID? = nil, replyToName: String? = nil, replyToText: String? = nil, messageType: MessageType = .text, isEdited: Bool = false, isPinned: Bool = false) {
        self.id = id
        self.senderName = senderName
        self.senderEmoji = senderEmoji
        self.senderBadge = senderBadge
        self.text = text
        self.timestamp = timestamp
        self.isCurrentUser = isCurrentUser
        self.reactions = reactions
        self.replyToId = replyToId
        self.replyToName = replyToName
        self.replyToText = replyToText
        self.messageType = messageType
        self.isEdited = isEdited
        self.isPinned = isPinned
    }
}

nonisolated struct CommunityReaction: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var emoji: String
    var count: Int

    init(id: UUID = UUID(), emoji: String, count: Int = 1) {
        self.id = id
        self.emoji = emoji
        self.count = count
    }
}
