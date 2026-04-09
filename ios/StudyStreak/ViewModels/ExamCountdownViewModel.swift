import Foundation
import SwiftUI

@Observable
class ExamCountdownViewModel {
    var exams: [Exam] = []
    var sortOption: ExamSortOption = .date
    var filterOption: ExamFilterOption = .all
    var searchText: String = ""
    private let examsKey = "class_schedule_exams"
    private let database = DatabaseService.shared

    init() {
        loadExams()
    }

    var filteredUpcomingExams: [Exam] {
        var result = upcomingExams

        if !searchText.isEmpty {
            result = result.filter {
                $0.title.localizedStandardContains(searchText) ||
                $0.subjectName.localizedStandardContains(searchText)
            }
        }

        switch filterOption {
        case .all:
            break
        case .thisWeek:
            result = result.filter { $0.daysUntil <= 7 }
        case .thisMonth:
            result = result.filter { $0.daysUntil <= 30 }
        case .lowPrep:
            result = result.filter { $0.preparationProgress < 0.4 }
        }

        switch sortOption {
        case .date:
            result.sort { $0.date < $1.date }
        case .name:
            result.sort { $0.title.localizedCompare($1.title) == .orderedAscending }
        case .progress:
            result.sort { $0.preparationProgress < $1.preparationProgress }
        case .urgency:
            result.sort { $0.daysUntil < $1.daysUntil }
        }

        return result
    }

    var upcomingExams: [Exam] {
        exams
            .filter { $0.isUpcoming }
            .sorted { $0.date < $1.date }
    }

    var pastExams: [Exam] {
        exams
            .filter { !$0.isUpcoming }
            .sorted { $0.date > $1.date }
    }

    var nextExam: Exam? {
        upcomingExams.first
    }

    var urgentExams: [Exam] {
        upcomingExams.filter { $0.daysUntil <= 7 }
    }

    var overallPreparation: Double {
        let upcoming = upcomingExams
        guard !upcoming.isEmpty else { return 0 }
        let total = upcoming.reduce(0.0) { $0 + $1.preparationProgress }
        return total / Double(upcoming.count)
    }

    var totalStudyMinutesThisWeek: Double {
        let weekAgo = Calendar.current.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return exams.flatMap(\.studyLogs)
            .filter { $0.date >= weekAgo }
            .reduce(0) { $0 + $1.minutes }
    }

    var averageConfidence: Double {
        let upcoming = upcomingExams
        guard !upcoming.isEmpty else { return 0 }
        return Double(upcoming.reduce(0) { $0 + $1.confidenceLevel }) / Double(upcoming.count)
    }

    var longestStudyStreak: Int {
        exams.map(\.studyStreakDays).max() ?? 0
    }

