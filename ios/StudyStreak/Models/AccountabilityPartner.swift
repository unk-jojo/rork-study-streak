import Foundation
import SwiftUI

nonisolated struct AccountabilityPartner: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var avatarEmoji: String
    var currentStreak: Int
    var partnerStreak: Int
    var todayMinutes: Int
    var weeklyMinutes: Int
    var lastActiveDate: Date
    var isPaired: Bool
    var pendingReminder: Bool
    var pactGoalMinutes: Int
    var pactCompletedDays: Int
    var pactTotalDays: Int
    var weeklyHistory: [Int]
    var bestStreak: Int
    var totalSessionsTogether: Int
    var lastStudiedSubject: String?
    var mood: PartnerMood
    var isStudyingNow: Bool
    var currentSessionSubject: String?
    var compatibilityScore: Int
    var sharedSubjects: [String]
    var joinedDate: Date
    var studyStyle: StudyStyle
    var streakFreezes: Int
    var lastMessagePreview: String?
    var nextScheduledSession: Date?
    var totalMinutesTogether: Int
    var reactionEmoji: String?

    init(
        id: UUID = UUID(),
        name: String,
        avatarEmoji: String,
        currentStreak: Int = 0,
        partnerStreak: Int = 0,
        todayMinutes: Int = 0,
        weeklyMinutes: Int = 0,
        lastActiveDate: Date = Date(),
        isPaired: Bool = true,
        pendingReminder: Bool = false,
        pactGoalMinutes: Int = 60,
        pactCompletedDays: Int = 0,
        pactTotalDays: Int = 7,
        weeklyHistory: [Int] = [],
        bestStreak: Int = 0,
        totalSessionsTogether: Int = 0,
        lastStudiedSubject: String? = nil,
        mood: PartnerMood = .focused,
        isStudyingNow: Bool = false,
        currentSessionSubject: String? = nil,
        compatibilityScore: Int = 0,
        sharedSubjects: [String] = [],
        joinedDate: Date = Date(),
        studyStyle: StudyStyle = .balanced,
        streakFreezes: Int = 0,
        lastMessagePreview: String? = nil,
        nextScheduledSession: Date? = nil,
        totalMinutesTogether: Int = 0,
        reactionEmoji: String? = nil
    ) {
        self.id = id
        self.name = name
        self.avatarEmoji = avatarEmoji
        self.currentStreak = currentStreak
        self.partnerStreak = partnerStreak
        self.todayMinutes = todayMinutes
        self.weeklyMinutes = weeklyMinutes
        self.lastActiveDate = lastActiveDate
        self.isPaired = isPaired
        self.pendingReminder = pendingReminder
        self.pactGoalMinutes = pactGoalMinutes
        self.pactCompletedDays = pactCompletedDays
        self.pactTotalDays = pactTotalDays
        self.weeklyHistory = weeklyHistory.isEmpty ? (0..<7).map { _ in Int.random(in: 10...90) } : weeklyHistory
        self.bestStreak = bestStreak > 0 ? bestStreak : max(currentStreak, partnerStreak) + Int.random(in: 0...5)
        self.totalSessionsTogether = totalSessionsTogether > 0 ? totalSessionsTogether : Int.random(in: 3...30)
        self.lastStudiedSubject = lastStudiedSubject
        self.mood = mood
        self.isStudyingNow = isStudyingNow
        self.currentSessionSubject = currentSessionSubject
        self.compatibilityScore = compatibilityScore > 0 ? compatibilityScore : Int.random(in: 65...98)
        self.sharedSubjects = sharedSubjects.isEmpty ? ["Math", "Science"].shuffled().prefix(Int.random(in: 1...2)).map { $0 } : sharedSubjects
        self.joinedDate = joinedDate
        self.studyStyle = studyStyle
        self.streakFreezes = streakFreezes
        self.lastMessagePreview = lastMessagePreview
        self.nextScheduledSession = nextScheduledSession
        self.totalMinutesTogether = totalMinutesTogether > 0 ? totalMinutesTogether : Int.random(in: 120...2400)
        self.reactionEmoji = reactionEmoji
    }

    var isActiveToday: Bool {
        Calendar.current.isDateInToday(lastActiveDate)
    }

    var streakStatus: StreakStatus {
        if partnerStreak >= 7 { return .onFire }
        if partnerStreak >= 3 { return .growing }
        if partnerStreak >= 1 { return .started }
        return .cold
    }

    var firstName: String {
        name.components(separatedBy: " ").first ?? name
    }

    var todayGoalProgress: Double {
        guard pactGoalMinutes > 0 else { return 0 }
        return min(Double(todayMinutes) / Double(pactGoalMinutes), 1.0)
    }

    var pactProgress: Double {
        guard pactTotalDays > 0 else { return 0 }
        return min(Double(pactCompletedDays) / Double(pactTotalDays), 1.0)
    }

    var formattedTotalTime: String {
        let hours = totalMinutesTogether / 60
        if hours >= 1 {
            return "\(hours)h \(totalMinutesTogether % 60)m"
        }
        return "\(totalMinutesTogether)m"
    }
}

