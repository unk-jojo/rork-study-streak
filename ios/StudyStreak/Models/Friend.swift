import SwiftUI

nonisolated struct Friend: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var currentStreak: Int
    var totalMinutes: Int
    var isOnline: Bool
    var lastActive: Date
    var isStudying: Bool
    var currentSubject: String?
    var friendCode: String
    var weeklyMinutes: Int
    var todayMinutes: Int
    var mutualStreak: Int
    var weeklyBreakdown: [Int]
    var rank: Int
    var bio: String
    var favoriteSubjects: [String]
    var achievements: [FriendAchievement]
    var studyGoalMinutes: Int
    var longestStreak: Int
    var friendSince: Date
    var mood: StudyMood

    init(id: UUID = UUID(), name: String, avatarEmoji: String, currentStreak: Int, totalMinutes: Int, isOnline: Bool = false, lastActive: Date = Date(), isStudying: Bool = false, currentSubject: String? = nil, friendCode: String = "", weeklyMinutes: Int = 0, todayMinutes: Int = 0, mutualStreak: Int = 0, weeklyBreakdown: [Int] = [], rank: Int = 0, bio: String = "", favoriteSubjects: [String] = [], achievements: [FriendAchievement] = [], studyGoalMinutes: Int = 120, longestStreak: Int = 0, friendSince: Date = Date(), mood: StudyMood = .focused) {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.currentStreak = currentStreak
        self.totalMinutes = totalMinutes
        self.isOnline = isOnline
        self.lastActive = lastActive
        self.isStudying = isStudying
        self.currentSubject = currentSubject
        self.friendCode = friendCode.isEmpty ? String(UUID().uuidString.prefix(8)).uppercased() : friendCode
        self.weeklyMinutes = weeklyMinutes > 0 ? weeklyMinutes : Int.random(in: 60...420)
        self.todayMinutes = todayMinutes > 0 ? todayMinutes : Int.random(in: 0...120)
        self.mutualStreak = mutualStreak
        self.weeklyBreakdown = weeklyBreakdown.isEmpty ? (0..<7).map { _ in Int.random(in: 0...90) } : weeklyBreakdown
        self.rank = rank
        self.bio = bio
        self.favoriteSubjects = favoriteSubjects
        self.achievements = achievements
        self.studyGoalMinutes = studyGoalMinutes
        self.longestStreak = longestStreak > 0 ? longestStreak : max(currentStreak, Int.random(in: currentStreak...currentStreak + 10))
        self.friendSince = friendSince
        self.mood = mood
    }

    var totalHours: Double {
        Double(totalMinutes) / 60.0
    }

    var firstName: String {
        name.components(separatedBy: " ").first ?? name
    }

    var lastActiveText: String {
        let interval = Date().timeIntervalSince(lastActive)
        if interval < 60 { return "Just now" }
        if interval < 3600 { return "\(Int(interval / 60))m ago" }
        if interval < 86400 { return "\(Int(interval / 3600))h ago" }
        return "\(Int(interval / 86400))d ago"
    }

    var streakTier: StreakTier {
        switch currentStreak {
        case 0: return .none
        case 1...3: return .ember
        case 4...7: return .spark
        case 8...14: return .blaze
        case 15...29: return .inferno
        default: return .legendary
        }
    }

    var goalProgress: Double {
        guard studyGoalMinutes > 0 else { return 0 }
        return min(Double(todayMinutes) / Double(studyGoalMinutes), 1.0)
    }

    var friendSinceText: String {
        let days = Calendar.current.dateComponents([.day], from: friendSince, to: Date()).day ?? 0
        if days < 1 { return "Today" }
        if days == 1 { return "Yesterday" }
        if days < 30 { return "\(days) days" }
        if days < 365 { return "\(days / 30) months" }
        return "\(days / 365) years"
    }

    static let sampleFriends: [Friend] = [
        Friend(name: "Alex Chen", avatarEmoji: "🧑‍💻", currentStreak: 12, totalMinutes: 4320, isOnline: true, lastActive: Date().addingTimeInterval(-120), isStudying: true, currentSubject: "Calculus", weeklyMinutes: 420, todayMinutes: 95, mutualStreak: 5, weeklyBreakdown: [65, 80, 45, 90, 70, 30, 40], rank: 1, bio: "CS major, love algorithms", favoriteSubjects: ["Calculus", "CS", "Linear Algebra"], achievements: [.streakMaster, .earlyBird, .nightOwl], studyGoalMinutes: 120, longestStreak: 18, friendSince: Date().addingTimeInterval(-45 * 86400), mood: .focused),
        Friend(name: "Sarah Kim", avatarEmoji: "👩‍🔬", currentStreak: 8, totalMinutes: 3180, isOnline: true, lastActive: Date().addingTimeInterval(-600), isStudying: false, weeklyMinutes: 310, todayMinutes: 45, mutualStreak: 3, weeklyBreakdown: [40, 55, 30, 60, 50, 35, 40], rank: 3, bio: "Pre-med & coffee enthusiast", favoriteSubjects: ["Biology", "Chemistry", "Anatomy"], achievements: [.consistentLearner, .helpfulFriend], studyGoalMinutes: 90, longestStreak: 14, friendSince: Date().addingTimeInterval(-30 * 86400), mood: .motivated),
        Friend(name: "Marcus Rivera", avatarEmoji: "📚", currentStreak: 21, totalMinutes: 6540, isOnline: false, lastActive: Date().addingTimeInterval(-7200), weeklyMinutes: 560, todayMinutes: 0, mutualStreak: 12, weeklyBreakdown: [80, 90, 75, 85, 80, 70, 80], rank: 2, bio: "History buff & aspiring writer", favoriteSubjects: ["History", "Literature", "Philosophy"], achievements: [.streakMaster, .marathonStudier, .topRanker], studyGoalMinutes: 180, longestStreak: 35, friendSince: Date().addingTimeInterval(-90 * 86400), mood: .grinding),
        Friend(name: "Priya Patel", avatarEmoji: "🎯", currentStreak: 5, totalMinutes: 2400, isOnline: true, lastActive: Date().addingTimeInterval(-300), isStudying: true, currentSubject: "Physics", weeklyMinutes: 180, todayMinutes: 60, mutualStreak: 0, weeklyBreakdown: [20, 30, 25, 40, 35, 15, 15], rank: 4, bio: "Engineering dreams ✨", favoriteSubjects: ["Physics", "Math"], achievements: [.earlyBird], studyGoalMinutes: 90, longestStreak: 9, friendSince: Date().addingTimeInterval(-14 * 86400), mood: .chill),
        Friend(name: "Jordan Lee", avatarEmoji: "🧠", currentStreak: 15, totalMinutes: 5100, isOnline: false, lastActive: Date().addingTimeInterval(-43200), weeklyMinutes: 390, todayMinutes: 0, mutualStreak: 7, weeklyBreakdown: [55, 60, 50, 70, 55, 45, 55], rank: 5, bio: "Neuroscience nerd", favoriteSubjects: ["Psychology", "Neuroscience", "Statistics"], achievements: [.consistentLearner, .nightOwl, .marathonStudier], studyGoalMinutes: 150, longestStreak: 22, friendSince: Date().addingTimeInterval(-60 * 86400), mood: .focused),
    ]
}

