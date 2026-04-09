import SwiftUI
import UIKit
import AuthenticationServices
import GoogleSignIn

@Observable
class AuthenticationViewModel {
    var authService: AuthenticationService

    var email: String = ""
    var password: String = ""
    var confirmPassword: String = ""
    var displayName: String = ""

    var isSignUp: Bool = false
    var isLoading: Bool = false
    var isGoogleLoading: Bool = false
    var errorMessage: String?
    var showError: Bool = false
    var showInlineError: Bool = false
    var lockoutTimer: Timer?
    var lockoutSecondsRemaining: Int = 0

    var showVerification: Bool = false
    var verificationCode: [String] = Array(repeating: "", count: 6)
    var verificationError: String?
    var isVerifying: Bool = false
    var canResend: Bool = false
    var resendCountdown: Int = 0
    var isLoginVerification: Bool = false
    private var resendTimer: Timer?
    private var pendingVerificationCode: String?

    init(authService: AuthenticationService) {
        self.authService = authService
    }

    var isAuthenticated: Bool { authService.isAuthenticated }
    var isAppLocked: Bool { authService.isAppLocked }
    var currentUser: AppUser? { authService.currentUser }
    var isLockedOut: Bool { authService.isLockedOut }

    var passwordStrength: AuthenticationService.PasswordStrength {
        AuthenticationService.passwordStrength(password)
    }

    var passwordRequirements: [AuthenticationService.PasswordRequirement] {
        AuthenticationService.passwordRequirements(password)
    }