nonisolated enum PartnerMood: String, Codable, Sendable, CaseIterable {
    case focused
    case struggling
    case motivated
    case resting

    var emoji: String {
        switch self {
        case .focused: return "🎯"
        case .struggling: return "😓"
        case .motivated: return "🔥"
        case .resting: return "😴"
        }
    }

    var label: String {
        switch self {
        case .focused: return "Focused"
        case .struggling: return "Struggling"
        case .motivated: return "Motivated"
        case .resting: return "Resting"
        }
    }
}

nonisolated enum StreakStatus: String, Codable, Sendable {
    case onFire
    case growing
    case started
    case cold

    var icon: String {
        switch self {
        case .onFire: return "flame.fill"
        case .growing: return "arrow.up.right"
        case .started: return "leaf.fill"
        case .cold: return "snowflake"
        }
    }

    var label: String {
        switch self {
        case .onFire: return "On Fire"
        case .growing: return "Growing"
        case .started: return "Getting Started"
        case .cold: return "Needs a Nudge"
        }
    }
}

nonisolated struct PartnerReminder: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var fromPartnerName: String
    var fromEmoji: String
    var message: String
    var sentDate: Date
    var isRead: Bool
    var type: ReminderType

    init(id: UUID = UUID(), fromPartnerName: String, fromEmoji: String = "👤", message: String, sentDate: Date = Date(), isRead: Bool = false, type: ReminderType = .nudge) {
        self.id = id
        self.fromPartnerName = fromPartnerName
        self.fromEmoji = fromEmoji
        self.message = message
        self.sentDate = sentDate
        self.isRead = isRead
        self.type = type
    }
}

nonisolated enum ReminderType: String, Codable, Sendable {
    case nudge
    case celebration
    case pactReminder
    case streakWarning
    case milestone

    var icon: String {
        switch self {
        case .nudge: return "hand.wave.fill"
        case .celebration: return "party.popper.fill"
        case .pactReminder: return "bell.fill"
        case .streakWarning: return "exclamationmark.triangle.fill"
        case .milestone: return "star.fill"
        }
    }

    var color: String {
        switch self {
        case .nudge: return "orange"
        case .celebration: return "green"
        case .pactReminder: return "blue"
        case .streakWarning: return "red"
        case .milestone: return "yellow"
        }
    }
}

nonisolated struct StudyPact: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var partnerName: String
    var partnerEmoji: String
    var dailyGoalMinutes: Int
    var startDate: Date
    var endDate: Date
    var myCompletedDays: [Date]
    var partnerCompletedDays: [Date]
    var isActive: Bool

    init(id: UUID = UUID(), partnerName: String, partnerEmoji: String, dailyGoalMinutes: Int = 60, startDate: Date = Date(), endDate: Date = Date().addingTimeInterval(7 * 86400), myCompletedDays: [Date] = [], partnerCompletedDays: [Date] = [], isActive: Bool = true) {
        self.id = id
        self.partnerName = partnerName
        self.partnerEmoji = partnerEmoji
        self.dailyGoalMinutes = dailyGoalMinutes
        self.startDate = startDate
        self.endDate = endDate
        self.myCompletedDays = myCompletedDays
        self.partnerCompletedDays = partnerCompletedDays
        self.isActive = isActive
    }

    var totalDays: Int {
        max(1, Calendar.current.dateComponents([.day], from: startDate, to: endDate).day ?? 7)
    }

    var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0)
    }

    var myProgress: Double {
        Double(myCompletedDays.count) / Double(totalDays)
    }

    var partnerProgress: Double {
        Double(partnerCompletedDays.count) / Double(totalDays)
    }
}

nonisolated struct PartnerChallenge: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var description: String
    var partnerName: String
    var partnerEmoji: String
    var type: ChallengeType
    var targetValue: Int
    var myProgress: Int
    var partnerProgress: Int
    var startDate: Date
    var endDate: Date
    var isActive: Bool
    var reward: String

    init(id: UUID = UUID(), title: String, description: String, partnerName: String, partnerEmoji: String, type: ChallengeType = .totalMinutes, targetValue: Int, myProgress: Int = 0, partnerProgress: Int = 0, startDate: Date = Date(), endDate: Date = Date().addingTimeInterval(7 * 86400), isActive: Bool = true, reward: String = "🏆") {
        self.id = id
        self.title = title
        self.description = description
        self.partnerName = partnerName
        self.partnerEmoji = partnerEmoji
        self.type = type
        self.targetValue = targetValue
        self.myProgress = myProgress
        self.partnerProgress = partnerProgress
        self.startDate = startDate
        self.endDate = endDate
        self.isActive = isActive
        self.reward = reward
    }

    var myProgressRatio: Double {
        guard targetValue > 0 else { return 0 }
        return min(Double(myProgress) / Double(targetValue), 1.0)
    }

    var partnerProgressRatio: Double {
        guard targetValue > 0 else { return 0 }
        return min(Double(partnerProgress) / Double(targetValue), 1.0)
    }

    var daysRemaining: Int {
        max(0, Calendar.current.dateComponents([.day], from: Date(), to: endDate).day ?? 0)
    }

    var isExpired: Bool {
        Date() > endDate
    }

    var winner: String? {
        guard isExpired || myProgressRatio >= 1.0 || partnerProgressRatio >= 1.0 else { return nil }
        if myProgress > partnerProgress { return "You" }
        if partnerProgress > myProgress { return partnerName }
        return "Tie"
    }
}