nonisolated enum FriendAchievement: String, Codable, Hashable, Sendable, CaseIterable {
    case streakMaster
    case earlyBird
    case nightOwl
    case consistentLearner
    case helpfulFriend
    case marathonStudier
    case topRanker
    case socialButterfly

    var icon: String {
        switch self {
        case .streakMaster: return "flame.fill"
        case .earlyBird: return "sunrise.fill"
        case .nightOwl: return "moon.stars.fill"
        case .consistentLearner: return "checkmark.seal.fill"
        case .helpfulFriend: return "heart.fill"
        case .marathonStudier: return "trophy.fill"
        case .topRanker: return "crown.fill"
        case .socialButterfly: return "person.3.fill"
        }
    }

    var label: String {
        switch self {
        case .streakMaster: return "Streak Master"
        case .earlyBird: return "Early Bird"
        case .nightOwl: return "Night Owl"
        case .consistentLearner: return "Consistent"
        case .helpfulFriend: return "Helpful"
        case .marathonStudier: return "Marathon"
        case .topRanker: return "Top Ranker"
        case .socialButterfly: return "Social"
        }
    }

    var color: Color {
        switch self {
        case .streakMaster: return .orange
        case .earlyBird: return .yellow
        case .nightOwl: return .indigo
        case .consistentLearner: return .green
        case .helpfulFriend: return .pink
        case .marathonStudier: return .purple
        case .topRanker: return .yellow
        case .socialButterfly: return .cyan
        }
    }
}

