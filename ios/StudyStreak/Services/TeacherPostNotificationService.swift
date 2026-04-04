import Foundation
import UserNotifications

final class TeacherPostNotificationService: @unchecked Sendable {
    static let shared = TeacherPostNotificationService()

    private let seenAnnouncementsKey = "seen_gc_announcement_ids"
    private let seenCourseWorkKey = "seen_gc_coursework_ids"
    private let seenBSNewsKey = "seen_bs_news_ids"
    private let notificationsEnabledKey = "teacher_post_notifications_enabled"
    private let defaults = UserDefaults.standard

    private init() {}

    var isEnabled: Bool {
        get { defaults.bool(forKey: notificationsEnabledKey) }
        set { defaults.set(newValue, forKey: notificationsEnabledKey) }
    }

    func requestPermission() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])
        } catch {
            return false
        }
    }

    // MARK: - Google Classroom

    func checkForNewAnnouncements(announcements: [String: [GCAnnouncement]], courses: [GCCourse]) {
        guard isEnabled else { return }

        var seenIds = Set(defaults.stringArray(forKey: seenAnnouncementsKey) ?? [])
        let isFirstLoad = seenIds.isEmpty
        var newIds: [String] = []

        for course in courses {
            guard let items = announcements[course.id] else { continue }
            for item in items {
                if !seenIds.contains(item.id) {
                    newIds.append(item.id)
                    if !isFirstLoad {
                        scheduleAnnouncementNotification(announcement: item, courseName: course.name)
                    }
                }
            }
        }

        if !newIds.isEmpty {
            seenIds.formUnion(newIds)
            defaults.set(Array(seenIds), forKey: seenAnnouncementsKey)
        }
    }

    func checkForNewCourseWork(courseWork: [String: [GCCourseWork]], courses: [GCCourse]) {
        guard isEnabled else { return }

        var seenIds = Set(defaults.stringArray(forKey: seenCourseWorkKey) ?? [])
        let isFirstLoad = seenIds.isEmpty
        var newIds: [String] = []

        for course in courses {
            guard let items = courseWork[course.id] else { continue }
            for item in items {
                if !seenIds.contains(item.id) {
                    newIds.append(item.id)
                    if !isFirstLoad {
                        scheduleCourseWorkNotification(work: item, courseName: course.name)
                    }
                }
            }
        }

        if !newIds.isEmpty {
            seenIds.formUnion(newIds)
            defaults.set(Array(seenIds), forKey: seenCourseWorkKey)
        }
    }

    // MARK: - Brightspace

    func checkForNewBSNews(newsItems: [Int: [BSNewsItem]], enrollments: [BSMyEnrollment]) {
        guard isEnabled else { return }

        var seenIds = Set(defaults.stringArray(forKey: seenBSNewsKey) ?? [])
        let isFirstLoad = seenIds.isEmpty
        var newIds: [String] = []

        for enrollment in enrollments {
            guard let items = newsItems[enrollment.orgUnit.id] else { continue }
            for item in items {
                let itemId = "\(item.id)"
                if !seenIds.contains(itemId) {
                    newIds.append(itemId)
                    if !isFirstLoad {
                        scheduleBSNewsNotification(news: item, courseName: enrollment.orgUnit.name)
                    }
                }
            }
        }

        if !newIds.isEmpty {
            seenIds.formUnion(newIds)
            defaults.set(Array(seenIds), forKey: seenBSNewsKey)
        }
    }

    // MARK: - Schedule Notifications

    private func scheduleAnnouncementNotification(announcement: GCAnnouncement, courseName: String) {
        let content = UNMutableNotificationContent()
        content.title = "New Announcement"
        content.subtitle = courseName
        content.body = String(announcement.text.prefix(200))
        content.sound = .default
        content.categoryIdentifier = "TEACHER_POST"

        let request = UNNotificationRequest(
            identifier: "gc_announcement_\(announcement.id)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func scheduleCourseWorkNotification(work: GCCourseWork, courseName: String) {
        let content = UNMutableNotificationContent()
        content.title = "New Assignment Posted"
        content.subtitle = courseName
        content.body = work.title
        if let due = work.formattedDueDate {
            content.body += " — Due: \(due)"
        }
        content.sound = .default
        content.categoryIdentifier = "TEACHER_POST"

        let request = UNNotificationRequest(
            identifier: "gc_coursework_\(work.id)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }

    private func scheduleBSNewsNotification(news: BSNewsItem, courseName: String) {
        let content = UNMutableNotificationContent()
        content.title = "New Post from Instructor"
        content.subtitle = courseName
        content.body = news.title ?? "New update available"
        content.sound = .default
        content.categoryIdentifier = "TEACHER_POST"

        let request = UNNotificationRequest(
            identifier: "bs_news_\(news.id)",
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
        )
        UNUserNotificationCenter.current().add(request)
    }

    func clearSeenData() {
        defaults.removeObject(forKey: seenAnnouncementsKey)
        defaults.removeObject(forKey: seenCourseWorkKey)
        defaults.removeObject(forKey: seenBSNewsKey)
    }
}
