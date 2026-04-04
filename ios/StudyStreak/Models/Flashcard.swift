import Foundation

nonisolated struct Flashcard: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var front: String
    var back: String
    var hint: String
    var isFavorite: Bool
    var confidence: Confidence
    var lastReviewed: Date?
    var nextReviewDate: Date?
    var reviewCount: Int
    var correctStreak: Int
    var easeFactor: Double
    var intervalDays: Double
    var createdDate: Date

    init(
        id: UUID = UUID(),
        front: String,
        back: String,
        hint: String = "",
        isFavorite: Bool = false,
        confidence: Confidence = .new,
        lastReviewed: Date? = nil,
        nextReviewDate: Date? = nil,
        reviewCount: Int = 0,
        correctStreak: Int = 0,
        easeFactor: Double = 2.5,
        intervalDays: Double = 0,
        createdDate: Date = Date()
    ) {
        self.id = id
        self.front = front
        self.back = back
        self.hint = hint
        self.isFavorite = isFavorite
        self.confidence = confidence
        self.lastReviewed = lastReviewed
        self.nextReviewDate = nextReviewDate
        self.reviewCount = reviewCount
        self.correctStreak = correctStreak
        self.easeFactor = easeFactor
        self.intervalDays = intervalDays
        self.createdDate = createdDate
    }

    var isDueForReview: Bool {
        guard let nextReview = nextReviewDate else { return true }
        return Date() >= nextReview
    }

    var daysSinceLastReview: Int? {
        guard let last = lastReviewed else { return nil }
        return Calendar.current.dateComponents([.day], from: last, to: Date()).day
    }

    nonisolated enum Confidence: String, Codable, CaseIterable, Sendable {
        case new = "New"
        case learning = "Learning"
        case familiar = "Familiar"
        case mastered = "Mastered"

        var iconName: String {
            switch self {
            case .new: return "sparkle"
            case .learning: return "brain.head.profile.fill"
            case .familiar: return "hand.thumbsup.fill"
            case .mastered: return "star.fill"
            }
        }

        var colorName: String {
            switch self {
            case .new: return "blue"
            case .learning: return "orange"
            case .familiar: return "green"
            case .mastered: return "purple"
            }
        }

        var sortOrder: Int {
            switch self {
            case .new: return 0
            case .learning: return 1
            case .familiar: return 2
            case .mastered: return 3
            }
        }
    }

    nonisolated enum Rating: Int, Sendable {
        case again = 0
        case hard = 1
        case good = 2
        case easy = 3

        var confidence: Confidence {
            switch self {
            case .again: return .learning
            case .hard: return .learning
            case .good: return .familiar
            case .easy: return .mastered
            }
        }
    }
}

nonisolated struct FlashcardDeck: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var subject: String
    var colorName: String
    var iconName: String
    var cards: [Flashcard]
    var createdDate: Date
    var lastStudiedDate: Date?
    var dailyGoal: Int
    var todayReviewedCount: Int
    var lastGoalResetDate: Date?

    init(
        id: UUID = UUID(),
        name: String,
        subject: String,
        colorName: String = "blue",
        iconName: String = "rectangle.on.rectangle",
        cards: [Flashcard] = [],
        createdDate: Date = Date(),
        lastStudiedDate: Date? = nil,
        dailyGoal: Int = 10,
        todayReviewedCount: Int = 0,
        lastGoalResetDate: Date? = nil
    ) {
        self.id = id
        self.name = name
        self.subject = subject
        self.colorName = colorName
        self.iconName = iconName
        self.cards = cards
        self.createdDate = createdDate
        self.lastStudiedDate = lastStudiedDate
        self.dailyGoal = dailyGoal
        self.todayReviewedCount = todayReviewedCount
        self.lastGoalResetDate = lastGoalResetDate
    }

    var favoriteCards: [Flashcard] { cards.filter { $0.isFavorite } }

    var masteredCount: Int { cards.filter { $0.confidence == .mastered }.count }
    var familiarCount: Int { cards.filter { $0.confidence == .familiar }.count }
    var learningCount: Int { cards.filter { $0.confidence == .learning }.count }
    var newCount: Int { cards.filter { $0.confidence == .new }.count }
    var dueCount: Int { cards.filter { $0.isDueForReview }.count }

    var masteryPercentage: Double {
        guard !cards.isEmpty else { return 0 }
        let weighted = cards.reduce(0.0) { sum, card in
            switch card.confidence {
            case .new: return sum + 0
            case .learning: return sum + 0.33
            case .familiar: return sum + 0.66
            case .mastered: return sum + 1.0
            }
        }
        return weighted / Double(cards.count)
    }

    var lastStudiedText: String? {
        guard let date = lastStudiedDate else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

nonisolated enum StudyMode: String, CaseIterable, Sendable {
    case all = "All Cards"
    case dueOnly = "Due for Review"
    case newOnly = "New Cards"
    case hardOnly = "Needs Work"

    var iconName: String {
        switch self {
        case .all: return "rectangle.stack.fill"
        case .dueOnly: return "clock.fill"
        case .newOnly: return "sparkle"
        case .hardOnly: return "exclamationmark.triangle.fill"
        }
    }

    var emptyMessage: String {
        switch self {
        case .all: return "No cards in this deck"
        case .dueOnly: return "No cards due for review right now"
        case .newOnly: return "No new cards to study"
        case .hardOnly: return "No cards need extra work"
        }
    }
}

nonisolated struct StudySessionResult: Sendable {
    let totalCards: Int
    let correctCount: Int
    let againCount: Int
    let hardCount: Int
    let goodCount: Int
    let easyCount: Int
    let duration: TimeInterval
    let deckName: String
    let bestStreak: Int

    var accuracy: Double {
        guard totalCards > 0 else { return 0 }
        return Double(goodCount + easyCount) / Double(totalCards)
    }
}
