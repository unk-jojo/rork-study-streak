import Foundation

nonisolated struct StudyGroup: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var description: String
    var emoji: String
    var memberCount: Int
    var members: [GroupMember]
    var createdDate: Date
    var isJoined: Bool
    var weeklyGoalMinutes: Int
    var colorName: String
    var messages: [GroupMessage]
    var challenges: [GroupChallenge]
    var liveSession: LiveGroupSession?
    var subject: String
    var inviteCode: String
    var milestones: [GroupMilestone]
    var studyRoom: StudyRoom?
    var pinnedMessageId: UUID?
    var weeklyActivity: [Int]

    init(id: UUID = UUID(), name: String, description: String, emoji: String, memberCount: Int, members: [GroupMember], createdDate: Date = Date(), isJoined: Bool = false, weeklyGoalMinutes: Int = 300, colorName: String = "blue", messages: [GroupMessage] = [], challenges: [GroupChallenge] = [], liveSession: LiveGroupSession? = nil, subject: String = "General", inviteCode: String = "", milestones: [GroupMilestone] = [], studyRoom: StudyRoom? = nil, pinnedMessageId: UUID? = nil, weeklyActivity: [Int] = []) {
        self.id = id
        self.name = name
        self.description = description
        self.emoji = emoji
        self.memberCount = memberCount
        self.members = members
        self.createdDate = createdDate
        self.isJoined = isJoined
        self.weeklyGoalMinutes = weeklyGoalMinutes
        self.colorName = colorName
        self.messages = messages
        self.challenges = challenges
        self.liveSession = liveSession
        self.subject = subject
        self.inviteCode = inviteCode.isEmpty ? String(id.uuidString.prefix(6)).uppercased() : inviteCode
        self.milestones = milestones
        self.studyRoom = studyRoom
        self.pinnedMessageId = pinnedMessageId
        self.weeklyActivity = weeklyActivity.isEmpty ? (0..<7).map { _ in Int.random(in: 20...180) } : weeklyActivity
    }

    var totalWeeklyMinutes: Int {
        members.reduce(0) { $0 + $1.weeklyMinutes }
    }

    var groupGoalProgress: Double {
        let goal = weeklyGoalMinutes * memberCount
        guard goal > 0 else { return 0 }
        return min(Double(totalWeeklyMinutes) / Double(goal), 1.0)
    }

    var activeChallenges: [GroupChallenge] {
        challenges.filter { $0.endDate > Date() && !$0.isCompleted }
    }

    var pinnedMessage: GroupMessage? {
        guard let pid = pinnedMessageId else { return nil }
        return messages.first(where: { $0.id == pid })
    }

    var totalGroupXP: Int {
        members.reduce(0) { $0 + $1.xpPoints }
    }

    var groupLevel: Int {
        max(1, totalGroupXP / 2000 + 1)
    }
}

nonisolated struct GroupMember: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var weeklyMinutes: Int
    var currentStreak: Int
    var isCurrentUser: Bool
    var isOnline: Bool
    var lastActive: Date
    var totalSessionsThisWeek: Int
    var xpPoints: Int
    var focusMode: FocusMode
    var badges: [String]
    var bestStreak: Int
    var totalLifetimeMinutes: Int

    init(id: UUID = UUID(), name: String, avatarEmoji: String, weeklyMinutes: Int, currentStreak: Int, isCurrentUser: Bool = false, isOnline: Bool = false, lastActive: Date = Date(), totalSessionsThisWeek: Int = 0, xpPoints: Int = 0, focusMode: FocusMode = .none, badges: [String] = [], bestStreak: Int = 0, totalLifetimeMinutes: Int = 0) {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.weeklyMinutes = weeklyMinutes
        self.currentStreak = currentStreak
        self.isCurrentUser = isCurrentUser
        self.isOnline = isOnline
        self.lastActive = lastActive
        self.totalSessionsThisWeek = totalSessionsThisWeek
        self.xpPoints = xpPoints
        self.focusMode = focusMode
        self.badges = badges
        self.bestStreak = bestStreak > 0 ? bestStreak : currentStreak
        self.totalLifetimeMinutes = totalLifetimeMinutes > 0 ? totalLifetimeMinutes : weeklyMinutes * 4
    }

    var weeklyHours: Double {
        Double(weeklyMinutes) / 60.0
    }

    var level: Int {
        max(1, xpPoints / 500 + 1)
    }

    var xpToNextLevel: Int {
        let nextLevelXP = level * 500
        return nextLevelXP - xpPoints
    }

    var levelProgress: Double {
        let currentLevelBase = (level - 1) * 500
        let nextLevelXP = level * 500
        let range = nextLevelXP - currentLevelBase
        guard range > 0 else { return 0 }
        return Double(xpPoints - currentLevelBase) / Double(range)
    }

    nonisolated enum FocusMode: String, Codable, Sendable {
        case none
        case deepWork = "Deep Work"
        case pomodoro = "Pomodoro"
        case freeStudy = "Free Study"
    }
}

