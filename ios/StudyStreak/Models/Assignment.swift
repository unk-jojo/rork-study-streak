import Foundation

nonisolated struct Assignment: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var title: String
    var className: String
    var description: String
    var dueDate: Date
    var isCompleted: Bool
    var priority: Priority
    var reminderDate: Date?
    var reminderEnabled: Bool
    var googleClassroomCourseId: String?
    var googleClassroomWorkId: String?
    var type: AssignmentType
    var estimatedMinutes: Int
    var subtasks: [Subtask]
    var completedAt: Date?
    var createdAt: Date

    init(
        id: UUID = UUID(),
        title: String,
        className: String,
        description: String = "",
        dueDate: Date,
        isCompleted: Bool = false,
        priority: Priority = .medium,
        reminderDate: Date? = nil,
        reminderEnabled: Bool = false,
        googleClassroomCourseId: String? = nil,
        googleClassroomWorkId: String? = nil,
        type: AssignmentType = .homework,
        estimatedMinutes: Int = 30,
        subtasks: [Subtask] = [],
        completedAt: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.title = title
        self.className = className
        self.description = description
        self.dueDate = dueDate
        self.isCompleted = isCompleted
        self.priority = priority
        self.reminderDate = reminderDate
        self.reminderEnabled = reminderEnabled
        self.googleClassroomCourseId = googleClassroomCourseId
        self.googleClassroomWorkId = googleClassroomWorkId
        self.type = type
        self.estimatedMinutes = estimatedMinutes
        self.subtasks = subtasks
        self.completedAt = completedAt
        self.createdAt = createdAt
    }

    var isDueToday: Bool {
        Calendar.current.isDateInToday(dueDate) && !isCompleted
    }

    var isDueSoon: Bool {
        let hoursUntilDue = dueDate.timeIntervalSince(Date()) / 3600
        return hoursUntilDue <= 48 && hoursUntilDue > 0 && !isCompleted
    }

    var isOverdue: Bool {
        dueDate < Date() && !isCompleted
    }

    var isFromGoogleClassroom: Bool {
        googleClassroomCourseId != nil
    }

    var subtaskProgress: Double {
        guard !subtasks.isEmpty else { return isCompleted ? 1.0 : 0.0 }
        let completed = subtasks.filter(\.isCompleted).count
        return Double(completed) / Double(subtasks.count)
    }

    var daysUntilDue: Int {
        Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: Date()), to: Calendar.current.startOfDay(for: dueDate)).day ?? 0
    }

    var urgencyColor: String {
        if isCompleted { return "green" }
        if isOverdue { return "red" }
        if isDueToday { return "orange" }
        if isDueSoon { return "orange" }
        let hoursUntilDue = dueDate.timeIntervalSince(Date()) / 3600
        if hoursUntilDue <= 72 { return "orange" }
        return "blue"
    }

    nonisolated enum Priority: String, Codable, CaseIterable, Sendable {
        case low = "Low"
        case medium = "Medium"
        case high = "High"

        var iconName: String {
            switch self {
            case .low: return "arrow.down"
            case .medium: return "minus"
            case .high: return "arrow.up"
            }
        }

        var colorName: String {
            switch self {
            case .low: return "blue"
            case .medium: return "orange"
            case .high: return "red"
            }
        }

        var sortOrder: Int {
            switch self {
            case .high: return 0
            case .medium: return 1
            case .low: return 2
            }
        }
    }

    nonisolated enum AssignmentType: String, Codable, CaseIterable, Sendable {
        case homework = "Homework"
        case essay = "Essay"
        case project = "Project"
        case quiz = "Quiz"
        case exam = "Exam"
        case reading = "Reading"
        case lab = "Lab Report"
        case presentation = "Presentation"
        case worksheet = "Worksheet"
        case other = "Other"

        var iconName: String {
            switch self {
            case .homework: return "pencil.and.list.clipboard"
            case .essay: return "doc.text.fill"
            case .project: return "folder.fill"
            case .quiz: return "questionmark.circle.fill"
            case .exam: return "doc.text.magnifyingglass"
            case .reading: return "book.fill"
            case .lab: return "flask.fill"
            case .presentation: return "person.and.background.dotted"
            case .worksheet: return "doc.on.clipboard.fill"
            case .other: return "ellipsis.circle.fill"
            }
        }

        var colorName: String {
            switch self {
            case .homework: return "blue"
            case .essay: return "purple"
            case .project: return "green"
            case .quiz: return "orange"
            case .exam: return "red"
            case .reading: return "teal"
            case .lab: return "mint"
            case .presentation: return "indigo"
            case .worksheet: return "cyan"
            case .other: return "brown"
            }
        }
    }

    nonisolated struct Subtask: Identifiable, Codable, Hashable, Sendable {
        var id: UUID
        var title: String
        var isCompleted: Bool

        init(id: UUID = UUID(), title: String, isCompleted: Bool = false) {
            self.id = id
            self.title = title
            self.isCompleted = isCompleted
        }
    }
}
