import SwiftUI
import UserNotifications

@Observable
class HomeworkViewModel {
    var assignments: [Assignment] = []
    var selectedFilter: AssignmentFilter = .upcoming
    var selectedClassName: String? = nil
    var selectedSort: SortOption = .dueDate
    var isImportingFromClassroom: Bool = false
    var importError: String?
    var searchText: String = ""
    var recentlyCompletedId: UUID?
    var showCelebration: Bool = false
    var activeTimerAssignmentId: UUID?
    var timerElapsedSeconds: Int = 0
    private var timerTask: Task<Void, Never>?

    private let storageKey = "homework_assignments"
    private let streakKey = "homework_streak_data"
    private let database = DatabaseService.shared

    nonisolated enum AssignmentFilter: String, CaseIterable, Sendable {
        case upcoming = "Upcoming"
        case dueToday = "Today"
        case overdue = "Overdue"
        case completed = "Done"
        case all = "All"

        var iconName: String {
            switch self {
            case .upcoming: return "clock.fill"
            case .dueToday: return "calendar"
            case .overdue: return "exclamationmark.triangle.fill"
            case .completed: return "checkmark.circle.fill"
            case .all: return "tray.full.fill"
            }
        }
    }

    nonisolated enum SortOption: String, CaseIterable, Sendable {
        case dueDate = "Due Date"
        case priority = "Priority"
        case className = "Class"
        case type = "Type"
        case created = "Date Added"
    }

    init() {
        loadAssignments()
    }

    var filteredAssignments: [Assignment] {
        var results = assignments

        if !searchText.isEmpty {
            results = results.filter {
                $0.title.localizedCaseInsensitiveContains(searchText) ||
                $0.className.localizedCaseInsensitiveContains(searchText) ||
                $0.description.localizedCaseInsensitiveContains(searchText)
            }
        }

        if let className = selectedClassName {
            results = results.filter { $0.className == className }
        }

        switch selectedFilter {
        case .upcoming:
            results = results.filter { !$0.isCompleted && !$0.isOverdue }
        case .dueToday:
            results = results.filter { $0.isDueToday }
        case .overdue:
            results = results.filter { $0.isOverdue }
        case .completed:
            results = results.filter { $0.isCompleted }
        case .all:
            break
        }

        return sortAssignments(results)
    }

    private func sortAssignments(_ assignments: [Assignment]) -> [Assignment] {
        assignments.sorted { a, b in
            if a.isCompleted != b.isCompleted { return !a.isCompleted }

            switch selectedSort {
            case .dueDate:
                return a.dueDate < b.dueDate
            case .priority:
                if a.priority.sortOrder != b.priority.sortOrder {
                    return a.priority.sortOrder < b.priority.sortOrder
                }
                return a.dueDate < b.dueDate
            case .className:
                if a.className != b.className {
                    return a.className < b.className
                }
                return a.dueDate < b.dueDate
            case .type:
                if a.type.rawValue != b.type.rawValue {
                    return a.type.rawValue < b.type.rawValue
                }
                return a.dueDate < b.dueDate
            case .created:
                return a.createdAt > b.createdAt
            }
        }
    }

