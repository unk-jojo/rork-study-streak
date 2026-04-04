import Foundation

nonisolated enum ExamType: String, Codable, CaseIterable, Sendable {
    case midterm = "Midterm"
    case final_ = "Final"
    case quiz = "Quiz"
    case test = "Test"
    case project = "Project"
    case presentation = "Presentation"
    case lab = "Lab"
    case other = "Other"

    var icon: String {
        switch self {
        case .midterm: return "doc.text.fill"
        case .final_: return "graduationcap.fill"
        case .quiz: return "questionmark.circle.fill"
        case .test: return "pencil.and.list.clipboard"
        case .project: return "folder.fill"
        case .presentation: return "person.wave.2.fill"
        case .lab: return "flask.fill"
        case .other: return "bookmark.fill"
        }
    }

    var displayName: String { rawValue }
}

nonisolated struct ExamStudyLog: Identifiable, Codable, Hashable, Sendable {
    var id: UUID = UUID()
    var date: Date
    var minutes: Double
    var note: String

    init(id: UUID = UUID(), date: Date = Date(), minutes: Double, note: String = "") {
        self.id = id
        self.date = date
        self.minutes = minutes
        self.note = note
    }
}

nonisolated struct Exam: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var subjectName: String
    var date: Date
    var location: String
    var notes: String
    var reminderMinutesBefore: Int
    var isReminderSet: Bool
    var topics: [ExamTopic]
    var targetStudyHours: Double
    var studiedMinutes: Double
    var confidenceLevel: Int
    var examType: ExamType
    var colorName: String
    var studyLogs: [ExamStudyLog]
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        subjectName: String = "",
        date: Date = Date(),
        location: String = "",
        notes: String = "",
        reminderMinutesBefore: Int = 1440,
        isReminderSet: Bool = true,
        topics: [ExamTopic] = [],
        targetStudyHours: Double = 10,
        studiedMinutes: Double = 0,
        confidenceLevel: Int = 1,
        examType: ExamType = .test,
        colorName: String = "blue",
        studyLogs: [ExamStudyLog] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.subjectName = subjectName
        self.date = date
        self.location = location
        self.notes = notes
        self.reminderMinutesBefore = reminderMinutesBefore
        self.isReminderSet = isReminderSet
        self.topics = topics
        self.targetStudyHours = targetStudyHours
        self.studiedMinutes = studiedMinutes
        self.confidenceLevel = confidenceLevel
        self.examType = examType
        self.colorName = colorName
        self.studyLogs = studyLogs
        self.createdAt = createdAt
    }

    var isUpcoming: Bool {
        date > Date()
    }

    var daysUntil: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: calendar.startOfDay(for: Date()), to: calendar.startOfDay(for: date))
        return max(components.day ?? 0, 0)
    }

    var hoursUntil: Int {
        let seconds = date.timeIntervalSince(Date())
        return max(Int(seconds / 3600), 0)
    }

    var secondsUntil: Int {
        max(Int(date.timeIntervalSince(Date())), 0)
    }

    var minutesUntil: Int {
        max(Int(date.timeIntervalSince(Date()) / 60), 0)
    }

    var countdownComponents: (days: Int, hours: Int, minutes: Int, seconds: Int) {
        let total = max(Int(date.timeIntervalSince(Date())), 0)
        let d = total / 86400
        let h = (total % 86400) / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return (d, h, m, s)
    }

    var totalDaysFromCreation: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: calendar.startOfDay(for: createdAt), to: calendar.startOfDay(for: date))
        return max(components.day ?? 1, 1)
    }

    var timeElapsedFraction: Double {
        let total = date.timeIntervalSince(createdAt)
        guard total > 0 else { return 1 }
        let elapsed = Date().timeIntervalSince(createdAt)
        return min(max(elapsed / total, 0), 1)
    }

    var studyStreakDays: Int {
        let calendar = Calendar.current
        let sortedDates = Set(studyLogs.map { calendar.startOfDay(for: $0.date) }).sorted(by: >)
        guard !sortedDates.isEmpty else { return 0 }
        var streak = 0
        var checkDate = calendar.startOfDay(for: Date())
        if sortedDates.first != checkDate {
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        for date in sortedDates {
            if date == checkDate {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
            } else if date < checkDate {
                break
            }
        }
        return streak
    }

    var preparationProgress: Double {
        guard targetStudyHours > 0 else { return 0 }
        return min(studiedMinutes / (targetStudyHours * 60), 1.0)
    }

    var topicsCompletedCount: Int {
        topics.filter(\.isCompleted).count
    }

    var topicsProgress: Double {
        guard !topics.isEmpty else { return 0 }
        return Double(topicsCompletedCount) / Double(topics.count)
    }

    var urgencyLevel: ExamUrgency {
        let days = daysUntil
        if days == 0 { return .today }
        if days <= 1 { return .tomorrow }
        if days <= 3 { return .critical }
        if days <= 7 { return .thisWeek }
        return .comfortable
    }

    var suggestedDailyMinutes: Int {
        let remainingMinutes = max((targetStudyHours * 60) - studiedMinutes, 0)
        let days = max(daysUntil, 1)
        return max(Int(remainingMinutes / Double(days)), 15)
    }

    var reminderLabel: String {
        switch reminderMinutesBefore {
        case 30: return "30 minutes before"
        case 60: return "1 hour before"
        case 120: return "2 hours before"
        case 1440: return "1 day before"
        case 2880: return "2 days before"
        case 10080: return "1 week before"
        default: return "\(reminderMinutesBefore) min before"
        }
    }

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        title = try container.decode(String.self, forKey: .title)
        subjectName = try container.decodeIfPresent(String.self, forKey: .subjectName) ?? ""
        date = try container.decode(Date.self, forKey: .date)
        location = try container.decodeIfPresent(String.self, forKey: .location) ?? ""
        notes = try container.decodeIfPresent(String.self, forKey: .notes) ?? ""
        reminderMinutesBefore = try container.decodeIfPresent(Int.self, forKey: .reminderMinutesBefore) ?? 1440
        isReminderSet = try container.decodeIfPresent(Bool.self, forKey: .isReminderSet) ?? true
        topics = try container.decodeIfPresent([ExamTopic].self, forKey: .topics) ?? []
        targetStudyHours = try container.decodeIfPresent(Double.self, forKey: .targetStudyHours) ?? 10
        studiedMinutes = try container.decodeIfPresent(Double.self, forKey: .studiedMinutes) ?? 0
        confidenceLevel = try container.decodeIfPresent(Int.self, forKey: .confidenceLevel) ?? 1
        examType = try container.decodeIfPresent(ExamType.self, forKey: .examType) ?? .test
        colorName = try container.decodeIfPresent(String.self, forKey: .colorName) ?? "blue"
        studyLogs = try container.decodeIfPresent([ExamStudyLog].self, forKey: .studyLogs) ?? []
        createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }
}

