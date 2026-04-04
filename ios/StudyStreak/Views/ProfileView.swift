import SwiftUI
import LocalAuthentication

struct ProfileView: View {
    @Bindable var viewModel: StudyViewModel
    let authService: AuthenticationService
    @Environment(ThemeManager.self) private var themeManager
    @Environment(LocalizationManager.self) private var localization
    @State private var selectedSection: ProfileSection = .stats
    @State private var showEditName: Bool = false
    @State private var editedName: String = ""
    @State private var showSignOutConfirmation: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    @State private var showChangePassword: Bool = false
    @State private var showBiometricDeletePrompt: Bool = false
    @Environment(SecurityService.self) private var security
    @State private var currentPassword: String = ""
    @State private var newPassword: String = ""
    @State private var confirmNewPassword: String = ""
    @State private var showPasswordError: Bool = false
    @State private var passwordErrorMessage: String = ""
    @State private var showPasswordSuccess: Bool = false

    enum ProfileSection: CaseIterable {
        case stats
        case badges
        case leaderboard

        func title(_ localization: LocalizationManager) -> String {
            switch self {
            case .stats: return localization.localized("profile.stats")
            case .badges: return localization.localized("profile.badges")
            case .leaderboard: return localization.localized("profile.leaderboard")
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    profileHeader
                    statsOverviewRow
                    sectionPicker
                    sectionContent
                    settingsSection
                    accountActions
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(localization.localized("profile.title"))
            .navigationBarTitleDisplayMode(.inline)
            .alert(localization.localized("profile.editName"), isPresented: $showEditName) {
                TextField(localization.localized("profile.displayName"), text: $editedName)
                Button(localization.localized("common.save")) {
                    authService.updateDisplayName(editedName)
                }
                Button(localization.localized("common.cancel"), role: .cancel) {}
            }
            .sheet(isPresented: $showChangePassword) {
                changePasswordSheet
            }
            .confirmationDialog(localization.localized("profile.signOut"), isPresented: $showSignOutConfirmation, titleVisibility: .visible) {
                Button(localization.localized("profile.signOut"), role: .destructive) {
                    authService.signOut()
                }
                Button(localization.localized("common.cancel"), role: .cancel) {}
            } message: {
                Text(localization.localized("profile.signOutConfirm"))
            }
            .confirmationDialog(localization.localized("profile.deleteAccount"), isPresented: $showDeleteConfirmation, titleVisibility: .visible) {
                Button(localization.localized("profile.deleteAccount"), role: .destructive) {
                    if authService.canUseBiometrics {
                        showBiometricDeletePrompt = true
                    } else {
                        authService.deleteAccount()
                    }
                }
                Button(localization.localized("common.cancel"), role: .cancel) {}
            } message: {
                Text(localization.localized("profile.deleteConfirm"))
            }
            .alert("Verify Identity", isPresented: $showBiometricDeletePrompt) {
                Button("Authenticate", role: .destructive) {
                    Task {
                        let success = await security.authenticateForSensitiveAction(reason: "Verify your identity to delete your account")
                        if success {
                            authService.deleteAccount()
                        }
                    }
                }
                Button(localization.localized("common.cancel"), role: .cancel) {}
            } message: {
                Text("Biometric authentication is required to delete your account.")
            }
            .alert(localization.localized("common.error"), isPresented: $showPasswordError) {
                Button(localization.localized("common.ok")) {}
            } message: {
                Text(passwordErrorMessage)
            }
            .alert(localization.localized("settings.passwordChanged"), isPresented: $showPasswordSuccess) {
                Button(localization.localized("common.ok")) {}
            } message: {
                Text(localization.localized("settings.passwordUpdated"))
            }
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.15), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)

