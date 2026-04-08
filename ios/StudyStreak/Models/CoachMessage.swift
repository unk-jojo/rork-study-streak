import Foundation
import SwiftUI

nonisolated struct CoachMessage: Identifiable, Sendable {
    let id: UUID
    let role: CoachMessageRole
    var content: String
    let timestamp: Date
    var reaction: MessageReaction?
    let category: CoachCategory?
    var isStreaming: Bool
    var suggestedFollowUps: [String]
    var isError: Bool
    var originalPrompt: String?

    init(id: UUID = UUID(), role: CoachMessageRole, content: String, timestamp: Date = Date(), reaction: MessageReaction? = nil, category: CoachCategory? = nil, isStreaming: Bool = false, suggestedFollowUps: [String] = [], isError: Bool = false, originalPrompt: String? = nil) {
        self.id = id
        self.role = role
        self.content = content
        self.timestamp = timestamp
        self.reaction = reaction
        self.category = category
        self.isStreaming = isStreaming
        self.suggestedFollowUps = suggestedFollowUps
        self.isError = isError
        self.originalPrompt = originalPrompt
    }
}

nonisolated enum CoachMessageRole: String, Codable, Sendable {
    case user
    case assistant
    case system
}

nonisolated enum MessageReaction: String, Codable, Sendable {
    case thumbsUp = "hand.thumbsup.fill"
    case thumbsDown = "hand.thumbsdown.fill"
}

nonisolated enum CoachCategory: String, CaseIterable, Codable, Sendable {
    case general = "General"
    case schedule = "Schedule"
    case focus = "Focus"
    case motivation = "Motivation"
    case examPrep = "Exam Prep"
    case homework = "Homework"
    case noteTaking = "Note Taking"
    case memory = "Memory"

    var icon: String {
        switch self {
        case .general: return "sparkles"
        case .schedule: return "calendar.badge.clock"
        case .focus: return "brain.head.profile.fill"
        case .motivation: return "flame.fill"
        case .examPrep: return "doc.text.magnifyingglass"
        case .homework: return "list.clipboard.fill"
        case .noteTaking: return "note.text"
        case .memory: return "memorychip.fill"
        }
    }

    var color: Color {
        switch self {
        case .general: return .purple
        case .schedule: return .blue
        case .focus: return .teal
        case .motivation: return .orange
        case .examPrep: return .red
        case .homework: return .green
        case .noteTaking: return .indigo
        case .memory: return .mint
        }
    }
}

nonisolated enum CoachQuickAction: String, CaseIterable, Sendable {
    case studyPlan = "Create a study plan for this week"
    case weakSubjects = "What subjects need more attention?"
    case focusAnalysis = "Analyze my focus and productivity"
    case examStrategy = "Help me prepare for upcoming exams"
    case breakAdvice = "When should I take a break?"
    case streakTips = "Tips to maintain my study streak"
    case motivateMe = "I need some motivation right now"
    case reviewDay = "Review my study day so far"
    case noteTaking = "Best note-taking strategies for my classes"
    case memoryTechniques = "Memory techniques for what I'm studying"

    var icon: String {
        switch self {
        case .studyPlan: return "calendar.badge.plus"
        case .weakSubjects: return "exclamationmark.triangle.fill"
        case .focusAnalysis: return "brain.head.profile.fill"
        case .examStrategy: return "doc.text.magnifyingglass"
        case .breakAdvice: return "cup.and.saucer.fill"
        case .streakTips: return "flame.fill"
        case .motivateMe: return "heart.circle.fill"
        case .reviewDay: return "chart.bar.xaxis"
        case .noteTaking: return "note.text"
        case .memoryTechniques: return "memorychip.fill"
        }
    }

    var color: Color {
        switch self {
        case .studyPlan: return .blue
        case .weakSubjects: return .orange
        case .focusAnalysis: return .teal
        case .examStrategy: return .red
        case .breakAdvice: return .green
        case .streakTips: return .orange
        case .motivateMe: return .pink
        case .reviewDay: return .purple
        case .noteTaking: return .indigo
        case .memoryTechniques: return .mint
        }
    }

    var subtitle: String {
        switch self {
        case .studyPlan: return "Personalized weekly schedule"
        case .weakSubjects: return "Based on your study data"
        case .focusAnalysis: return "Deep dive into habits"
        case .examStrategy: return "Targeted exam prep"
        case .breakAdvice: return "Science-backed timing"
        case .streakTips: return "Keep the momentum"
        case .motivateMe: return "Quick encouragement"
        case .reviewDay: return "Today's progress recap"
        case .noteTaking: return "Cornell, mapping & more"
        case .memoryTechniques: return "Spaced repetition & mnemonics"
        }
    }

    var category: CoachCategory {
        switch self {
        case .studyPlan: return .schedule
        case .weakSubjects: return .focus
        case .focusAnalysis: return .focus
        case .examStrategy: return .examPrep
        case .breakAdvice: return .general
        case .streakTips: return .motivation
        case .motivateMe: return .motivation
        case .reviewDay: return .general
        case .noteTaking: return .noteTaking
        case .memoryTechniques: return .memory
        }
    }

    static func smartActions(streak: Int, todayMinutes: Double, hasExams: Bool, hasOverdueHW: Bool, hour: Int) -> [CoachQuickAction] {
        var actions: [CoachQuickAction] = []

        if hour >= 5 && hour < 10 {
            actions.append(.studyPlan)
        }
        if hour >= 20 {
            actions.append(.reviewDay)
        }

        if hasOverdueHW {
            actions.append(.weakSubjects)
        }
        if hasExams {
            actions.append(.examStrategy)
        }

        if todayMinutes > 60 {
            actions.append(.breakAdvice)
        }
        if todayMinutes < 10 && hour > 14 {
            actions.append(.motivateMe)
        }
        if streak > 3 {
            actions.append(.streakTips)
        }

        actions.append(.focusAnalysis)
        actions.append(.noteTaking)
        actions.append(.memoryTechniques)

        let unique = actions.reduce(into: [CoachQuickAction]()) { result, action in
            if !result.contains(where: { $0.rawValue == action.rawValue }) {
                result.append(action)
            }
        }
        return Array(unique.prefix(6))
    }
}

nonisolated struct SavedConversation: Codable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let preview: String
    let category: CoachCategory?
    let messageCount: Int
    let createdAt: Date
    let updatedAt: Date

    init(id: UUID = UUID(), title: String, preview: String, category: CoachCategory?, messageCount: Int, createdAt: Date = Date(), updatedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.preview = preview
        self.category = category
        self.messageCount = messageCount
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

nonisolated struct SavedMessage: Codable, Sendable {
    let id: UUID
    let role: CoachMessageRole
    let content: String
    let timestamp: Date
    let reaction: MessageReaction?
    let category: CoachCategory?
    let suggestedFollowUps: [String]
}