nonisolated enum ChallengeType: String, Codable, Sendable, CaseIterable {
    case totalMinutes = "Total Minutes"
    case sessions = "Sessions"
    case streak = "Streak Days"
    case focusScore = "Focus Score"

    var icon: String {
        switch self {
        case .totalMinutes: return "clock.fill"
        case .sessions: return "bolt.fill"
        case .streak: return "flame.fill"
        case .focusScore: return "brain.head.profile.fill"
        }
    }

    var unit: String {
        switch self {
        case .totalMinutes: return "min"
        case .sessions: return "sessions"
        case .streak: return "days"
        case .focusScore: return "pts"
        }
    }
}

nonisolated struct PartnerMilestone: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let title: String
    let icon: String
    let description: String
    let unlockedDate: Date?
    let requirement: String

    init(id: UUID = UUID(), title: String, icon: String, description: String, unlockedDate: Date? = nil, requirement: String) {
        self.id = id
        self.title = title
        self.icon = icon
        self.description = description
        self.unlockedDate = unlockedDate
        self.requirement = requirement
    }

    var isUnlocked: Bool { unlockedDate != nil }
}

nonisolated enum QuickMessageTemplate: String, CaseIterable, Sendable {
    case letsStudy = "Let's study together! 📚"
    case greatJob = "Great job today! ⭐"
    case dontGiveUp = "Don't give up, you got this! 💪"
    case streakCheck = "Streak check! Don't break it! 🔥"
    case needHelp = "Need help with anything? 🤝"
    case takeBreak = "Remember to take breaks! ☕"
    case almostThere = "Almost at your goal! Keep going! 🎯"
    case proud = "So proud of your progress! 🌟"

    var category: String {
        switch self {
        case .letsStudy, .needHelp: return "Invite"
        case .greatJob, .proud: return "Celebrate"
        case .dontGiveUp, .almostThere: return "Motivate"
        case .streakCheck, .takeBreak: return "Remind"
        }
    }
}

nonisolated enum StudyStyle: String, Codable, Sendable, CaseIterable {
    case earlyBird = "Early Bird"
    case nightOwl = "Night Owl"
    case marathoner = "Marathoner"
    case sprinter = "Sprinter"
    case balanced = "Balanced"
    case weekendWarrior = "Weekend Warrior"

    var icon: String {
        switch self {
        case .earlyBird: return "sunrise.fill"
        case .nightOwl: return "moon.stars.fill"
        case .marathoner: return "figure.run"
        case .sprinter: return "bolt.fill"
        case .balanced: return "scale.3d"
        case .weekendWarrior: return "calendar.badge.clock"
        }
    }

    var color: Color {
        switch self {
        case .earlyBird: return .yellow
        case .nightOwl: return .indigo
        case .marathoner: return .green
        case .sprinter: return .orange
        case .balanced: return .blue
        case .weekendWarrior: return .purple
        }
    }
}

nonisolated struct PartnerStudySession: Identifiable, Codable, Hashable, Sendable {
    let id: UUID
    let partnerName: String
    let partnerEmoji: String
    let subject: String
    let durationMinutes: Int
    let date: Date
    let type: SessionType
    let isCompleted: Bool

    init(id: UUID = UUID(), partnerName: String, partnerEmoji: String, subject: String, durationMinutes: Int, date: Date = Date(), type: SessionType = .coStudy, isCompleted: Bool = true) {
        self.id = id
        self.partnerName = partnerName
        self.partnerEmoji = partnerEmoji
        self.subject = subject
        self.durationMinutes = durationMinutes
        self.date = date
        self.type = type
        self.isCompleted = isCompleted
    }

    nonisolated enum SessionType: String, Codable, Sendable {
        case coStudy = "Co-Study"
        case quiz = "Quiz Session"
        case review = "Review"
        case tutoring = "Tutoring"
        case scheduled = "Scheduled"

        var icon: String {
            switch self {
            case .coStudy: return "person.2.fill"
            case .quiz: return "questionmark.circle.fill"
            case .review: return "doc.text.fill"
            case .tutoring: return "graduationcap.fill"
            case .scheduled: return "calendar.badge.clock"
            }
        }

        var color: Color {
            switch self {
            case .coStudy: return .blue
            case .quiz: return .purple
            case .review: return .green
            case .tutoring: return .orange
            case .scheduled: return .cyan
            }
        }
    }

    var formattedDuration: String {
        if durationMinutes >= 60 {
            return "\(durationMinutes / 60)h \(durationMinutes % 60)m"
        }
        return "\(durationMinutes)m"
    }

    var isUpcoming: Bool {
        !isCompleted && date > Date()
    }
}
