import SwiftUI
import LocalAuthentication

struct AppLockView: View {
    let authService: AuthenticationService
    @State private var isAuthenticating: Bool = false
    @State private var appeared: Bool = false
    @State private var pulseRing: Bool = false

    var body: some View {
        ZStack {
            Color(.systemBackground)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()

                VStack(spacing: 28) {
                    ZStack {
                        Circle()
                            .stroke(Color.orange.opacity(0.15), lineWidth: 3)
                            .frame(width: 120, height: 120)
                            .scaleEffect(pulseRing ? 1.15 : 1.0)
                            .opacity(pulseRing ? 0 : 0.6)

                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [.orange.opacity(0.12), .clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 60
                                )
                            )
                            .frame(width: 110, height: 110)

                        Image(systemName: biometricIcon)
                            .font(.system(size: 52, weight: .light))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.orange, .red.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .symbolEffect(.pulse, isActive: isAuthenticating)
                    }
                    .opacity(appeared ? 1 : 0)
                    .scaleEffect(appeared ? 1 : 0.7)

                    VStack(spacing: 10) {
                        Text("StudyStreak")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundStyle(.primary)

                        Text("Locked")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)
                }

                Spacer()

                VStack(spacing: 16) {
                    Button {
                        authenticate()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: biometricButtonIcon)
                                .font(.system(size: 18, weight: .medium))
                            Text(biometricLabel)
                                .font(.system(size: 17, weight: .semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(
                            LinearGradient(
                                colors: [.orange, .red.opacity(0.85)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .foregroundStyle(.white)
                        .clipShape(.rect(cornerRadius: 14))
                        .shadow(color: .orange.opacity(0.2), radius: 10, y: 4)
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: isAuthenticating)

                    Text("Authenticate to access your study data")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 40)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 20)

                Spacer()
                    .frame(height: 60)
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.8, bounce: 0.3).delay(0.1)) {
                appeared = true
            }
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
                pulseRing = true
            }
            authenticate()
        }
    }

    private var biometricIcon: String {
        switch authService.biometricType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.shield.fill"
        @unknown default: return "lock.shield.fill"
        }
    }

    private var biometricButtonIcon: String {
        switch authService.biometricType {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.open.fill"
        @unknown default: return "lock.open.fill"
        }
    }

    private var biometricLabel: String {
        switch authService.biometricType {
        case .faceID: return "Unlock with Face ID"
        case .touchID: return "Unlock with Touch ID"
        case .opticID: return "Unlock with Optic ID"
        case .none: return "Unlock"
        @unknown default: return "Unlock"
        }
    }

    private func authenticate() {
        isAuthenticating = true
        Task {
            _ = await authService.authenticateWithBiometrics()
            isAuthenticating = false
        }
    }
}
