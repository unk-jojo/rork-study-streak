import Foundation
import UserNotifications

final class NotificationService: @unchecked Sendable {
    static let shared = NotificationService()

    private let defaults = UserDefaults.standard

    private let studyReminderEnabledKey = "notif_study_reminder_enabled"
    private let studyReminderTimeKey = "notif_study_reminder_time"
    private let homeworkDueEnabledKey = "notif_homework_due_enabled"
    private let homeworkDueHoursKey = "notif_homework_due_hours"
    private let examReminderEnabledKey = "notif_exam_reminder_enabled"
    private let classReminderEnabledKey = "notif_class_reminder_enabled"
    private let classReminderMinutesKey = "notif_class_reminder_minutes"
    private let streakReminderEnabledKey = "notif_streak_reminder_enabled"
    private let streakReminderTimeKey = "notif_streak_reminder_time"
    private let motivationEnabledKey = "notif_motivation_enabled"
    private let weeklyReportEnabledKey = "notif_weekly_report_enabled"

    private init() {
        if !defaults.bool(forKey: "notif_defaults_set") {
            defaults.set(true, forKey: studyReminderEnabledKey)
            defaults.set(true, forKey: homeworkDueEnabledKey)
            defaults.set(true, forKey: examReminderEnabledKey)
            defaults.set(true, forKey: classReminderEnabledKey)
            defaults.set(true, forKey: streakReminderEnabledKey)
            defaults.set(true, forKey: motivationEnabledKey)
            defaults.set(true, forKey: weeklyReportEnabledKey)
            defaults.set(true, forKey: "notif_defaults_set")
        }
    }

    // MARK: - Settings

    var isStudyReminderEnabled: Bool {
        get { defaults.bool(forKey: studyReminderEnabledKey) }
        set { defaults.set(newValue, forKey: studyReminderEnabledKey); if newValue { scheduleDailyStudyReminder() } else { cancelNotifications(prefix: "daily_study") } }
    }

    var studyReminderHour: Int {
        get { let v = defaults.integer(forKey: studyReminderTimeKey); return v == 0 ? 18 : v }
        set { defaults.set(newValue, forKey: studyReminderTimeKey); if isStudyReminderEnabled { scheduleDailyStudyReminder() } }
    }

    var isHomeworkDueEnabled: Bool {
        get { defaults.bool(forKey: homeworkDueEnabledKey) }
        set { defaults.set(newValue, forKey: homeworkDueEnabledKey); if !newValue { cancelNotifications(prefix: "hw_due") } }
    }

    var homeworkDueHoursBefore: Int {
        get { let v = defaults.integer(forKey: homeworkDueHoursKey); return v == 0 ? 2 : v }
        set { defaults.set(newValue, forKey: homeworkDueHoursKey) }
    }

    var isExamReminderEnabled: Bool {
        get { defaults.bool(forKey: examReminderEnabledKey) }
        set { defaults.set(newValue, forKey: examReminderEnabledKey); if !newValue { cancelNotifications(prefix: "exam_") } }
    }

    var isClassReminderEnabled: Bool {
        get { defaults.bool(forKey: classReminderEnabledKey) }
        set { defaults.set(newValue, forKey: classReminderEnabledKey); if newValue { rescheduleAllClassReminders() } else { cancelNotifications(prefix: "class_") } }
    }

    var classReminderMinutesBefore: Int {
        get { let v = defaults.integer(forKey: classReminderMinutesKey); return v == 0 ? 10 : v }
        set { defaults.set(newValue, forKey: classReminderMinutesKey); if isClassReminderEnabled { rescheduleAllClassReminders() } }
    }

    var isStreakReminderEnabled: Bool {
        get { defaults.bool(forKey: streakReminderEnabledKey) }
        set { defaults.set(newValue, forKey: streakReminderEnabledKey); if newValue { scheduleStreakReminder() } else { cancelNotifications(prefix: "streak_") } }
    }

    var streakReminderHour: Int {
        get { let v = defaults.integer(forKey: streakReminderTimeKey); return v == 0 ? 20 : v }
        set { defaults.set(newValue, forKey: streakReminderTimeKey); if isStreakReminderEnabled { scheduleStreakReminder() } }
    }

