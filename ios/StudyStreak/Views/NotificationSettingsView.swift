import SwiftUI
import UserNotifications

struct NotificationSettingsView: View {
    private let notifService = NotificationService.shared
    private let teacherNotifService = TeacherPostNotificationService.shared

    @State private var systemPermissionGranted: Bool = false
    @State private var pendingCount: Int = 0

    @State private var studyReminderEnabled: Bool = NotificationService.shared.isStudyReminderEnabled
    @State private var studyReminderHour: Int = NotificationService.shared.studyReminderHour
    @State private var homeworkDueEnabled: Bool = NotificationService.shared.isHomeworkDueEnabled
    @State private var homeworkDueHours: Int = NotificationService.shared.homeworkDueHoursBefore
    @State private var examReminderEnabled: Bool = NotificationService.shared.isExamReminderEnabled
    @State private var classReminderEnabled: Bool = NotificationService.shared.isClassReminderEnabled
    @State private var classReminderMinutes: Int = NotificationService.shared.classReminderMinutesBefore
    @State private var streakReminderEnabled: Bool = NotificationService.shared.isStreakReminderEnabled
    @State private var streakReminderHour: Int = NotificationService.shared.streakReminderHour
    @State private var teacherPostsEnabled: Bool = TeacherPostNotificationService.shared.isEnabled
    @State private var motivationEnabled: Bool = NotificationService.shared.isMotivationEnabled
    @State private var weeklyReportEnabled: Bool = NotificationService.shared.isWeeklyReportEnabled

    private let studyHourOptions = Array(6...23)
    private let homeworkHourOptions = [1, 2, 3, 6, 12, 24]
    private let classMinuteOptions = [5, 10, 15, 20, 30]