nonisolated struct GroupActivity: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var memberName: String
    var memberEmoji: String
    var message: String
    var timestamp: Date
    var type: ActivityType

    init(id: UUID = UUID(), memberName: String, memberEmoji: String, message: String, timestamp: Date = Date(), type: ActivityType = .session) {
        self.id = id
        self.memberName = memberName
        self.memberEmoji = memberEmoji
        self.message = message
        self.timestamp = timestamp
        self.type = type
    }

    nonisolated enum ActivityType: String, Codable, Sendable {
        case session
        case streak
        case badge
        case joined
        case challenge
        case milestone
    }
}

nonisolated struct GroupMessage: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var senderName: String
    var senderEmoji: String
    var text: String
    var timestamp: Date
    var isCurrentUser: Bool
    var reactions: [GroupMessageReaction]
    var messageType: MessageType
    var isPinned: Bool
    var replyToId: UUID?
    var replyToName: String?

    init(id: UUID = UUID(), senderName: String, senderEmoji: String, text: String, timestamp: Date = Date(), isCurrentUser: Bool = false, reactions: [GroupMessageReaction] = [], messageType: MessageType = .text, isPinned: Bool = false, replyToId: UUID? = nil, replyToName: String? = nil) {
        self.id = id
        self.senderName = senderName
        self.senderEmoji = senderEmoji
        self.text = text
        self.timestamp = timestamp
        self.isCurrentUser = isCurrentUser
        self.reactions = reactions
        self.messageType = messageType
        self.isPinned = isPinned
        self.replyToId = replyToId
        self.replyToName = replyToName
    }

    nonisolated enum MessageType: String, Codable, Sendable {
        case text
        case studyUpdate
        case encouragement
        case challengeUpdate
        case milestone
        case poll
    }
}

nonisolated struct GroupMessageReaction: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var emoji: String
    var count: Int

    init(id: UUID = UUID(), emoji: String, count: Int = 1) {
        self.id = id
        self.emoji = emoji
        self.count = count
    }
}

nonisolated struct GroupChallenge: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var description: String
    var icon: String
    var targetMinutes: Int
    var currentMinutes: Int
    var startDate: Date
    var endDate: Date
    var isCompleted: Bool
    var participants: [String]
    var reward: String

    init(id: UUID = UUID(), title: String, description: String, icon: String = "trophy.fill", targetMinutes: Int, currentMinutes: Int = 0, startDate: Date = Date(), endDate: Date = Date().addingTimeInterval(7 * 24 * 3600), isCompleted: Bool = false, participants: [String] = [], reward: String = "50 XP") {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.targetMinutes = targetMinutes
        self.currentMinutes = currentMinutes
        self.startDate = startDate
        self.endDate = endDate
        self.isCompleted = isCompleted
        self.participants = participants
        self.reward = reward
    }

    var progress: Double {
        guard targetMinutes > 0 else { return 0 }
        return min(Double(currentMinutes) / Double(targetMinutes), 1.0)
    }

    var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0)
    }
}