nonisolated enum ExamUrgency: String, Codable, Sendable {
    case today
    case tomorrow
    case critical
    case thisWeek
    case comfortable

    var label: String {
        switch self {
        case .today: return "Today!"
        case .tomorrow: return "Tomorrow"
        case .critical: return "Very Soon"
        case .thisWeek: return "This Week"
        case .comfortable: return "On Track"
        }
    }

    var color: String {
        switch self {
        case .today: return "red"
        case .tomorrow: return "orange"
        case .critical: return "orange"
        case .thisWeek: return "blue"
        case .comfortable: return "green"
        }
    }

    var icon: String {
        switch self {
        case .today: return "exclamationmark.circle.fill"
        case .tomorrow: return "exclamationmark.triangle.fill"
        case .critical: return "flame.fill"
        case .thisWeek: return "calendar.circle.fill"
        case .comfortable: return "checkmark.circle.fill"
        }
    }
}

nonisolated struct ExamTopic: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var isCompleted: Bool

    init(id: UUID = UUID(), name: String, isCompleted: Bool = false) {
        self.id = id
        self.name = name
        self.isCompleted = isCompleted
    }
}

nonisolated enum ExamSortOption: String, CaseIterable, Sendable {
    case date = "Date"
    case name = "Name"
    case progress = "Progress"
    case urgency = "Urgency"
}

nonisolated enum ExamFilterOption: String, CaseIterable, Sendable {
    case all = "All"
    case thisWeek = "This Week"
    case thisMonth = "This Month"
    case lowPrep = "Needs Work"
}

nonisolated struct StudyTimeSlot: Identifiable, Sendable {
    let id: UUID = UUID()
    let startTime: Date
    let endTime: Date
    let durationMinutes: Int
    let beforeClass: String?
    let afterClass: String?

    var timeRangeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: startTime)) – \(formatter.string(from: endTime))"
    }

    var qualityLabel: String {
        if durationMinutes >= 60 { return "Deep Focus" }
        if durationMinutes >= 30 { return "Quick Review" }
        return "Flash Cards"
    }

    var qualityIcon: String {
        if durationMinutes >= 60 { return "brain.head.profile.fill" }
        if durationMinutes >= 30 { return "book.fill" }
        return "rectangle.on.rectangle.angled"
    }

    var qualityColor: String {
        if durationMinutes >= 60 { return "purple" }
        if durationMinutes >= 30 { return "blue" }
        return "orange"
    }
}
