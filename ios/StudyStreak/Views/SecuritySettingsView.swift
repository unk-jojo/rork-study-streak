import SwiftUI
import LocalAuthentication

struct SecuritySettingsView: View {
    let authService: AuthenticationService
    @Environment(SecurityService.self) private var security
    @State private var showDataWipeConfirm: Bool = false
    @State private var showSessionExpiryPicker: Bool = false
    @State private var showWipeAttemptsSheet: Bool = false
    @State private var requireBiometricForDelete: Bool = true
    @State private var securityScore: Int = 0
    @State private var appeared: Bool = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                securityScoreCard
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)

                if security.isJailbroken {
                    jailbreakWarning
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }

                authenticationSection
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)

                dataProtectionSection
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 20)

                sessionSection
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 24)

                privacySection
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 28)

                securityTips
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 32)
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Security & Privacy")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            updateSecurityScore()
            withAnimation(.spring(duration: 0.7, bounce: 0.2).delay(0.1)) {
                appeared = true
            }
        }
        .sheet(isPresented: $showWipeAttemptsSheet) {
            wipeAttemptsSheet
        }
        .confirmationDialog(
            "Enable Data Wipe",
            isPresented: $showDataWipeConfirm,
            titleVisibility: .visible
        ) {
            Button("Enable Data Wipe", role: .destructive) {
                security.setDataWipeEnabled(true)
                updateSecurityScore()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("After \(security.maxWipeAttempts) failed login attempts, all app data will be permanently erased. This cannot be undone.")
        }
    }

    private var securityScoreCard: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 8)
                    .frame(width: 120, height: 120)

                Circle()
                    .trim(from: 0, to: Double(securityScore) / 100.0)
                    .stroke(
                        scoreGradient,
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 1.0, bounce: 0.2), value: securityScore)

                VStack(spacing: 2) {
                    Text("\(securityScore)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .animation(.snappy, value: securityScore)

                    Text("/ 100")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: security.securityLevel.icon)
                        .font(.subheadline.weight(.semibold))
                    Text(security.securityLevel.label)
                        .font(.headline)
                }
                .foregroundStyle(scoreColor)

                Text("Your security posture based on enabled protections")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private var scoreGradient: LinearGradient {
        switch security.securityLevel {
        case .excellent:
            return LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
        case .good:
            return LinearGradient(colors: [.blue, .cyan], startPoint: .leading, endPoint: .trailing)
        case .fair:
            return LinearGradient(colors: [.orange, .yellow], startPoint: .leading, endPoint: .trailing)
        case .needsAttention:
            return LinearGradient(colors: [.red, .orange], startPoint: .leading, endPoint: .trailing)
        }
    }

    private var scoreColor: Color {
        switch security.securityLevel {
        case .excellent: return .green
        case .good: return .blue
        case .fair: return .orange
        case .needsAttention: return .red
        }
    }

    private var jailbreakWarning: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.15))
                    .frame(width: 44, height: 44)
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.title3)
                    .foregroundStyle(.red)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Device Compromised")
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                Text("This device may be jailbroken. Your data security cannot be guaranteed.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.red.opacity(0.06))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.red.opacity(0.15), lineWidth: 1)
        )
    }

    private var authenticationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SecuritySectionHeader(title: "Authentication", icon: "lock.shield.fill", color: .green)

            VStack(spacing: 0) {
                SecurityToggleRow(
                    icon: biometricIcon,
                    title: biometricLabel,
                    subtitle: authService.canUseBiometrics ? "Require biometric to unlock" : "Not available on this device",
                    color: .green,
                    isOn: Binding(
                        get: { authService.isAppLockEnabled },
                        set: {
                            authService.toggleAppLock($0)
                            updateSecurityScore()
                        }
                    ),
                    isDisabled: !authService.canUseBiometrics
                )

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

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Auto-Lock")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Lock after inactivity period")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }

                            Spacer()

                            Text(authService.autoLockTimeout.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())

                            Image(systemName: "chevron.up.chevron.down")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                    }
                }

                Divider().padding(.leading, 60)

                SecurityInfoRow(
                    icon: "person.badge.key.fill",
                    title: "Auth Provider",
                    value: authProviderLabel,
                    color: .purple
                )

                if let lastLogin = authService.currentUser?.lastLoginAt {
                    Divider().padding(.leading, 60)

                    SecurityInfoRow(
                        icon: "clock.badge.checkmark.fill",
                        title: "Last Sign In",
                        value: lastLogin.formatted(.relative(presentation: .named)),
                        color: .teal
                    )
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var dataProtectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SecuritySectionHeader(title: "Data Protection", icon: "lock.doc.fill", color: .orange)

            VStack(spacing: 0) {
                SecurityToggleRow(
                    icon: "trash.slash.fill",
                    title: "Erase Data on Failed Login",
                    subtitle: isDataWipeSubtitle,
                    color: .red,
                    isOn: Binding(
                        get: { security.isDataWipeEnabled },
                        set: { newValue in
                            if newValue {
                                showDataWipeConfirm = true
                            } else {
                                security.setDataWipeEnabled(false)
                                updateSecurityScore()
                            }
                        }
                    )
                )

                if security.isDataWipeEnabled {
                    Divider().padding(.leading, 60)

                    Button {
                        showWipeAttemptsSheet = true
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "number.circle.fill")
                                .font(.body)
                                .foregroundStyle(.orange)
                                .frame(width: 32, height: 32)
                                .background(Color.orange.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("Max Failed Attempts")
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                Text("Before data is erased")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }

                            Spacer()

                            Text("\(security.maxWipeAttempts)")
                                .font(.subheadline.weight(.semibold).monospacedDigit())
                                .foregroundStyle(.secondary)

                            Image(systemName: "chevron.right")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                        .padding(14)
                    }
                }

                Divider().padding(.leading, 60)

                SecurityInfoRow(
                    icon: "key.fill",
                    title: "Password Storage",
                    value: "Keychain (Encrypted)",
                    color: .green
                )

                Divider().padding(.leading, 60)

                SecurityInfoRow(
                    icon: "lock.rectangle.fill",
                    title: "Data at Rest",
                    value: "Device Protected",
                    color: .blue
                )
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var sessionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SecuritySectionHeader(title: "Session Management", icon: "person.badge.clock.fill", color: .blue)

            VStack(spacing: 0) {
                Menu {
                    ForEach(SecurityService.SessionExpiryOption.allCases, id: \.self) { option in
                        Button {
                            security.setSessionExpiry(option.rawValue)
                            updateSecurityScore()
                        } label: {
                            HStack {
                                Text(option.label)
                                if security.sessionExpiryDays == option.rawValue {
                                    Image(systemName: "checkmark")
                                }
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 14) {
                        Image(systemName: "hourglass.circle.fill")
                            .font(.body)
                            .foregroundStyle(.indigo)
                            .frame(width: 32, height: 32)
                            .background(Color.indigo.opacity(0.12))
                            .clipShape(.rect(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Session Expiry")
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                            Text("Auto sign out after inactivity")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }

                        Spacer()

                        Text(sessionExpiryLabel)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Capsule())

                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                }

                Divider().padding(.leading, 60)

                SecurityInfoRow(
                    icon: "calendar.badge.clock",
                    title: "Last Active",
                    value: security.lastActiveDate.formatted(.relative(presentation: .named)),
                    color: .teal
                )

                if authService.failedAttemptCount > 0 {
                    Divider().padding(.leading, 60)

                    HStack(spacing: 14) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.body)
                            .foregroundStyle(.orange)
                            .frame(width: 32, height: 32)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(.rect(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Failed Login Attempts")
                                .font(.subheadline)
                            Text("\(authService.failedAttemptCount) since last successful login")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text("\(authService.failedAttemptCount)")
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(.orange)
                    }
                    .padding(14)
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SecuritySectionHeader(title: "Privacy", icon: "hand.raised.fill", color: .purple)

            VStack(spacing: 0) {
                SecurityToggleRow(
                    icon: "camera.metering.none",
                    title: "Screenshot Protection",
                    subtitle: "Get notified when screenshots are taken",
                    color: .purple,
                    isOn: Binding(
                        get: { security.screenshotProtectionEnabled },
                        set: {
                            security.setScreenshotProtection($0)
                            updateSecurityScore()
                        }
                    )
                )
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var securityTips: some View {
        VStack(alignment: .leading, spacing: 12) {
            SecuritySectionHeader(title: "Recommendations", icon: "lightbulb.fill", color: .yellow)

            VStack(spacing: 8) {
                ForEach(tips, id: \.title) { tip in
                    HStack(spacing: 12) {
                        Image(systemName: tip.isComplete ? "checkmark.circle.fill" : "circle")
                            .font(.body)
                            .foregroundStyle(tip.isComplete ? .green : .secondary)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(tip.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(tip.isComplete ? .secondary : .primary)
                                .strikethrough(tip.isComplete)
                            Text(tip.subtitle)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }

                        Spacer()
                    }
                    .padding(12)
                    .background(tip.isComplete ? Color(.tertiarySystemFill).opacity(0.5) : Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                }
            }
        }
    }

    private var wipeAttemptsSheet: some View {
        NavigationStack {
            List {
                Section {
                    ForEach([10, 15, 20, 25, 30], id: \.self) { count in
                        Button {
                            security.setMaxWipeAttempts(count)
                            showWipeAttemptsSheet = false
                        } label: {
                            HStack {
                                Text("\(count) attempts")
                                    .foregroundStyle(.primary)
                                Spacer()
                                if security.maxWipeAttempts == count {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(.orange)
                                        .fontWeight(.semibold)
                                }
                            }
                        }
                    }
                } footer: {
                    Text("All app data will be permanently erased after this many consecutive failed login attempts.")
                }
            }
            .navigationTitle("Failed Attempt Limit")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { showWipeAttemptsSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var tips: [SecurityTip] {
        [
            SecurityTip(
                title: "Enable biometric lock",
                subtitle: "Protect app access with Face ID or Touch ID",
                isComplete: authService.isAppLockEnabled
            ),
            SecurityTip(
                title: "Use Sign in with Apple",
                subtitle: "Most secure authentication method",
                isComplete: authService.currentUser?.authProvider == .apple
            ),
            SecurityTip(
                title: "Enable data wipe protection",
                subtitle: "Erase data after too many failed attempts",
                isComplete: security.isDataWipeEnabled
            ),
            SecurityTip(
                title: "Set session expiry",
                subtitle: "Auto sign out after extended inactivity",
                isComplete: security.sessionExpiryDays <= 30
            ),
            SecurityTip(
                title: "Upgrade from guest account",
                subtitle: "Guest data isn't tied to an identity",
                isComplete: authService.currentUser?.authProvider != .guest
            ),
        ]
    }

    private func updateSecurityScore() {
        securityScore = security.calculateSecurityScore(
            isAppLockEnabled: authService.isAppLockEnabled,
            authProvider: authService.currentUser?.authProvider,
            hasBiometrics: authService.canUseBiometrics
        )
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
        case .faceID: return "Face ID Lock"
        case .touchID: return "Touch ID Lock"
        case .opticID: return "Optic ID Lock"
        case .none: return "Biometric Lock"
        @unknown default: return "Biometric Lock"
        }
    }

    private var authProviderLabel: String {
        switch authService.currentUser?.authProvider {
        case .apple: return "Apple ID"
        case .google: return "Google"
        case .email: return "Email & Password"
        case .guest: return "Guest (Unsecured)"
        case .none: return "Unknown"
        }
    }

    private var isDataWipeSubtitle: String {
        security.isDataWipeEnabled
            ? "Erases after \(security.maxWipeAttempts) failed attempts"
            : "Protect data from brute force attacks"
    }

    private var sessionExpiryLabel: String {
        SecurityService.SessionExpiryOption(rawValue: security.sessionExpiryDays)?.label ?? "\(security.sessionExpiryDays) days"
    }
}

private struct SecuritySectionHeader: View {
    let title: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 7) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
            Text(title)
                .font(.title3.bold())
        }
    }
}

private struct SecurityToggleRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    @Binding var isOn: Bool
    var isDisabled: Bool = false

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(.orange)
                .disabled(isDisabled)
        }
        .padding(14)
    }
}

private struct SecurityInfoRow: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 8))

            Text(title)
                .font(.subheadline)

            Spacer()

            Text(value)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(14)
    }
}

private struct SecurityTip: Identifiable {
    let title: String
    let subtitle: String
    let isComplete: Bool
    var id: String { title }
}