nonisolated enum StudyMood: String, Codable, Hashable, Sendable, CaseIterable {
    case focused
    case motivated
    case grinding
    case chill
    case tired
    case cramming

    var emoji: String {
        switch self {
        case .focused: return "🎯"
        case .motivated: return "🔥"
        case .grinding: return "💪"
        case .chill: return "😌"
        case .tired: return "😴"
        case .cramming: return "📖"
        }
    }

    var label: String {
        switch self {
        case .focused: return "Focused"
        case .motivated: return "Motivated"
        case .grinding: return "Grinding"
        case .chill: return "Chill"
        case .tired: return "Tired"
        case .cramming: return "Cramming"
        }
    }
}

nonisolated enum StreakTier: String, Codable, Sendable {
    case none
    case ember
    case spark
    case blaze
    case inferno
    case legendary

    var icon: String {
        switch self {
        case .none: return ""
        case .ember: return "flame"
        case .spark: return "sparkle"
        case .blaze: return "flame.fill"
        case .inferno: return "bolt.fill"
        case .legendary: return "crown.fill"
        }
    }

    var label: String {
        switch self {
        case .none: return ""
        case .ember: return "Ember"
        case .spark: return "Spark"
        case .blaze: return "Blaze"
        case .inferno: return "Inferno"
        case .legendary: return "Legend"
        }
    }

    var color: Color {
        switch self {
        case .none: return .secondary
        case .ember: return .orange
        case .spark: return .yellow
        case .blaze: return .orange
        case .inferno: return .red
        case .legendary: return .purple
        }
    }
}

nonisolated struct FriendChallenge: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var challengerName: String
    var challengerEmoji: String
    var opponentName: String
    var opponentEmoji: String
    var title: String
    var targetMinutes: Int
    var challengerMinutes: Int
    var opponentMinutes: Int
    var startDate: Date
    var endDate: Date
    var isAccepted: Bool

    init(id: UUID = UUID(), challengerName: String, challengerEmoji: String, opponentName: String, opponentEmoji: String, title: String, targetMinutes: Int, challengerMinutes: Int = 0, opponentMinutes: Int = 0, startDate: Date = Date(), endDate: Date = Date().addingTimeInterval(7 * 24 * 3600), isAccepted: Bool = true) {
        self.id = id
        self.challengerName = challengerName
        self.challengerEmoji = challengerEmoji
        self.opponentName = opponentName
        self.opponentEmoji = opponentEmoji
        self.title = title
        self.targetMinutes = targetMinutes
        self.challengerMinutes = challengerMinutes
        self.opponentMinutes = opponentMinutes
        self.startDate = startDate
        self.endDate = endDate
        self.isAccepted = isAccepted
    }

    var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0)
    }

    var challengerProgress: Double {
        guard targetMinutes > 0 else { return 0 }
        return min(Double(challengerMinutes) / Double(targetMinutes), 1.0)
    }

    var opponentProgress: Double {
        guard targetMinutes > 0 else { return 0 }
        return min(Double(opponentMinutes) / Double(targetMinutes), 1.0)
    }
}
