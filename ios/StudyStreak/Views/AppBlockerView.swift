import SwiftUI

struct AppBlockerView: View {
    @State private var appBlocker = AppBlockerService.shared
    @State private var showAddApp: Bool = false
    @State private var newAppName: String = ""
    @Environment(\.dismiss) private var dismiss

    private let suggestedApps = [
        "Instagram", "TikTok", "Snapchat", "X (Twitter)",
        "YouTube", "Reddit", "Facebook", "Discord",
        "Netflix", "Twitch", "Pinterest", "BeReal"
    ]

    var body: some View {
        NavigationStack {
            List {
                if !appBlocker.isAuthorized {
                    authorizationSection
                } else {
                    statusSection
                    appSelectionSection
                    suggestedAppsSection
                    infoSection
                }
            }
            .navigationTitle("App Blocker")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .alert("Add App", isPresented: $showAddApp) {
                TextField("App name", text: $newAppName)
                Button("Add") {
                    if !newAppName.isEmpty {
                        appBlocker.addApp(newAppName)
                        newAppName = ""
                    }
                }
                Button("Cancel", role: .cancel) { newAppName = "" }
            }
        }
    }

    private var authorizationSection: some View {
        Section {
            VStack(spacing: 16) {
                Image(systemName: "lock.app.dashed")
                    .font(.system(size: 44))
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse)

                Text("Block Distracting Apps")
                    .font(.title3.weight(.bold))

                Text("Enable app blocking to help you stay focused during study sessions. Selected apps will be blocked while you study.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    Task {
                        await appBlocker.requestAuthorization()
                    }
                } label: {
                    Label("Enable App Blocking", systemImage: "checkmark.shield.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)

                if let error = appBlocker.authorizationError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(.vertical, 20)
            .frame(maxWidth: .infinity)
        }
    }

    private var statusSection: some View {
        Section {
            HStack(spacing: 14) {
                Image(systemName: appBlocker.isBlocking ? "lock.fill" : "lock.open.fill")
                    .font(.title2)
                    .foregroundStyle(appBlocker.isBlocking ? .red : .green)
                    .frame(width: 40, height: 40)
                    .background((appBlocker.isBlocking ? Color.red : Color.green).opacity(0.12))
                    .clipShape(.rect(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(appBlocker.isBlocking ? "Apps Blocked" : "Apps Unblocked")
                        .font(.headline)
                    Text(appBlocker.isBlocking ? "Distracting apps are blocked while studying" : "Apps will be blocked when you start studying")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 4)
        }
    }

    private var appSelectionSection: some View {
        Section {
            if appBlocker.selectedAppNames.isEmpty {
                HStack {
                    Image(systemName: "app.badge.fill")
                        .foregroundStyle(.orange)
                    Text("No apps selected yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(appBlocker.selectedAppNames, id: \.self) { name in
                    HStack {
                        Image(systemName: "app.fill")
                            .foregroundStyle(.orange)
                        Text(name)
                            .font(.subheadline)
                        Spacer()
                        Button {
                            appBlocker.removeApp(name)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.red)
                        }
                    }
                }
            }

            Button {
                showAddApp = true
            } label: {
                Label("Add Custom App", systemImage: "plus.circle.fill")
                    .font(.subheadline.weight(.semibold))
            }

            if appBlocker.hasSelectedApps {
                Button(role: .destructive) {
                    appBlocker.clearSelection()
                } label: {
                    Label("Clear All", systemImage: "xmark.circle")
                        .font(.subheadline)
                }
            }
        } header: {
            Text("Blocked Apps")
        } footer: {
            Text("Selected apps will be blocked whenever you start a study session.")
        }
    }

    private var suggestedAppsSection: some View {
        Section("Suggested Apps") {
            let available = suggestedApps.filter { !appBlocker.selectedAppNames.contains($0) }
            if available.isEmpty {
                Text("All suggested apps added")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(available, id: \.self) { app in
                    Button {
                        appBlocker.addApp(app)
                    } label: {
                        HStack {
                            Image(systemName: "app")
                                .foregroundStyle(.secondary)
                            Text(app)
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "plus.circle")
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
        }
    }

    private var infoSection: some View {
        Section("How It Works") {
            InfoRow(icon: "play.fill", color: .green, text: "Start a study session to block selected apps")
            InfoRow(icon: "stop.fill", color: .red, text: "End the session to unblock all apps")
            InfoRow(icon: "moon.fill", color: .indigo, text: "Deep Focus mode also activates app blocking")
        }
    }
}

private struct InfoRow: View {
    let icon: String
    let color: Color
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 6))
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