    var isEmailValid: Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.trimmingCharacters(in: .whitespacesAndNewlines)
            .range(of: pattern, options: .regularExpression) != nil
    }

    var showEmailWarning: Bool {
        !email.isEmpty && email.contains("@") && !isEmailValid
    }

    var isStudentEmail: Bool {
        AuthenticationService.isStudentEmail(email)
    }

    var showStudentEmailWarning: Bool {
        isEmailValid && !isStudentEmail
    }

    var passwordsMatch: Bool {
        !confirmPassword.isEmpty && password == confirmPassword
    }

    var canSubmit: Bool {
        guard !isAnyLoading, !isLockedOut else { return false }
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedEmail.isEmpty, !password.isEmpty else { return false }
        if isSignUp {
            return passwordStrength != .weak && passwordsMatch
        }
        return true
    }

    func startLockoutCountdown() {
        lockoutSecondsRemaining = authService.remainingLockoutSeconds
        lockoutTimer?.invalidate()
        guard lockoutSecondsRemaining > 0 else { return }
        lockoutTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.lockoutSecondsRemaining = self.authService.remainingLockoutSeconds
                if self.lockoutSecondsRemaining <= 0 {
                    self.lockoutTimer?.invalidate()
                    self.lockoutTimer = nil
                }
            }
        }
    }

    var lockoutTimeFormatted: String {
        let minutes = lockoutSecondsRemaining / 60
        let seconds = lockoutSecondsRemaining % 60
        return String(format: "%d:%02d", minutes, seconds)
    }

    func toggleMode() {
        isSignUp.toggle()
        dismissError()
    }

    func dismissError() {
        withAnimation(.snappy(duration: 0.25)) {
            showInlineError = false
            errorMessage = nil
        }
    }

    func signInWithEmail() {
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedEmail.isEmpty, !password.isEmpty else {
            showInlineErrorMessage("Please fill in all fields.")
            return
        }

        if isSignUp {
            guard password.count >= 8 else {
                showInlineErrorMessage("Password must be at least 8 characters.")
                return
            }
            guard passwordStrength != .weak else {
                showInlineErrorMessage("Password is too weak. Add uppercase, numbers, or symbols.")
                return
            }
            guard password == confirmPassword else {
                showInlineErrorMessage("Passwords don't match.")
                return
            }

            isLoading = true
            let code = authService.generateVerificationCode(for: trimmedEmail)
            pendingVerificationCode = code
            isLoading = false
            dismissError()
            withAnimation(.snappy(duration: 0.4)) {
                showVerification = true
            }
            startResendCountdown()
            return
        }

        isLoading = true
        let validateResult = authService.validateLoginCredentials(email: trimmedEmail, password: password)
        isLoading = false

        switch validateResult {
        case .success:
            let code = authService.generateVerificationCode(for: trimmedEmail)
            pendingVerificationCode = code
            isLoginVerification = true
            dismissError()
            withAnimation(.snappy(duration: 0.4)) {
                showVerification = true
            }
            startResendCountdown()
        case .failure(let error):
            showInlineErrorMessage(error.localizedDescription)
            if authService.isLockedOut {
                startLockoutCountdown()
            }
        }
    }

    func submitVerificationCode() {
        let enteredCode = verificationCode.joined()
        guard enteredCode.count == 6 else {
            verificationError = "Please enter all 6 digits."
            return
        }

        isVerifying = true
        let result = authService.verifyCode(enteredCode)
        isVerifying = false

        switch result {
        case .success:
            let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)

            if isLoginVerification {
                let loginResult = authService.completeLogin(email: trimmedEmail, password: password)
                switch loginResult {
                case .success:
                    dismissVerification()
                    dismissError()
                    clearFields()
                case .failure(let error):
                    verificationError = error.localizedDescription
                }
            } else {
                let trimmedName = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
                let signUpResult = authService.signInWithEmail(email: trimmedEmail, password: password, isNewAccount: true)
                switch signUpResult {
                case .success:
                    if !trimmedName.isEmpty {
                        authService.updateDisplayName(trimmedName)
                    }
                    dismissVerification()
                    dismissError()
                    clearFields()
                case .failure(let error):
                    verificationError = error.localizedDescription
                }
            }
        case .failure(let error):
            verificationError = error.localizedDescription
            verificationCode = Array(repeating: "", count: 6)
        }
    }

    func resendVerificationCode() {
        guard canResend else { return }
        if let code = authService.resendVerificationCode() {
            pendingVerificationCode = code
            verificationError = nil
            verificationCode = Array(repeating: "", count: 6)
            startResendCountdown()
        }
    }

    func dismissVerification() {
        withAnimation(.snappy(duration: 0.3)) {
            showVerification = false
        }
        verificationCode = Array(repeating: "", count: 6)
        verificationError = nil
        pendingVerificationCode = nil
        isLoginVerification = false
        resendTimer?.invalidate()
        resendTimer = nil
    }

    private func startResendCountdown() {
        canResend = false
        resendCountdown = 60
        resendTimer?.invalidate()
        resendTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.resendCountdown -= 1
                if self.resendCountdown <= 0 {
                    self.canResend = true
                    self.resendTimer?.invalidate()
                    self.resendTimer = nil
                }
            }
        }
    }

    func handleAppleSignIn(_ result: Result<ASAuthorization, Error>) {
        switch result {
        case .success(let authorization):
            let signInResult = authService.signInWithApple(authorization: authorization)
            switch signInResult {
            case .success:
                dismissError()
                clearFields()
            case .failure(let error):
                showInlineErrorMessage(error.localizedDescription)
            }
        case .failure(let error):
            let nsError = error as NSError
            if nsError.code == ASAuthorizationError.canceled.rawValue {
                return
            } else if nsError.code == ASAuthorizationError.notHandled.rawValue {
                showInlineErrorMessage("Sign in with Apple was not handled. Please try again.")
            } else if nsError.code == ASAuthorizationError.notInteractive.rawValue {
                showInlineErrorMessage("Sign in with Apple requires interaction. Please try again.")
            } else {
                showInlineErrorMessage("Sign in with Apple failed. Please try again.")
            }
        }
    }

    func signInWithGoogle() {
        let clientID = Config.EXPO_PUBLIC_GOOGLE_CLIENT_ID
        guard !clientID.isEmpty else {
            showErrorMessage("Google Sign-In is not configured. Please set up your Google Client ID.")
            return
        }

        guard let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene ?? UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first(where: { $0.isKeyWindow })?.rootViewController ?? windowScene.windows.first?.rootViewController else {
            showErrorMessage("Unable to present Google Sign-In.")
            return
        }

        var topController = rootViewController
        while let presented = topController.presentedViewController {
            topController = presented
        }

        isGoogleLoading = true
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config

        Task {
            do {
                let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: topController)
                let signInResult = authService.signInWithGoogle(user: result.user)
                switch signInResult {
                case .success:
                    dismissError()
                    clearFields()
                case .failure(let authError):
                    showInlineErrorMessage(authError.localizedDescription)
                }
            } catch let error as GIDSignInError {
                switch error.code {
                case .canceled:
                    break
                case .hasNoAuthInKeychain:
                    showInlineErrorMessage("No previous Google session found. Please sign in.")
                case .EMM:
                    showInlineErrorMessage("Enterprise mobility management error. Contact your admin.")
                default:
                    showInlineErrorMessage("Google Sign-In failed: \(error.localizedDescription)")
                }
            } catch {
                showInlineErrorMessage("Google Sign-In failed. Please check your internet connection and try again.")
            }
            isGoogleLoading = false
        }
    }

    func restoreGoogleSignIn() {
        let clientID = Config.EXPO_PUBLIC_GOOGLE_CLIENT_ID
        guard !clientID.isEmpty else { return }
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: clientID)
        Task {
            do {
                let user = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
                _ = authService.signInWithGoogle(user: user)
            } catch {
            }
        }
    }

    func disconnectGoogle() {
        GIDSignIn.sharedInstance.disconnect(completion: nil)
    }



    func signInAsGuest() {
        authService.signInAsGuest()
        clearFields()
    }

    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        authService.signOut()
        clearFields()
    }

    var isAnyLoading: Bool {
        isLoading || isGoogleLoading
    }

    func unlockWithBiometrics() async {
        _ = await authService.authenticateWithBiometrics()
    }

    private func showErrorMessage(_ message: String) {
        errorMessage = message
        showError = true
    }

    private func showInlineErrorMessage(_ message: String) {
        withAnimation(.snappy(duration: 0.3)) {
            errorMessage = message
            showInlineError = true
        }
    }

    private func clearFields() {
        email = ""
        password = ""
        confirmPassword = ""
        displayName = ""
        isSignUp = false
    }
}