    var isMotivationEnabled: Bool {
        get { defaults.bool(forKey: motivationEnabledKey) }
        set { defaults.set(newValue, forKey: motivationEnabledKey); if newValue { scheduleMotivationReminder() } else { cancelNotifications(prefix: "motivation_") } }
    }

    var isWeeklyReportEnabled: Bool {
        get { defaults.bool(forKey: weeklyReportEnabledKey) }
        set { defaults.set(newValue, forKey: weeklyReportEnabledKey); if newValue { scheduleWeeklyReport() } else { cancelNotifications(prefix: "weekly_") } }
    }

    // MARK: - Permission

    func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    func checkPermissionStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    // MARK: - Notification Categories

    func registerCategories() {
        let markDoneAction = UNNotificationAction(identifier: "MARK_DONE", title: "Mark Done", options: [])
        let snoozeAction = UNNotificationAction(identifier: "SNOOZE_30", title: "Snooze 30 min", options: [])
        let startStudyAction = UNNotificationAction(identifier: "START_STUDY", title: "Start Studying", options: [.foreground])

        let homeworkCategory = UNNotificationCategory(
            identifier: "HOMEWORK_DUE",
            actions: [markDoneAction, snoozeAction],
            intentIdentifiers: []
        )

        let examCategory = UNNotificationCategory(
            identifier: "EXAM_REMINDER",
            actions: [startStudyAction, snoozeAction],
            intentIdentifiers: []
        )

        let classCategory = UNNotificationCategory(
            identifier: "CLASS_REMINDER",
            actions: [],
            intentIdentifiers: []
        )

        let studyCategory = UNNotificationCategory(
            identifier: "STUDY_REMINDER",
            actions: [startStudyAction],
            intentIdentifiers: []
        )

        let streakCategory = UNNotificationCategory(
            identifier: "STREAK_REMINDER",
            actions: [startStudyAction],
            intentIdentifiers: []
        )

        let teacherCategory = UNNotificationCategory(
            identifier: "TEACHER_POST",
            actions: [],
            intentIdentifiers: []
        )

        let motivationCategory = UNNotificationCategory(
            identifier: "MOTIVATION",
            actions: [startStudyAction],
            intentIdentifiers: []
        )

        let weeklyCategory = UNNotificationCategory(
            identifier: "WEEKLY_REPORT",
            actions: [],
            intentIdentifiers: []
        )

        UNUserNotificationCenter.current().setNotificationCategories([
            homeworkCategory, examCategory, classCategory,
            studyCategory, streakCategory, teacherCategory,
            motivationCategory, weeklyCategory
        ])
    }

    // MARK: - Daily Study Reminder

    func scheduleDailyStudyReminder() {
        guard isStudyReminderEnabled else { return }
        cancelNotifications(prefix: "daily_study")

        let content = UNMutableNotificationContent()
        content.title = "Time to Study!"
        content.body = "Your daily study session is waiting. Stay consistent and crush your goals."
        content.sound = .default
        content.categoryIdentifier = "STUDY_REMINDER"

        var components = DateComponents()
        components.hour = studyReminderHour
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "daily_study_reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Homework Due Notifications

    func scheduleHomeworkDueNotification(id: UUID, title: String, className: String, dueDate: Date) {
        guard isHomeworkDueEnabled else { return }
        let triggerDate = dueDate.addingTimeInterval(-Double(homeworkDueHoursBefore) * 3600)
        guard triggerDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Assignment Due Soon"
        content.body = "\"\(title)\" for \(className) is due in \(homeworkDueHoursBefore) hour\(homeworkDueHoursBefore == 1 ? "" : "s")!"
        content.sound = .default
        content.categoryIdentifier = "HOMEWORK_DUE"
        content.userInfo = ["assignmentId": id.uuidString]

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "hw_due_\(id.uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)

        if dueDate.timeIntervalSince(Date()) > 86400 {
            let dayBeforeDate = dueDate.addingTimeInterval(-86400)
            if dayBeforeDate > Date() {
                let dayContent = UNMutableNotificationContent()
                dayContent.title = "Assignment Due Tomorrow"
                dayContent.body = "\"\(title)\" for \(className) is due tomorrow. Don't forget!"
                dayContent.sound = .default
                dayContent.categoryIdentifier = "HOMEWORK_DUE"
                dayContent.userInfo = ["assignmentId": id.uuidString]

                let dayComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: dayBeforeDate)
                let dayTrigger = UNCalendarNotificationTrigger(dateMatching: dayComponents, repeats: false)
                let dayRequest = UNNotificationRequest(identifier: "hw_due_day_\(id.uuidString)", content: dayContent, trigger: dayTrigger)
                UNUserNotificationCenter.current().add(dayRequest)
            }
        }
    }

