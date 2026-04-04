import Foundation
import SwiftUI

nonisolated enum SubjectDifficulty: String, Codable, CaseIterable, Sendable {
    case easy
    case medium
    case hard
    case advanced

    var label: String {
        switch self {
        case .easy: return "Easy"
        case .medium: return "Medium"
        case .hard: return "Hard"
        case .advanced: return "Advanced"
        }
    }

    var icon: String {
        switch self {
        case .easy: return "leaf.fill"
        case .medium: return "flame.fill"
        case .hard: return "bolt.fill"
        case .advanced: return "star.fill"
        }
    }

    var color: String {
        switch self {
        case .easy: return "green"
        case .medium: return "orange"
        case .hard: return "red"
        case .advanced: return "purple"
        }
    }
}

nonisolated struct Subject: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var iconName: String
    var colorName: String
    var dailyGoalMinutes: Int
    var difficulty: SubjectDifficulty
    var notes: String
    var createdAt: Date
    var isArchived: Bool
    var weeklyGoalDays: Int
    var teacherName: String
    var roomNumber: String
    var tags: [String]
    var isFavorite: Bool
    var targetGrade: String
    var googleClassroomCourseId: String?
    var googleClassroomCourseName: String?
    var brightspaceCourseId: String?
    var brightspaceCourseName: String?

    init(
        id: UUID = UUID(),
        name: String,
        iconName: String,
        colorName: String,
        dailyGoalMinutes: Int = 60,
        difficulty: SubjectDifficulty = .medium,
        notes: String = "",
        createdAt: Date = Date(),
        isArchived: Bool = false,
        weeklyGoalDays: Int = 5,
        teacherName: String = "",
        roomNumber: String = "",
        tags: [String] = [],
        isFavorite: Bool = false,
        targetGrade: String = "",
        googleClassroomCourseId: String? = nil,
        googleClassroomCourseName: String? = nil,
        brightspaceCourseId: String? = nil,
        brightspaceCourseName: String? = nil
    ) {
        self.id = id
        self.name = name
        self.iconName = iconName
        self.colorName = colorName
        self.dailyGoalMinutes = dailyGoalMinutes
        self.difficulty = difficulty
        self.notes = notes
        self.createdAt = createdAt
        self.isArchived = isArchived
        self.weeklyGoalDays = weeklyGoalDays
        self.teacherName = teacherName
        self.roomNumber = roomNumber
        self.tags = tags
        self.isFavorite = isFavorite
        self.targetGrade = targetGrade
        self.googleClassroomCourseId = googleClassroomCourseId
        self.googleClassroomCourseName = googleClassroomCourseName
        self.brightspaceCourseId = brightspaceCourseId
        self.brightspaceCourseName = brightspaceCourseName
    }

    var isLinkedToClassroom: Bool {
        googleClassroomCourseId != nil
    }

    var isLinkedToBrightspace: Bool {
        brightspaceCourseId != nil
    }

    var isLinkedToLMS: Bool {
        isLinkedToClassroom || isLinkedToBrightspace
    }

    static let availableColors = [
        "blue", "purple", "orange", "green", "red", "pink", "teal", "indigo", "mint", "cyan",
        "brown", "yellow"
    ]

    static let availableIcons = [
        "book.fill", "function", "atom", "globe.americas.fill", "paintpalette.fill",
        "music.note", "laptopcomputer", "heart.fill", "leaf.fill", "star.fill",
        "brain.head.profile.fill", "pencil.and.ruler.fill", "chart.bar.fill", "flask.fill", "theatermasks.fill",
        "sportscourt.fill", "cross.case.fill", "building.columns.fill", "gearshape.fill", "camera.fill",
        "gamecontroller.fill", "wrench.and.screwdriver.fill", "mic.fill", "newspaper.fill", "scalemass.fill",
        "doc.text.fill", "graduationcap.fill", "figure.run", "dumbbell.fill", "waveform"
    ]

    static let suggestedTags = [
        "Core", "Elective", "AP", "Honors", "Lab", "Seminar", "Online",
        "STEM", "Arts", "Language", "Homework Heavy", "Project Based", "Exam Focused"
    ]

    static let gradeOptions = ["", "A+", "A", "A-", "B+", "B", "B-", "C+", "C", "C-", "D", "F"]

    static let samples: [Subject] = [
        Subject(name: "Mathematics", iconName: "function", colorName: "blue", dailyGoalMinutes: 45, difficulty: .hard, tags: ["Core", "STEM"]),
        Subject(name: "Science", iconName: "flask.fill", colorName: "green", dailyGoalMinutes: 30, difficulty: .medium, tags: ["Core", "Lab"]),
        Subject(name: "Literature", iconName: "book.fill", colorName: "purple", dailyGoalMinutes: 30, difficulty: .easy, tags: ["Core"]),
    ]
}
