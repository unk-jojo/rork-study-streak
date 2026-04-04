import SwiftUI
import UserNotifications

struct TeacherNotificationSettingsView: View {
    @State private var isEnabled: Bool = TeacherPostNotificationService.shared.isEnabled
    @State private var systemPermissionGranted: Bool = false
    @State private var showPermissionAlert: Bool = false

    private let notifService = TeacherPostNotificationService.shared

    var body: some View {
        List {
            Section {
                HStack(spacing: 16) {
                    Image(systemName: "bell.badge.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.red)
                        .symbolRenderingMode(.hierarchical)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Teacher Post Alerts")
                            .font(.headline)
                        Text("Get notified when your teachers post new announcements, assignments, or news.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 8)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 0, trailing: 20))
            }

            Section {
                Toggle(isOn: $isEnabled) {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Enable Notifications")
                                .font(.body)
                            Text("Alerts for new teacher posts")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "bell.fill")
                            .foregroundStyle(.red)
                    }
                }
                .tint(.orange)
                .onChange(of: isEnabled) { _, newValue in
                    handleToggle(newValue)
                }
            } footer: {
                Text("When enabled, you'll receive notifications for new announcements and assignments from Google Classroom and Brightspace.")
            }

            if isEnabled {
                Section("What You'll Be Notified About") {
                    NotificationTypeRow(
                        icon: "megaphone.fill",
                        title: "Announcements",
                        subtitle: "Teacher announcements & updates",
                        color: .blue
                    )

                    NotificationTypeRow(
                        icon: "doc.text.fill",
                        title: "New Assignments",
                        subtitle: "When assignments are posted",
                        color: .orange
                    )

                    NotificationTypeRow(
                        icon: "newspaper.fill",
                        title: "Brightspace News",
                        subtitle: "Instructor posts & updates",
                        color: .purple
                    )
                }
            }

            if !systemPermissionGranted && isEnabled {
                Section {
                    Button {
                        openSettings()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Notifications Disabled in Settings")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                Text("Tap to open Settings and allow notifications")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "arrow.up.forward.app")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("Teacher Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await checkSystemPermission()
        }
    }

    private func handleToggle(_ enabled: Bool) {
        if enabled {
            Task {
                let granted = await notifService.requestPermission()
                systemPermissionGranted = granted
                notifService.isEnabled = true
            }
        } else {
            notifService.isEnabled = false
        }
    }

    private func checkSystemPermission() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        systemPermissionGranted = settings.authorizationStatus == .authorized
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

private struct NotificationTypeRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.white)
                .frame(width: 32, height: 32)
                .background(color)
                .clipShape(.rect(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        }
    }
}