    func cancelHomeworkNotification(id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: ["hw_due_\(id.uuidString)", "hw_due_day_\(id.uuidString)"]
        )
    }

    // MARK: - Exam Reminders

    func scheduleExamReminder(exam: Exam) {
        guard isExamReminderEnabled else { return }
        cancelExamReminder(examId: exam.id)

        guard exam.isReminderSet else { return }

        let triggerDate = exam.date.addingTimeInterval(-Double(exam.reminderMinutesBefore * 60))
        guard triggerDate > Date() else { return }

        let content = UNMutableNotificationContent()
        content.title = "Exam Reminder"
        content.body = "\(exam.title)\(exam.subjectName.isEmpty ? "" : " (\(exam.subjectName))") — \(exam.reminderLabel)"
        content.sound = .default
        content.categoryIdentifier = "EXAM_REMINDER"
        content.userInfo = ["examId": exam.id.uuidString]

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: "exam_\(exam.id.uuidString)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)

        if exam.daysUntil > 3 {
            let weekBeforeDate = exam.date.addingTimeInterval(-604800)
            if weekBeforeDate > Date() {
                let weekContent = UNMutableNotificationContent()
                weekContent.title = "Exam in 1 Week"
                weekContent.body = "\(exam.title) is in 7 days. Time to ramp up preparation!"
                weekContent.sound = .default
                weekContent.categoryIdentifier = "EXAM_REMINDER"

                let weekComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: weekBeforeDate)
                let weekTrigger = UNCalendarNotificationTrigger(dateMatching: weekComponents, repeats: false)
                let weekRequest = UNNotificationRequest(identifier: "exam_week_\(exam.id.uuidString)", content: weekContent, trigger: weekTrigger)
                UNUserNotificationCenter.current().add(weekRequest)
            }
        }

        if exam.daysUntil > 1 {
            let dayBeforeDate = exam.date.addingTimeInterval(-86400)
            if dayBeforeDate > Date() {
                let dayContent = UNMutableNotificationContent()
                dayContent.title = "Exam Tomorrow!"
                dayContent.body = "\(exam.title) is tomorrow. Do a final review tonight."
                dayContent.sound = UNNotificationSound.default
                dayContent.categoryIdentifier = "EXAM_REMINDER"

                let dayComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: dayBeforeDate)
                let dayTrigger = UNCalendarNotificationTrigger(dateMatching: dayComponents, repeats: false)
                let dayRequest = UNNotificationRequest(identifier: "exam_day_\(exam.id.uuidString)", content: dayContent, trigger: dayTrigger)
                UNUserNotificationCenter.current().add(dayRequest)
            }
        }
    }

    func cancelExamReminder(examId: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [
                "exam_\(examId.uuidString)",
                "exam_week_\(examId.uuidString)",
                "exam_day_\(examId.uuidString)"
            ]
        )
    }

    // MARK: - Class Reminders

    private var storedClasses: [ClassPeriod] = []

    func scheduleClassReminders(classes: [ClassPeriod]) {
        guard isClassReminderEnabled else { return }
        storedClasses = classes
        cancelNotifications(prefix: "class_")

        for classPeriod in classes {
            for day in classPeriod.days {
                let content = UNMutableNotificationContent()
                content.title = "Class Starting Soon"
                content.body = "\(classPeriod.name)\(classPeriod.location.isEmpty ? "" : " in \(classPeriod.location)") starts in \(classReminderMinutesBefore) min"
                content.sound = .default
                content.categoryIdentifier = "CLASS_REMINDER"

                let calendar = Calendar.current
                let hour = calendar.component(.hour, from: classPeriod.startTime)
                let minute = calendar.component(.minute, from: classPeriod.startTime)

                let adjustedMinute = minute - classReminderMinutesBefore
                var triggerHour = hour
                var triggerMinute = adjustedMinute
                if adjustedMinute < 0 {
                    triggerHour = hour - 1
                    triggerMinute = 60 + adjustedMinute
                }

                let systemWeekday: Int
                switch day {
                case .sunday: systemWeekday = 1
                case .monday: systemWeekday = 2
                case .tuesday: systemWeekday = 3
                case .wednesday: systemWeekday = 4
                case .thursday: systemWeekday = 5
                case .friday: systemWeekday = 6
                case .saturday: systemWeekday = 7
                }

                var components = DateComponents()
                components.weekday = systemWeekday
                components.hour = triggerHour
                components.minute = triggerMinute

                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
                let identifier = "class_\(classPeriod.id.uuidString)_\(day.rawValue)"
                let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
                UNUserNotificationCenter.current().add(request)
            }
        }
    }

    private func rescheduleAllClassReminders() {
        if !storedClasses.isEmpty {
            scheduleClassReminders(classes: storedClasses)
        }
    }

    // MARK: - Streak Reminder

    func scheduleStreakReminder() {
        guard isStreakReminderEnabled else { return }
        cancelNotifications(prefix: "streak_")

        let content = UNMutableNotificationContent()
        content.title = "Don't Break Your Streak!"
        content.body = "You haven't studied today yet. A quick session keeps your streak alive."
        content.sound = .default
        content.categoryIdentifier = "STREAK_REMINDER"

        var components = DateComponents()
        components.hour = streakReminderHour
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "streak_reminder", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Motivation

    func scheduleMotivationReminder() {
        guard isMotivationEnabled else { return }
        cancelNotifications(prefix: "motivation_")

        let messages = [
            "Small steps lead to big results. Study for just 15 minutes today!",
            "Your future self will thank you for studying now.",
            "Every expert was once a beginner. Keep going!",
            "Consistency beats intensity. Show up today.",
            "You're building something great, one study session at a time."
        ]

        let content = UNMutableNotificationContent()
        content.title = "Study Motivation"
        content.body = messages[Int.random(in: 0..<messages.count)]
        content.sound = .default
        content.categoryIdentifier = "MOTIVATION"

        var components = DateComponents()
        components.hour = 9
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "motivation_daily", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Weekly Report

    func scheduleWeeklyReport() {
        guard isWeeklyReportEnabled else { return }
        cancelNotifications(prefix: "weekly_")

        let content = UNMutableNotificationContent()
        content.title = "Weekly Study Report"
        content.body = "Your weekly study summary is ready! Open the app to see your progress."
        content.sound = .default
        content.categoryIdentifier = "WEEKLY_REPORT"

        var components = DateComponents()
        components.weekday = 1
        components.hour = 10
        components.minute = 0

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "weekly_report", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Snooze

    func snoozeNotification(originalId: String, title: String, body: String, categoryId: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = categoryId

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1800, repeats: false)
        let request = UNNotificationRequest(identifier: "snooze_\(originalId)", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    // MARK: - Setup All

    func setupAllNotifications(classes: [ClassPeriod] = []) {
        registerCategories()
        if isStudyReminderEnabled { scheduleDailyStudyReminder() }
        if isStreakReminderEnabled { scheduleStreakReminder() }
        if isMotivationEnabled { scheduleMotivationReminder() }
        if isWeeklyReportEnabled { scheduleWeeklyReport() }
        if isClassReminderEnabled && !classes.isEmpty { scheduleClassReminders(classes: classes) }
    }

    // MARK: - Helpers

    func cancelNotifications(prefix: String) {
        UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
            let ids = requests.filter { $0.identifier.hasPrefix(prefix) }.map(\.identifier)
            if !ids.isEmpty {
                UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
            }
        }
    }

    func cancelAllNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
    }

    func getPendingCount() async -> Int {
        await UNUserNotificationCenter.current().pendingNotificationRequests().count
    }
}