    func weeklyStudyData(for exam: Exam? = nil) -> [(day: String, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var result: [(day: String, minutes: Double)] = []
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        for i in (0..<7).reversed() {
            guard let date = calendar.date(byAdding: .day, value: -i, to: today) else { continue }
            let dayEnd = calendar.date(byAdding: .day, value: 1, to: date)!
            let logs: [ExamStudyLog]
            if let exam = exam {
                logs = exam.studyLogs.filter { $0.date >= date && $0.date < dayEnd }
            } else {
                logs = exams.flatMap(\.studyLogs).filter { $0.date >= date && $0.date < dayEnd }
            }
            let total = logs.reduce(0.0) { $0 + $1.minutes }
            result.append((day: formatter.string(from: date), minutes: total))
        }
        return result
    }

    var examTimeline: [(exam: Exam, weeksAway: Int)] {
        upcomingExams.map { exam in
            (exam: exam, weeksAway: max(exam.daysUntil / 7, 0))
        }
    }

    func toggleTopic(examId: UUID, topicId: UUID) {
        guard let examIndex = exams.firstIndex(where: { $0.id == examId }),
              let topicIndex = exams[examIndex].topics.firstIndex(where: { $0.id == topicId }) else { return }
        exams[examIndex].topics[topicIndex].isCompleted.toggle()
        saveExams()
    }

    func addTopic(to examId: UUID, name: String) {
        guard let index = exams.firstIndex(where: { $0.id == examId }) else { return }
        exams[index].topics.append(ExamTopic(name: name))
        saveExams()
    }

    func removeTopic(from examId: UUID, topicId: UUID) {
        guard let index = exams.firstIndex(where: { $0.id == examId }) else { return }
        exams[index].topics.removeAll { $0.id == topicId }
        saveExams()
    }

    func updateConfidence(examId: UUID, level: Int) {
        guard let index = exams.firstIndex(where: { $0.id == examId }) else { return }
        exams[index].confidenceLevel = level
        saveExams()
    }

    func logStudyTime(examId: UUID, minutes: Double, note: String = "") {
        guard let index = exams.firstIndex(where: { $0.id == examId }) else { return }
        exams[index].studiedMinutes += minutes
        exams[index].studyLogs.append(ExamStudyLog(minutes: minutes, note: note))
        saveExams()
    }

    func updateTargetHours(examId: UUID, hours: Double) {
        guard let index = exams.firstIndex(where: { $0.id == examId }) else { return }
        exams[index].targetStudyHours = hours
        saveExams()
    }

    func addExam(_ exam: Exam) {
        exams.append(exam)
        saveExams()
        NotificationService.shared.scheduleExamReminder(exam: exam)
    }

    func updateExam(_ exam: Exam) {
        guard let index = exams.firstIndex(where: { $0.id == exam.id }) else { return }
        NotificationService.shared.cancelExamReminder(examId: exams[index].id)
        exams[index].title = exam.title
        exams[index].subjectName = exam.subjectName
        exams[index].date = exam.date
        exams[index].location = exam.location
        exams[index].notes = exam.notes
        exams[index].targetStudyHours = exam.targetStudyHours
        exams[index].examType = exam.examType
        exams[index].colorName = exam.colorName
        exams[index].reminderMinutesBefore = exam.reminderMinutesBefore
        exams[index].isReminderSet = exam.isReminderSet
        saveExams()
        NotificationService.shared.scheduleExamReminder(exam: exams[index])
    }

    func deleteExam(_ exam: Exam) {
        NotificationService.shared.cancelExamReminder(examId: exam.id)
        exams.removeAll { $0.id == exam.id }
        saveExams()
    }

    func duplicateExam(_ exam: Exam) {
        var newExam = exam
        newExam.id = UUID()
        newExam.title = exam.title + " (Copy)"
        newExam.studiedMinutes = 0
        newExam.studyLogs = []
        newExam.confidenceLevel = 1
        newExam.topics = exam.topics.map { ExamTopic(name: $0.name) }
        newExam.createdAt = Date()
        exams.append(newExam)
        saveExams()
    }

    func studySuggestions(for exam: Exam) -> [ExamStudySuggestion] {
        var suggestions: [ExamStudySuggestion] = []

        let progress = exam.preparationProgress
        let days = exam.daysUntil

        if days <= 1 && progress < 0.5 {
            suggestions.append(ExamStudySuggestion(
                icon: "exclamationmark.triangle.fill",
                title: "Cram Session Needed",
                message: "Focus on key concepts and high-weight topics first.",
                color: "red",
                priority: 0
            ))
        }

        if days <= 3 && exam.topicsProgress < 0.5 {
            suggestions.append(ExamStudySuggestion(
                icon: "checklist",
                title: "Review Topics",
                message: "You have \(exam.topics.count - exam.topicsCompletedCount) topics left to cover.",
                color: "orange",
                priority: 1
            ))
        }

        if exam.suggestedDailyMinutes > 0 && days > 0 {
            suggestions.append(ExamStudySuggestion(
                icon: "clock.fill",
                title: "Daily Goal",
                message: "Study \(exam.suggestedDailyMinutes) min/day to stay on track.",
                color: "blue",
                priority: 2
            ))
        }

        if progress >= 0.8 {
            suggestions.append(ExamStudySuggestion(
                icon: "star.fill",
                title: "Almost Ready!",
                message: "Great preparation. Do a final review and rest well.",
                color: "green",
                priority: 3
            ))
        }

        if days > 3 && progress < 0.3 {
            suggestions.append(ExamStudySuggestion(
                icon: "calendar.badge.clock",
                title: "Start Early",
                message: "Spread your study over \(days) days for better retention.",
                color: "purple",
                priority: 2
            ))
        }

        if exam.confidenceLevel <= 2 && days > 1 {
            suggestions.append(ExamStudySuggestion(
                icon: "lightbulb.fill",
                title: "Boost Confidence",
                message: "Try active recall and practice problems to build confidence.",
                color: "yellow",
                priority: 2
            ))
        }

        if exam.studyLogs.isEmpty && days > 0 {
            suggestions.append(ExamStudySuggestion(
                icon: "play.circle.fill",
                title: "Get Started",
                message: "Log your first study session to begin tracking progress.",
                color: "teal",
                priority: 1
            ))
        }

        return suggestions.sorted { $0.priority < $1.priority }
    }

    private func saveExams() {
        database.saveCollection(exams, forKey: examsKey)
    }

    func importFromClassroom(work: GCCourseWork, courseName: String) {
        let existingTitles = Set(exams.map { $0.title.lowercased() })
        let title = work.title
        guard !existingTitles.contains(title.lowercased()) else { return }

        let examType: ExamType
        let lowerTitle = title.lowercased()
        if lowerTitle.contains("quiz") {
            examType = .quiz
        } else if lowerTitle.contains("midterm") {
            examType = .midterm
        } else if lowerTitle.contains("final") {
            examType = .final_
        } else if lowerTitle.contains("test") {
            examType = .test
        } else if lowerTitle.contains("project") {
            examType = .project
        } else if lowerTitle.contains("present") {
            examType = .presentation
        } else if lowerTitle.contains("lab") {
            examType = .lab
        } else {
            examType = .test
        }

        let colors = ["blue", "purple", "orange", "green", "teal", "indigo", "pink", "mint"]
        let colorIndex = abs(courseName.hashValue) % colors.count

        let exam = Exam(
            title: title,
            subjectName: courseName,
            date: work.dueAsDate ?? Date().addingTimeInterval(86400 * 7),
            notes: work.description ?? "",
            examType: examType,
            colorName: colors[colorIndex]
        )
        addExam(exam)
    }

    func isAlreadyImported(workTitle: String) -> Bool {
        exams.contains { $0.title.lowercased() == workTitle.lowercased() }
    }

    func importFromBrightspaceQuiz(_ quiz: BSQuiz, courseName: String) {
        let title = quiz.name ?? "Quiz"
        guard !isAlreadyImported(workTitle: title) else { return }

        let examType = detectExamType(from: title)
        let colors = ["blue", "purple", "orange", "green", "teal", "indigo", "pink", "mint"]
        let colorIndex = abs(courseName.hashValue) % colors.count

        let exam = Exam(
            title: title,
            subjectName: courseName,
            date: quiz.dueAsDate ?? Date().addingTimeInterval(86400 * 7),
            notes: quiz.description?.text ?? "",
            examType: examType,
            colorName: colors[colorIndex]
        )
        addExam(exam)
    }

    func importFromBrightspaceDropbox(_ folder: BSDropboxFolder, courseName: String) {
        let title = folder.name
        guard !isAlreadyImported(workTitle: title) else { return }

        let examType = detectExamType(from: title)
        let colors = ["blue", "purple", "orange", "green", "teal", "indigo", "pink", "mint"]
        let colorIndex = abs(courseName.hashValue) % colors.count

        let exam = Exam(
            title: title,
            subjectName: courseName,
            date: folder.dueAsDate ?? Date().addingTimeInterval(86400 * 7),
            notes: folder.instructions?.text ?? "",
            examType: examType,
            colorName: colors[colorIndex]
        )
        addExam(exam)
    }

    func importFromBrightspaceEvent(_ event: BSCalendarEvent, courseName: String) {
        let title = event.title ?? "Event"
        guard !isAlreadyImported(workTitle: title) else { return }

        let examType = detectExamType(from: title)
        let colors = ["blue", "purple", "orange", "green", "teal", "indigo", "pink", "mint"]
        let colorIndex = abs(courseName.hashValue) % colors.count

        let exam = Exam(
            title: title,
            subjectName: courseName,
            date: event.startAsDate ?? Date().addingTimeInterval(86400 * 7),
            notes: event.description ?? "",
            examType: examType,
            colorName: colors[colorIndex]
        )
        addExam(exam)
    }

    private func detectExamType(from title: String) -> ExamType {
        let lower = title.lowercased()
        if lower.contains("quiz") { return .quiz }
        if lower.contains("midterm") { return .midterm }
        if lower.contains("final") { return .final_ }
        if lower.contains("test") { return .test }
        if lower.contains("project") { return .project }
        if lower.contains("present") { return .presentation }
        if lower.contains("lab") { return .lab }
        return .test
    }

    private func loadExams() {
        if let decoded = database.loadCollection(forKey: examsKey, as: [Exam].self) {
            exams = decoded
        }
    }
}

nonisolated struct ExamStudySuggestion: Identifiable, Sendable {
    let id: UUID = UUID()
    let icon: String
    let title: String
    let message: String
    let color: String
    let priority: Int
}