    var body: some View {
        List {
            headerSection

            if !systemPermissionGranted {
                permissionBanner
            }

            statusSection
            studySection
            academicSection
            socialSection
            insightsSection
            dangerZone
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.large)
        .task {
            await refreshStatus()
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        Section {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.red.opacity(0.15), .orange.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 64, height: 64)

                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 28))
                        .foregroundStyle(.red)
                        .symbolRenderingMode(.hierarchical)
                }

                VStack(spacing: 4) {
                    Text("Stay on Track")
                        .font(.headline)
                    Text("Get timely reminders for classes, exams, homework, and study sessions.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Permission Banner

    private var permissionBanner: some View {
        Section {
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.title3)
                        .foregroundStyle(.yellow)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Notifications Disabled")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Tap to open Settings and allow notifications")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.forward.app")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    // MARK: - Status

    private var statusSection: some View {
        Section {
            HStack(spacing: 16) {
                StatusPill(
                    icon: "bell.fill",
                    value: "\(pendingCount)",
                    label: "Scheduled",
                    color: .blue
                )

                StatusPill(
                    icon: "checkmark.shield.fill",
                    value: systemPermissionGranted ? "On" : "Off",
                    label: "Permission",
                    color: systemPermissionGranted ? .green : .red
                )

                StatusPill(
                    icon: "gearshape.fill",
                    value: "\(activeCount)",
                    label: "Active Types",
                    color: .purple
                )
            }
            .padding(.vertical, 4)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
        }
    }

    private var activeCount: Int {
        [studyReminderEnabled, homeworkDueEnabled, examReminderEnabled,
         classReminderEnabled, streakReminderEnabled, teacherPostsEnabled,
         motivationEnabled, weeklyReportEnabled].filter { $0 }.count
    }

    // MARK: - Study Reminders

    private var studySection: some View {
        Section {
            NotificationToggleRow(
                icon: "books.vertical.fill",
                title: "Daily Study Reminder",
                subtitle: "Reminds you to study every day",
                color: .blue,
                isOn: $studyReminderEnabled
            )
            .onChange(of: studyReminderEnabled) { _, newValue in
                notifService.isStudyReminderEnabled = newValue
                refreshCountAsync()
            }

            if studyReminderEnabled {
                Picker(selection: $studyReminderHour) {
                    ForEach(studyHourOptions, id: \.self) { hour in
                        Text(formatHour(hour)).tag(hour)
                    }
                } label: {
                    Label {
                        Text("Reminder Time")
                    } icon: {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.blue)
                    }
                }
                .onChange(of: studyReminderHour) { _, newValue in
                    notifService.studyReminderHour = newValue
                }
            }

            NotificationToggleRow(
                icon: "flame.fill",
                title: "Streak Protection",
                subtitle: "Alert if you haven't studied today",
                color: .orange,
                isOn: $streakReminderEnabled
            )
            .onChange(of: streakReminderEnabled) { _, newValue in
                notifService.isStreakReminderEnabled = newValue
                refreshCountAsync()
            }

            if streakReminderEnabled {
                Picker(selection: $streakReminderHour) {
                    ForEach(studyHourOptions, id: \.self) { hour in
                        Text(formatHour(hour)).tag(hour)
                    }
                } label: {
                    Label {
                        Text("Streak Alert Time")
                    } icon: {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .onChange(of: streakReminderHour) { _, newValue in
                    notifService.streakReminderHour = newValue
                }
            }
        } header: {
            SectionHeaderLabel(icon: "sparkles", title: "Study", color: .blue)
        }
    }

    // MARK: - Academic

    private var academicSection: some View {
        Section {
            NotificationToggleRow(
                icon: "text.book.closed.fill",
                title: "Homework Due",
                subtitle: "Alerts before assignments are due",
                color: .orange,
                isOn: $homeworkDueEnabled
            )
            .onChange(of: homeworkDueEnabled) { _, newValue in
                notifService.isHomeworkDueEnabled = newValue
                refreshCountAsync()
            }

            if homeworkDueEnabled {
                Picker(selection: $homeworkDueHours) {
                    ForEach(homeworkHourOptions, id: \.self) { hours in
                        Text(hours == 1 ? "1 hour before" : "\(hours) hours before").tag(hours)
                    }
                } label: {
                    Label {
                        Text("Alert Time")
                    } icon: {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.orange)
                    }
                }
                .onChange(of: homeworkDueHours) { _, newValue in
                    notifService.homeworkDueHoursBefore = newValue
                }
            }

            NotificationToggleRow(
                icon: "graduationcap.fill",
                title: "Exam Reminders",
                subtitle: "1 week, 1 day, and custom alerts",
                color: .red,
                isOn: $examReminderEnabled
            )
            .onChange(of: examReminderEnabled) { _, newValue in
                notifService.isExamReminderEnabled = newValue
                refreshCountAsync()
            }

            NotificationToggleRow(
                icon: "clock.fill",
                title: "Class Reminders",
                subtitle: "Before each class starts",
                color: .green,
                isOn: $classReminderEnabled
            )
            .onChange(of: classReminderEnabled) { _, newValue in
                notifService.isClassReminderEnabled = newValue
                refreshCountAsync()
            }

            if classReminderEnabled {
                Picker(selection: $classReminderMinutes) {
                    ForEach(classMinuteOptions, id: \.self) { min in
                        Text("\(min) min before").tag(min)
                    }
                } label: {
                    Label {
                        Text("Lead Time")
                    } icon: {
                        Image(systemName: "clock.fill")
                            .foregroundStyle(.green)
                    }
                }
                .onChange(of: classReminderMinutes) { _, newValue in
                    notifService.classReminderMinutesBefore = newValue
                }
            }
        } header: {
            SectionHeaderLabel(icon: "book.fill", title: "Academic", color: .red)
        }
    }

    // MARK: - Social / LMS

    private var socialSection: some View {
        Section {
            NotificationToggleRow(
                icon: "megaphone.fill",
                title: "Teacher Posts",
                subtitle: "New announcements & assignments",
                color: .purple,
                isOn: $teacherPostsEnabled
            )
            .onChange(of: teacherPostsEnabled) { _, newValue in
                if newValue {
                    Task {
                        let granted = await teacherNotifService.requestPermission()
                        if granted {
                            teacherNotifService.isEnabled = true
                        }
                    }
                } else {
                    teacherNotifService.isEnabled = false
                }
            }
        } header: {
            SectionHeaderLabel(icon: "building.columns.fill", title: "Classroom & LMS", color: .purple)
        } footer: {
            Text("Alerts for new posts from Google Classroom and Brightspace.")
        }
    }

    // MARK: - Insights

    private var insightsSection: some View {
        Section {
            NotificationToggleRow(
                icon: "lightbulb.fill",
                title: "Daily Motivation",
                subtitle: "Inspirational study quote at 9 AM",
                color: .yellow,
                isOn: $motivationEnabled
            )
            .onChange(of: motivationEnabled) { _, newValue in
                notifService.isMotivationEnabled = newValue
                refreshCountAsync()
            }

            NotificationToggleRow(
                icon: "chart.bar.fill",
                title: "Weekly Report",
                subtitle: "Study summary every Sunday",
                color: .teal,
                isOn: $weeklyReportEnabled
            )
            .onChange(of: weeklyReportEnabled) { _, newValue in
                notifService.isWeeklyReportEnabled = newValue
                refreshCountAsync()
            }
        } header: {
            SectionHeaderLabel(icon: "chart.line.uptrend.xyaxis", title: "Insights", color: .teal)
        }
    }

    // MARK: - Danger Zone

    private var dangerZone: some View {
        Section {
            Button(role: .destructive) {
                notifService.cancelAllNotifications()
                studyReminderEnabled = false
                homeworkDueEnabled = false
                examReminderEnabled = false
                classReminderEnabled = false
                streakReminderEnabled = false
                teacherPostsEnabled = false
                motivationEnabled = false
                weeklyReportEnabled = false

                notifService.isStudyReminderEnabled = false
                notifService.isHomeworkDueEnabled = false
                notifService.isExamReminderEnabled = false
                notifService.isClassReminderEnabled = false
                notifService.isStreakReminderEnabled = false
                notifService.isMotivationEnabled = false
                notifService.isWeeklyReportEnabled = false
                teacherNotifService.isEnabled = false

                refreshCountAsync()
            } label: {
                HStack {
                    Image(systemName: "bell.slash.fill")
                    Text("Turn Off All Notifications")
                }
            }
        } footer: {
            Text("This will cancel all scheduled notifications and disable all alerts.")
        }
    }

    // MARK: - Helpers

    private func refreshStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        systemPermissionGranted = settings.authorizationStatus == .authorized
        pendingCount = await notifService.getPendingCount()
    }

    private func refreshCountAsync() {
        Task {
            try? await Task.sleep(for: .milliseconds(500))
            pendingCount = await notifService.getPendingCount()
        }
    }

    private func formatHour(_ hour: Int) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let calendar = Calendar.current
        let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return formatter.string(from: date)
    }
}

// MARK: - Supporting Views

private struct NotificationToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(color.gradient)
                    .clipShape(.rect(cornerRadius: 7))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .tint(.green)
    }
}

private struct StatusPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.subheadline, design: .rounded).bold())
                .foregroundStyle(.primary)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.08))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct SectionHeaderLabel: View {
    let icon: String
    let title: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .foregroundStyle(color)
                .font(.caption)
            Text(title)
        }
    }
}