    var dueTodayAssignments: [Assignment] {
        assignments.filter { $0.isDueToday && !$0.isCompleted }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var dueSoonAssignments: [Assignment] {
        assignments.filter { $0.isDueSoon && !$0.isDueToday && !$0.isCompleted }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var overdueAssignments: [Assignment] {
        assignments.filter { $0.isOverdue }
            .sorted { $0.dueDate < $1.dueDate }
    }

    var classNames: [String] {
        Array(Set(assignments.map(\.className))).sorted()
    }

    var pendingCount: Int {
        assignments.filter { !$0.isCompleted }.count
    }

    var overdueCount: Int {
        assignments.filter { $0.isOverdue }.count
    }

    var dueTodayCount: Int {
        assignments.filter { $0.isDueToday && !$0.isCompleted }.count
    }

    var dueSoonCount: Int {
        assignments.filter { $0.isDueSoon && !$0.isDueToday && !$0.isCompleted }.count
    }

    var completedCount: Int {
        assignments.filter(\.isCompleted).count
    }

    var totalCount: Int {
        assignments.count
    }

    var completionRate: Double {
        guard !assignments.isEmpty else { return 0 }
        return Double(completedCount) / Double(totalCount)
    }

    var completedThisWeek: Int {
        let weekStart = Calendar.current.date(from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) ?? Date()
        return assignments.filter { $0.isCompleted && ($0.completedAt ?? $0.createdAt) >= weekStart }.count
    }

    var totalEstimatedMinutes: Int {
        assignments.filter { !$0.isCompleted }.reduce(0) { $0 + $1.estimatedMinutes }
    }

    nonisolated struct DateGroup: Identifiable, Sendable {
        let id: String
        let title: String
        let icon: String
        let color: String
        var assignments: [Assignment]
    }

    var groupedAssignments: [DateGroup] {
        let filtered = filteredAssignments
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: today)!
        let endOfWeek = calendar.date(byAdding: .day, value: 7, to: today)!

        var overdue: [Assignment] = []
        var todayGroup: [Assignment] = []
        var tomorrowGroup: [Assignment] = []
        var thisWeek: [Assignment] = []
        var later: [Assignment] = []
        var completed: [Assignment] = []

        for a in filtered {
            if a.isCompleted {
                completed.append(a)
            } else if a.isOverdue {
                overdue.append(a)
            } else if calendar.isDateInToday(a.dueDate) {
                todayGroup.append(a)
            } else if calendar.isDateInTomorrow(a.dueDate) {
                tomorrowGroup.append(a)
            } else if a.dueDate < endOfWeek {
                thisWeek.append(a)
            } else {
                later.append(a)
            }
        }

        var groups: [DateGroup] = []
        if !overdue.isEmpty { groups.append(DateGroup(id: "overdue", title: "Overdue", icon: "exclamationmark.triangle.fill", color: "red", assignments: overdue)) }
        if !todayGroup.isEmpty { groups.append(DateGroup(id: "today", title: "Today", icon: "sun.max.fill", color: "orange", assignments: todayGroup)) }
        if !tomorrowGroup.isEmpty { groups.append(DateGroup(id: "tomorrow", title: "Tomorrow", icon: "sunrise.fill", color: "yellow", assignments: tomorrowGroup)) }
        if !thisWeek.isEmpty { groups.append(DateGroup(id: "thisweek", title: "This Week", icon: "calendar", color: "blue", assignments: thisWeek)) }
        if !later.isEmpty { groups.append(DateGroup(id: "later", title: "Later", icon: "calendar.badge.clock", color: "purple", assignments: later)) }
        if !completed.isEmpty { groups.append(DateGroup(id: "completed", title: "Completed", icon: "checkmark.circle.fill", color: "green", assignments: completed)) }
        return groups
    }

    func assignmentsForDate(_ date: Date) -> [Assignment] {
        let calendar = Calendar.current
        return assignments.filter { !$0.isCompleted && calendar.isDate($0.dueDate, inSameDayAs: date) }
    }

    func weekDates() -> [Date] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (-1...5).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
    }

    func addAssignment(_ assignment: Assignment) {
        assignments.append(assignment)
        saveAssignments()
        if assignment.reminderEnabled, let reminderDate = assignment.reminderDate {
            scheduleReminder(for: assignment, at: reminderDate)
        }
        NotificationService.shared.scheduleHomeworkDueNotification(
            id: assignment.id,
            title: assignment.title,
            className: assignment.className,
            dueDate: assignment.dueDate
        )
    }

    func updateAssignment(_ assignment: Assignment) {
        guard let index = assignments.firstIndex(where: { $0.id == assignment.id }) else { return }
        let old = assignments[index]
        assignments[index] = assignment
        saveAssignments()

        removeReminder(for: old.id)
        if assignment.reminderEnabled, let reminderDate = assignment.reminderDate {
            scheduleReminder(for: assignment, at: reminderDate)
        }
        NotificationService.shared.cancelHomeworkNotification(id: assignment.id)
        NotificationService.shared.scheduleHomeworkDueNotification(
            id: assignment.id,
            title: assignment.title,
            className: assignment.className,
            dueDate: assignment.dueDate
        )
    }