nonisolated struct LiveGroupSession: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var topic: String
    var startTime: Date
    var activeParticipants: [String]
    var totalMinutes: Int

    init(id: UUID = UUID(), topic: String, startTime: Date = Date(), activeParticipants: [String] = [], totalMinutes: Int = 0) {
        self.id = id
        self.topic = topic
        self.startTime = startTime
        self.activeParticipants = activeParticipants
        self.totalMinutes = totalMinutes
    }

    var elapsedMinutes: Int {
        Int(Date().timeIntervalSince(startTime) / 60)
    }
}

nonisolated struct GroupMilestone: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var description: String
    var icon: String
    var isUnlocked: Bool
    var unlockedDate: Date?
    var requirement: Int
    var current: Int

    init(id: UUID = UUID(), title: String, description: String, icon: String, isUnlocked: Bool = false, unlockedDate: Date? = nil, requirement: Int, current: Int = 0) {
        self.id = id
        self.title = title
        self.description = description
        self.icon = icon
        self.isUnlocked = isUnlocked
        self.unlockedDate = unlockedDate
        self.requirement = requirement
        self.current = current
    }

    var progress: Double {
        guard requirement > 0 else { return 0 }
        return min(Double(current) / Double(requirement), 1.0)
    }
}

nonisolated struct StudyRoom: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var isActive: Bool
    var ambiance: Ambiance
    var focusMode: FocusType
    var pomodoroMinutes: Int
    var breakMinutes: Int
    var participants: [RoomParticipant]

    init(id: UUID = UUID(), isActive: Bool = false, ambiance: Ambiance = .lofi, focusMode: FocusType = .pomodoro, pomodoroMinutes: Int = 25, breakMinutes: Int = 5, participants: [RoomParticipant] = []) {
        self.id = id
        self.isActive = isActive
        self.ambiance = ambiance
        self.focusMode = focusMode
        self.pomodoroMinutes = pomodoroMinutes
        self.breakMinutes = breakMinutes
        self.participants = participants
    }

    nonisolated enum Ambiance: String, Codable, CaseIterable, Sendable {
        case lofi = "Lo-Fi"
        case rain = "Rain"
        case cafe = "Café"
        case library = "Library"
        case nature = "Nature"
        case silence = "Silence"

        var icon: String {
            switch self {
            case .lofi: return "headphones"
            case .rain: return "cloud.rain.fill"
            case .cafe: return "cup.and.saucer.fill"
            case .library: return "books.vertical.fill"
            case .nature: return "leaf.fill"
            case .silence: return "speaker.slash.fill"
            }
        }
    }

    nonisolated enum FocusType: String, Codable, CaseIterable, Sendable {
        case pomodoro = "Pomodoro"
        case deepWork = "Deep Work"
        case freeStudy = "Free Study"

        var icon: String {
            switch self {
            case .pomodoro: return "timer"
            case .deepWork: return "brain.fill"
            case .freeStudy: return "book.fill"
            }
        }

        var description: String {
            switch self {
            case .pomodoro: return "25/5 min intervals"
            case .deepWork: return "90 min deep focus"
            case .freeStudy: return "Study at your pace"
            }
        }
    }
}

nonisolated struct RoomParticipant: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var status: StudyStatus
    var minutesInRoom: Int
    var currentTask: String

    init(id: UUID = UUID(), name: String, avatarEmoji: String, status: StudyStatus = .studying, minutesInRoom: Int = 0, currentTask: String = "") {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.status = status
        self.minutesInRoom = minutesInRoom
        self.currentTask = currentTask
    }

    nonisolated enum StudyStatus: String, Codable, Sendable {
        case studying = "Studying"
        case onBreak = "On Break"
        case away = "Away"

        var color: String {
            switch self {
            case .studying: return "green"
            case .onBreak: return "orange"
            case .away: return "gray"
            }
        }

        var icon: String {
            switch self {
            case .studying: return "book.fill"
            case .onBreak: return "cup.and.saucer.fill"
            case .away: return "moon.fill"
            }
        }
    }
}