                avatarContent
                    .frame(width: 88, height: 88)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.1), radius: 8, y: 4)
            }

            VStack(spacing: 6) {
                Text(authService.currentUser?.displayName ?? localization.localized("common.student"))
                    .font(.title2.bold())

                if let email = authService.currentUser?.email {
                    Text(email)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 10) {
                if let provider = authService.currentUser?.authProvider {
                    HStack(spacing: 4) {
                        Image(systemName: providerIcon(provider))
                            .font(.caption2)
                        Text(providerLabel(provider))
                            .font(.caption.weight(.medium))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(providerColor(provider).gradient)
                    .clipShape(Capsule())
                }

                if let joined = authService.currentUser?.createdAt {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption2)
                        Text(joined, format: .dateTime.month(.abbreviated).year())
                            .font(.caption.weight(.medium))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
                }
            }

            Button {
                editedName = authService.currentUser?.displayName ?? ""
                showEditName = true
            } label: {
                Label(localization.localized("profile.editProfile"), systemImage: "pencil")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .tint(.orange)
            .clipShape(Capsule())
        }
        .padding(.vertical, 20)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var avatarContent: some View {
        if let photoURL = authService.currentUser?.photoURL,
           let url = URL(string: photoURL) {
            Color(.tertiarySystemFill)
                .overlay {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } else {
                            avatarFallback
                        }
                    }
                    .allowsHitTesting(false)
                }
        } else {
            avatarFallback
        }
    }

    private var avatarFallback: some View {
        LinearGradient(
            colors: [.orange, .red],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay {
            Text(initials)
                .font(.system(size: 30, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
        }
    }

    private var initials: String {
        let name = authService.currentUser?.displayName ?? "S"
        let parts = name.split(separator: " ")
        if parts.count >= 2 {
            return "\(parts[0].prefix(1))\(parts[1].prefix(1))".uppercased()
        }
        return String(name.prefix(2)).uppercased()
    }

    private var statsOverviewRow: some View {
        HStack(spacing: 0) {
            ProfileStatItem(value: String(format: "%.1f", viewModel.totalStudyHours), label: localization.localized("profile.hours"), icon: "clock.fill", color: .blue)

            Rectangle().fill(Color(.separator).opacity(0.3)).frame(width: 1, height: 36)

            ProfileStatItem(value: "\(viewModel.currentStreak)", label: localization.localized("profile.streak"), icon: "flame.fill", color: .orange)

            Rectangle().fill(Color(.separator).opacity(0.3)).frame(width: 1, height: 36)

            ProfileStatItem(value: "\(viewModel.earnedBadges.count)", label: localization.localized("profile.badges"), icon: "star.fill", color: .purple)

            Rectangle().fill(Color(.separator).opacity(0.3)).frame(width: 1, height: 36)

            ProfileStatItem(value: "\(viewModel.totalSessions)", label: localization.localized("profile.sessions"), icon: "checkmark.circle.fill", color: .green)
        }
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var sectionPicker: some View {
        HStack(spacing: 0) {
            ForEach(ProfileSection.allCases, id: \.self) { section in
                Button {
                    withAnimation(.snappy) { selectedSection = section }
                } label: {
                    Text(section.title(localization))
                        .font(.subheadline.bold())
                        .foregroundStyle(selectedSection == section ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selectedSection == section ? Color.orange : Color.clear)
                        .clipShape(Capsule())
                }
                .sensoryFeedback(.selection, trigger: selectedSection)
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .stats:
            statsSection
        case .badges:
            badgesSection
        case .leaderboard:
            leaderboardSection
        }
    }

    private var statsSection: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                ProfileMetricCard(icon: "clock.fill", title: localization.localized("profile.totalTime"), value: String(format: "%.1fh", viewModel.totalStudyHours), color: .blue)
                ProfileMetricCard(icon: "flame.fill", title: localization.localized("profile.longestStreak"), value: "\(viewModel.longestStreak)d", color: .orange)
            }
            HStack(spacing: 10) {
                ProfileMetricCard(icon: "checkmark.circle.fill", title: localization.localized("profile.sessions"), value: "\(viewModel.totalSessions)", color: .green)
                ProfileMetricCard(icon: "calendar.badge.checkmark", title: localization.localized("profile.studyDays"), value: "\(viewModel.totalStudyDays)", color: .teal)
            }
            HStack(spacing: 10) {
                ProfileMetricCard(icon: "trophy.fill", title: localization.localized("profile.bestDay"), value: bestDayValue, color: .yellow)
                ProfileMetricCard(icon: "books.vertical.fill", title: localization.localized("profile.subjects"), value: "\(viewModel.uniqueSubjectsStudied)", color: .purple)
            }

            consistencyCard

            if let next = viewModel.nextBadge {
                nextBadgeCard(next)
            }
        }
    }

    private var bestDayValue: String {
        if viewModel.bestStudyDayMinutes > 0 {
            return String(format: "%.0fm", viewModel.bestStudyDayMinutes)
        }
        return "--"
    }

    private var consistencyCard: some View {
        let consistency = viewModel.consistencyPercentage
        return VStack(spacing: 10) {
            HStack {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.caption)
                    .foregroundStyle(consistencyColor(consistency))
                Text(localization.localized("profile.consistency30"))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(String(format: "%.0f%%", consistency))
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(consistencyColor(consistency))
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(consistencyColor(consistency).gradient)
                        .frame(width: geo.size.width * (consistency / 100.0))
                }
            }
            .frame(height: 8)

            HStack {
                Text(consistencyMessage(consistency))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func consistencyColor(_ pct: Double) -> Color {
        if pct >= 80 { return .green }
        if pct >= 50 { return .orange }
        return .red
    }

    private func consistencyMessage(_ pct: Double) -> String {
        if pct >= 80 { return "Outstanding discipline! Keep it up." }
        if pct >= 50 { return "Good momentum. Aim for 80%+" }
        if pct > 0 { return "Study daily to build the habit." }
        return "Start studying to build consistency."
    }

    private func nextBadgeCard(_ next: Badge) -> some View {
        HStack(spacing: 12) {
            Image(systemName: next.iconName)
                .font(.title3)
                .foregroundStyle(.orange)
                .frame(width: 40, height: 40)
                .background(Color.orange.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text("Next: \(next.name)")
                    .font(.subheadline.bold())
                Text(next.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            nextBadgeProgress(next)
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [.orange.opacity(0.08), .yellow.opacity(0.04)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func nextBadgeProgress(_ badge: Badge) -> some View {
        let progress: Double = {
            switch badge.type {
            case .streak:
                return min(Double(viewModel.currentStreak) / Double(badge.requirement), 1.0)
            case .totalHours:
                return min(viewModel.totalStudyHours / Double(badge.requirement), 1.0)
            case .sessions:
                return min(Double(viewModel.totalSessions) / Double(badge.requirement), 1.0)
            case .subjects:
                return min(Double(viewModel.uniqueSubjectsStudied) / Double(badge.requirement), 1.0)
            }
        }()

        return ZStack {
            Circle()
                .stroke(Color(.quaternarySystemFill), lineWidth: 3)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(String(format: "%.0f%%", progress * 100))
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.orange)
        }
        .frame(width: 36, height: 36)
    }

    private var badgesSection: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            ForEach(Badge.allBadges) { badge in
                let isEarned = viewModel.earnedBadges.contains(where: { $0.id == badge.id })
                ProfileBadgeCard(badge: badge, isEarned: isEarned)
            }
        }
    }

    private var leaderboardSection: some View {
        let allEntries = leaderboardEntries()

        return VStack(spacing: 6) {
            ForEach(Array(allEntries.enumerated()), id: \.element.id) { index, entry in
                HStack(spacing: 12) {
                    Text("\(index + 1)")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(index < 3 ? .orange : .secondary)
                        .frame(width: 24)

                    if entry.isUser {
                        Image(systemName: "graduationcap.fill")
                            .font(.caption)
                            .foregroundStyle(.white)
                            .frame(width: 36, height: 36)
                            .background(LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .clipShape(Circle())
                    } else {
                        Text(entry.emoji)
                            .font(.headline)
                            .frame(width: 36, height: 36)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Circle())
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.name)
                            .font(.subheadline.weight(.medium))
                        Text("\(entry.streak)d streak")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Text(String(format: "%.0fh", entry.totalHours))
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(index < 3 ? .orange : .primary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(entry.isUser ? Color.orange.opacity(0.06) : Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(localization.localized("settings.title"))
                .font(.title3.bold())

            NavigationLink {
                SecuritySettingsView(authService: authService)
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "lock.shield.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                        .frame(width: 32, height: 32)
                        .background(Color.green.opacity(0.12))
                        .clipShape(.rect(cornerRadius: 8))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Security & Privacy")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text(security.securityLevel.label)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }

            VStack(spacing: 0) {
                HStack(spacing: 14) {
                    Image(systemName: "paintbrush.fill")
                        .font(.body)
                        .foregroundStyle(.purple)
                        .frame(width: 32, height: 32)
                        .background(Color.purple.opacity(0.12))
                        .clipShape(.rect(cornerRadius: 8))

                    Text(localization.localized("settings.appearance"))
                        .font(.subheadline)

                    Spacer()

                    HStack(spacing: 2) {
                        ForEach(ThemeManager.AppTheme.allCases, id: \.self) { theme in
                            Button {
                                withAnimation(.snappy) {
                                    themeManager.selectedTheme = theme
                                }
                            } label: {
                                Image(systemName: theme.icon)
                                    .font(.caption)
                                    .foregroundStyle(themeManager.selectedTheme == theme ? .white : .secondary)
                                    .frame(width: 30, height: 30)
                                    .background(themeManager.selectedTheme == theme ? Color.orange : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                            .sensoryFeedback(.selection, trigger: themeManager.selectedTheme)
                        }
                    }
                }
                .padding(14)

                if authService.canUseBiometrics {
                    Divider().padding(.leading, 60)

                    let lockEnabled = authService.isAppLockEnabled
                    HStack(spacing: 14) {
                        Image(systemName: biometricIcon)
                            .font(.body)
                            .foregroundStyle(.green)
                            .frame(width: 32, height: 32)
                            .background(Color.green.opacity(0.12))
                            .clipShape(.rect(cornerRadius: 8))

                        Text(biometricLabel)
                            .font(.subheadline)

                        Spacer()

                        Toggle("", isOn: Binding(
                            get: { lockEnabled },
                            set: { authService.toggleAppLock($0) }
                        ))
                        .labelsHidden()
                        .tint(.orange)
                    }
                    .padding(14)
                }

                if authService.isAppLockEnabled {
                    Divider().padding(.leading, 60)

                    Menu {
                        ForEach(AuthenticationService.AutoLockTimeout.allCases, id: \.self) { timeout in
                            Button {
                                authService.setAutoLockTimeout(timeout)
                            } label: {
                                HStack {
                                    Text(timeout.rawValue)
                                    if authService.autoLockTimeout == timeout {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "timer")
                                .font(.body)
                                .foregroundStyle(.blue)
                                .frame(width: 32, height: 32)
                                .background(Color.blue.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            Text(localization.localized("settings.autoLock"))
                                .font(.subheadline)
                                .foregroundStyle(.primary)

                            Spacer()

                            Text(authService.autoLockTimeout.rawValue)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                    }
                }

                if authService.currentUser?.authProvider == .email {
                    Divider().padding(.leading, 60)

                    Button {
                        currentPassword = ""
                        newPassword = ""
                        confirmNewPassword = ""
                        showChangePassword = true
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "key.fill")
                                .font(.body)
                                .foregroundStyle(.orange)
                                .frame(width: 32, height: 32)
                                .background(Color.orange.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            Text(localization.localized("settings.changePassword"))
                                .font(.subheadline)
                                .foregroundStyle(.primary)

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            NavigationLink {
                LanguageSettingsView()
            } label: {
                HStack(spacing: 14) {
                    Image(systemName: "globe")
                        .font(.body)
                        .foregroundStyle(.orange)
                        .frame(width: 32, height: 32)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(.rect(cornerRadius: 8))

                    Text(localization.localized("settings.language"))
                        .font(.subheadline)
                        .foregroundStyle(.primary)

                    Spacer()

                    Text("\(localization.currentLanguage.flag) \(localization.currentLanguage.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    private var accountActions: some View {
        VStack(spacing: 0) {
            Button {
                showSignOutConfirmation = true
            } label: {
                HStack {
                    Text(localization.localized("profile.signOut"))
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .font(.subheadline)
                }
                .foregroundStyle(.primary)
                .padding(14)
            }

            Divider().padding(.leading, 14)

            Button {
                showDeleteConfirmation = true
            } label: {
                HStack {
                    Text(localization.localized("profile.deleteAccount"))
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Image(systemName: "trash")
                        .font(.subheadline)
                }
                .foregroundStyle(.red)
                .padding(14)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var changePasswordSheet: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField(localization.localized("settings.currentPassword"), text: $currentPassword)
                    SecureField(localization.localized("settings.newPassword"), text: $newPassword)
                    SecureField(localization.localized("settings.confirmPassword"), text: $confirmNewPassword)
                }

                if !newPassword.isEmpty {
                    Section {
                        let strength = AuthenticationService.passwordStrength(newPassword)
                        HStack {
                            Text(localization.localized("settings.strength"))
                            Spacer()
                            Text(strength.label)
                                .foregroundStyle(strength.color)
                                .fontWeight(.medium)
                        }
                    }
                }
            }
            .navigationTitle(localization.localized("settings.changePassword"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(localization.localized("common.cancel")) { showChangePassword = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(localization.localized("common.save")) {
                        guard newPassword == confirmNewPassword else {
                            passwordErrorMessage = "New passwords don't match."
                            showPasswordError = true
                            return
                        }
                        let result = authService.changePassword(currentPassword: currentPassword, newPassword: newPassword)
                        switch result {
                        case .success:
                            showChangePassword = false
                            showPasswordSuccess = true
                        case .failure(let error):
                            passwordErrorMessage = error.localizedDescription
                            showPasswordError = true
                        }
                    }
                    .disabled(currentPassword.isEmpty || newPassword.isEmpty || confirmNewPassword.isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var biometricIcon: String {
        switch authService.biometricType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.fill"
        @unknown default: return "lock.fill"
        }
    }

    private var biometricLabel: String {
        switch authService.biometricType {
        case .faceID: return "Face ID"
        case .touchID: return "Touch ID"
        case .opticID: return "Optic ID"
        case .none: return "Biometrics"
        @unknown default: return "Biometrics"
        }
    }

    private func providerIcon(_ provider: AppUser.AuthProvider) -> String {
        switch provider {
        case .apple: return "apple.logo"
        case .google: return "g.circle.fill"
        case .email: return "envelope.fill"
        case .guest: return "person.crop.circle.dashed"
        }
    }

    private func providerLabel(_ provider: AppUser.AuthProvider) -> String {
        switch provider {
        case .apple: return "Apple ID"
        case .google: return "Google"
        case .email: return "Email"
        case .guest: return "Guest"
        }
    }

    private func providerColor(_ provider: AppUser.AuthProvider) -> Color {
        switch provider {
        case .apple: return .primary
        case .google: return .red
        case .email: return .orange
        case .guest: return .gray
        }
    }

    private func leaderboardEntries() -> [ProfileLeaderboardEntry] {
        var entries: [ProfileLeaderboardEntry] = viewModel.friends.map { friend in
            ProfileLeaderboardEntry(
                id: friend.id.uuidString,
                name: friend.name,
                emoji: friend.avatarEmoji,
                streak: friend.currentStreak,
                totalHours: friend.totalHours,
                isUser: false
            )
        }
        entries.append(ProfileLeaderboardEntry(
            id: "user",
            name: authService.currentUser?.displayName ?? localization.localized("common.you"),
            emoji: "🎓",
            streak: viewModel.currentStreak,
            totalHours: viewModel.totalStudyHours,
            isUser: true
        ))
        entries.sort { $0.totalHours > $1.totalHours }
        return entries
    }
}

private struct ProfileStatItem: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.headline.monospacedDigit())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ProfileMetricCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 36, height: 36)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.title3.bold().monospacedDigit())
            }

            Spacer()
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct ProfileLeaderboardEntry: Identifiable {
    let id: String
    let name: String
    let emoji: String
    let streak: Int
    let totalHours: Double
    let isUser: Bool
}

private struct ProfileBadgeCard: View {
    let badge: Badge
    let isEarned: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: badge.iconName)
                .font(.title2)
                .foregroundStyle(isEarned ? badgeColor : .secondary.opacity(0.3))
                .symbolEffect(.bounce, value: isEarned)
                .frame(width: 44, height: 44)
                .background(isEarned ? badgeColor.opacity(0.12) : Color(.tertiarySystemFill))
                .clipShape(Circle())

            Text(badge.name)
                .font(.caption.bold())
                .multilineTextAlignment(.center)
                .foregroundStyle(isEarned ? .primary : .secondary)

            Text(badge.description)
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .opacity(isEarned ? 1 : 0.55)
    }

    private var badgeColor: Color {
        switch badge.type {
        case .streak: return .orange
        case .totalHours: return .blue
        case .sessions: return .green
        case .subjects: return .purple
        }
    }
}