    func toggleCompletion(_ assignment: Assignment) {
        guard let index = assignments.firstIndex(where: { $0.id == assignment.id }) else { return }
        assignments[index].isCompleted.toggle()
        assignments[index].completedAt = assignments[index].isCompleted ? Date() : nil
        saveAssignments()
        if assignments[index].isCompleted {
            recentlyCompletedId = assignment.id
            removeReminder(for: assignment.id)
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                if recentlyCompletedId == assignment.id {
                    recentlyCompletedId = nil
                }
            }
        }
    }

    func toggleSubtask(assignmentId: UUID, subtaskId: UUID) {
        guard let aIndex = assignments.firstIndex(where: { $0.id == assignmentId }),
              let sIndex = assignments[aIndex].subtasks.firstIndex(where: { $0.id == subtaskId }) else { return }
        assignments[aIndex].subtasks[sIndex].isCompleted.toggle()

        let allDone = assignments[aIndex].subtasks.allSatisfy(\.isCompleted)
        if allDone && !assignments[aIndex].subtasks.isEmpty && !assignments[aIndex].isCompleted {
            assignments[aIndex].isCompleted = true
            assignments[aIndex].completedAt = Date()
            recentlyCompletedId = assignmentId
            removeReminder(for: assignmentId)
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                if recentlyCompletedId == assignmentId {
                    recentlyCompletedId = nil
                }
            }
        }

        saveAssignments()
    }

    func deleteAssignment(_ assignment: Assignment) {
        removeReminder(for: assignment.id)
        NotificationService.shared.cancelHomeworkNotification(id: assignment.id)
        assignments.removeAll { $0.id == assignment.id }
        saveAssignments()
    }

    func importFromGoogleClassroom(classroomViewModel: GoogleClassroomViewModel) {
        isImportingFromClassroom = true
        importError = nil

        var imported = 0
        let existingGCIds = Set(assignments.compactMap(\.googleClassroomWorkId))

        for course in classroomViewModel.courses {
            guard let work = classroomViewModel.courseWork[course.id] else { continue }
            for item in work {
                guard !existingGCIds.contains(item.id) else { continue }

                let dueDate = item.dueAsDate ?? Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
                let assignmentType = detectAssignmentType(from: item)
                let hoursUntilDue = dueDate.timeIntervalSince(Date()) / 3600
                let priority: Assignment.Priority = hoursUntilDue < 48 ? .high : hoursUntilDue < 120 ? .medium : .low

                let assignment = Assignment(
                    title: item.title,
                    className: course.name,
                    description: item.description ?? "",
                    dueDate: dueDate,
                    priority: priority,
                    reminderDate: Calendar.current.date(byAdding: .hour, value: -2, to: dueDate),
                    reminderEnabled: true,
                    googleClassroomCourseId: course.id,
                    googleClassroomWorkId: item.id,
                    type: assignmentType,
                    estimatedMinutes: estimateMinutes(for: assignmentType)
                )
                assignments.append(assignment)
                imported += 1

                if let reminderDate = assignment.reminderDate, reminderDate > Date() {
                    scheduleReminder(for: assignment, at: reminderDate)
                }
            }
        }

        saveAssignments()
        isImportingFromClassroom = false

        if imported == 0 {
            importError = "No new assignments to import"
        }
    }

    private func detectAssignmentType(from work: GCCourseWork) -> Assignment.AssignmentType {
        let titleLower = work.title.lowercased()
        let descLower = (work.description ?? "").lowercased()
        let combined = titleLower + " " + descLower

        switch work.workType {
        case "SHORT_ANSWER_QUESTION", "MULTIPLE_CHOICE_QUESTION":
            return .quiz
        default:
            break
        }

        if combined.contains("exam") || combined.contains("final") || combined.contains("midterm") || combined.contains("test") {
            return .exam
        }
        if combined.contains("quiz") {
            return .quiz
        }
        if combined.contains("essay") || combined.contains("write") || combined.contains("paper") {
            return .essay
        }
        if combined.contains("project") {
            return .project
        }
        if combined.contains("read") || combined.contains("chapter") {
            return .reading
        }
        if combined.contains("lab") || combined.contains("experiment") {
            return .lab
        }
        if combined.contains("present") || combined.contains("slide") {
            return .presentation
        }
        if combined.contains("worksheet") {
            return .worksheet
        }

        return .homework
    }

    private func estimateMinutes(for type: Assignment.AssignmentType) -> Int {
        switch type {
        case .homework: return 30
        case .essay: return 60
        case .project: return 90
        case .quiz: return 20
        case .exam: return 45
        case .reading: return 30
        case .lab: return 45
        case .presentation: return 60
        case .worksheet: return 20
        case .other: return 30
        }
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    private func scheduleReminder(for assignment: Assignment, at date: Date) {
        guard date > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Assignment Due Soon"
        content.body = "\(assignment.title) for \(assignment.className) is due soon!"
        content.sound = .default

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(identifier: assignment.id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func removeReminder(for id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    var currentStreak: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var checkDate = today
        let completedDates = Set(assignments.compactMap { $0.completedAt }.map { calendar.startOfDay(for: $0) })
        if completedDates.contains(today) {
            streak = 1
            checkDate = calendar.date(byAdding: .day, value: -1, to: today)!
        } else {
            checkDate = calendar.date(byAdding: .day, value: -1, to: today)!
            if !completedDates.contains(checkDate) { return 0 }
        }
        while completedDates.contains(checkDate) {
            streak += 1
            checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate)!
        }
        return streak
    }

    var todayWorkloadMinutes: Int {
        assignments.filter { $0.isDueToday && !$0.isCompleted }.reduce(0) { $0 + $1.estimatedMinutes }
    }

    var weeklyCompletionRate: Double {
        let calendar = Calendar.current
        let weekStart = calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date())) ?? Date()
        let weekAssignments = assignments.filter { $0.dueDate >= weekStart }
        guard !weekAssignments.isEmpty else { return 0 }
        let completed = weekAssignments.filter(\.isCompleted).count
        return Double(completed) / Double(weekAssignments.count)
    }

    var smartSuggestion: String? {
        if overdueCount > 0 {
            let quickest = overdueAssignments.min(by: { $0.estimatedMinutes < $1.estimatedMinutes })
            if let q = quickest, q.estimatedMinutes > 0 {
                return "Tackle \"\(q.title)\" first \u{2014} only \(q.estimatedMinutes)m!"
            }
            return "\(overdueCount) overdue \u{2014} start with the quickest one!"
        }
        if todayWorkloadMinutes > 180 {
            return "Heavy day (\(todayWorkloadMinutes / 60)h). Prioritize high-urgency items."
        }
        if dueTodayCount > 0 {
            return "\(dueTodayCount) due today. You\u{2019}ve got this!"
        }
        if currentStreak >= 3 {
            return "\(currentStreak)-day streak \u{1F525} Keep the momentum!"
        }
        if completionRate > 0.8 && pendingCount > 0 {
            return "Almost there! Just \(pendingCount) left."
        }
        return nil
    }

    func startTimer(for assignmentId: UUID) {
        stopTimer()
        activeTimerAssignmentId = assignmentId
        timerElapsedSeconds = 0
        timerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled {
                    timerElapsedSeconds += 1
                }
            }
        }
    }

    func stopTimer() {
        timerTask?.cancel()
        timerTask = nil
        activeTimerAssignmentId = nil
        timerElapsedSeconds = 0
    }

    var formattedTimerTime: String {
        let m = timerElapsedSeconds / 60
        let s = timerElapsedSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    func completeAllDueToday() {
        let todayItems = assignments.enumerated().filter { $0.element.isDueToday && !$0.element.isCompleted }
        for (index, _) in todayItems {
            assignments[index].isCompleted = true
            assignments[index].completedAt = Date()
            removeReminder(for: assignments[index].id)
        }
        if !todayItems.isEmpty {
            showCelebration = true
            saveAssignments()
            Task {
                try? await Task.sleep(for: .seconds(2))
                showCelebration = false
            }
        }
    }

    private func loadAssignments() {
        guard let decoded = database.loadCollection(forKey: storageKey, as: [Assignment].self) else { return }
        assignments = decoded
    }

    private func saveAssignments() {
        database.saveCollection(assignments, forKey: storageKey)
    }
}
