import Foundation
import UserNotifications
import SwiftUI

@Observable
class ClassScheduleViewModel {
    var classes: [ClassPeriod] = []
    var exams: [Exam] = []
    var selectedDay: Weekday = .monday

    private let classesKey = "class_schedule_periods"
    private let examsKey = "class_schedule_exams"
    private let database = DatabaseService.shared

    init() {
        loadData()
        setCurrentDay()
    }

    private func setCurrentDay() {
        let weekday = Calendar.current.component(.weekday, from: Date())
        let mapping: [Int: Weekday] = [1: .sunday, 2: .monday, 3: .tuesday, 4: .wednesday, 5: .thursday, 6: .friday, 7: .saturday]
        selectedDay = mapping[weekday] ?? .monday
    }

    var classesForSelectedDay: [ClassPeriod] {
        classes
            .filter { $0.days.contains(selectedDay) }
            .sorted { $0.startTime < $1.startTime }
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

    func studySlots(for day: Weekday) -> [StudyTimeSlot] {
        let dayClasses = classes
            .filter { $0.days.contains(day) }
            .sorted { $0.startTime < $1.startTime }

        guard !dayClasses.isEmpty else { return [] }

        var slots: [StudyTimeSlot] = []
        let calendar = Calendar.current

        let schoolStart = calendar.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
        if let firstClass = dayClasses.first {
            let gap = Int(firstClass.startTime.timeIntervalSince(schoolStart) / 60)
            if gap >= 15 {
                slots.append(StudyTimeSlot(
                    startTime: schoolStart,
                    endTime: firstClass.startTime,
                    durationMinutes: gap,
                    beforeClass: firstClass.name,
                    afterClass: nil
                ))
            }
        }

        for i in 0..<(dayClasses.count - 1) {
            let current = dayClasses[i]
            let next = dayClasses[i + 1]
            let gap = Int(next.startTime.timeIntervalSince(current.endTime) / 60)
            if gap >= 15 {
                slots.append(StudyTimeSlot(
                    startTime: current.endTime,
                    endTime: next.startTime,
                    durationMinutes: gap,
                    beforeClass: next.name,
                    afterClass: current.name
                ))
            }
        }

        if let lastClass = dayClasses.last {
            let schoolEnd = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: Date()) ?? Date()
            let gap = Int(schoolEnd.timeIntervalSince(lastClass.endTime) / 60)
            if gap >= 30 {
                slots.append(StudyTimeSlot(
                    startTime: lastClass.endTime,
                    endTime: schoolEnd,
                    durationMinutes: gap,
                    beforeClass: nil,
                    afterClass: lastClass.name
                ))
            }
        }

        return slots
    }

    var todayStudySlots: [StudyTimeSlot] {
        studySlots(for: selectedDay)
    }

    var totalFreeMinutesToday: Int {
        todayStudySlots.reduce(0) { $0 + $1.durationMinutes }
    }

    var nextUpcomingClass: ClassPeriod? {
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        return classesForSelectedDay.first { cp in
            let startMins = cal.component(.hour, from: cp.startTime) * 60 + cal.component(.minute, from: cp.startTime)
            return startMins > nowMins
        }
    }

    var activeClass: ClassPeriod? {
        guard selectedDay == Weekday.current() else { return nil }
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: Date()) * 60 + cal.component(.minute, from: Date())
        return classesForSelectedDay.first { cp in
            let startMins = cal.component(.hour, from: cp.startTime) * 60 + cal.component(.minute, from: cp.startTime)
            let endMins = cal.component(.hour, from: cp.endTime) * 60 + cal.component(.minute, from: cp.endTime)
            return nowMins >= startMins && nowMins < endMins
        }
    }

    func classCountForDay(_ day: Weekday) -> Int {
        classes.filter { $0.days.contains(day) }.count
    }

    func totalMinutesForDay(_ day: Weekday) -> Int {
        classes.filter { $0.days.contains(day) }.reduce(0) { $0 + $1.durationMinutes }
    }

    var busiestDay: Weekday? {
        Weekday.allCases.max(by: { classCountForDay($0) < classCountForDay($1) })
    }

    var totalWeeklyClasses: Int {
        Weekday.allCases.reduce(0) { $0 + classCountForDay($1) }
    }

    var totalWeeklyMinutes: Int {
        Weekday.allCases.reduce(0) { $0 + totalMinutesForDay($1) }
    }

    func addClass(_ classPeriod: ClassPeriod) {
        classes.append(classPeriod)
        saveClasses()
        NotificationService.shared.scheduleClassReminders(classes: classes)
    }

    func updateClass(_ classPeriod: ClassPeriod) {
        if let index = classes.firstIndex(where: { $0.id == classPeriod.id }) {
            classes[index] = classPeriod
            saveClasses()
            NotificationService.shared.scheduleClassReminders(classes: classes)
        }
    }

    func deleteClass(_ classPeriod: ClassPeriod) {
        classes.removeAll { $0.id == classPeriod.id }
        saveClasses()
        NotificationService.shared.scheduleClassReminders(classes: classes)
    }

    func addExam(_ exam: Exam) {
        exams.append(exam)
        saveExams()
        if exam.isReminderSet {
            scheduleExamReminder(for: exam)
        }
        NotificationService.shared.scheduleExamReminder(exam: exam)
    }

    func updateExam(_ exam: Exam) {
        if let index = exams.firstIndex(where: { $0.id == exam.id }) {
            cancelExamReminder(for: exams[index])
            NotificationService.shared.cancelExamReminder(examId: exams[index].id)
            exams[index] = exam
            saveExams()
            if exam.isReminderSet {
                scheduleExamReminder(for: exam)
            }
            NotificationService.shared.scheduleExamReminder(exam: exam)
        }
    }

    func deleteExam(_ exam: Exam) {
        cancelExamReminder(for: exam)
        NotificationService.shared.cancelExamReminder(examId: exam.id)
        exams.removeAll { $0.id == exam.id }
        saveExams()
    }

    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    private func scheduleExamReminder(for exam: Exam) {
        let content = UNMutableNotificationContent()
        content.title = "Exam Reminder"
        content.body = "\(exam.title) is coming up\(exam.subjectName.isEmpty ? "" : " for \(exam.subjectName)")!"
        content.sound = .default

        let triggerDate = exam.date.addingTimeInterval(-Double(exam.reminderMinutesBefore * 60))
        guard triggerDate > Date() else { return }

        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(identifier: exam.id.uuidString, content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(request)
    }

    private func cancelExamReminder(for exam: Exam) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [exam.id.uuidString])
    }

    private func saveClasses() {
        database.saveCollection(classes, forKey: classesKey)
    }

    private func saveExams() {
        database.saveCollection(exams, forKey: examsKey)
    }

    private func loadData() {
        if let decoded = database.loadCollection(forKey: classesKey, as: [ClassPeriod].self) {
            classes = decoded
        }
        if let decoded = database.loadCollection(forKey: examsKey, as: [Exam].self) {
            exams = decoded
        }
    }
}
