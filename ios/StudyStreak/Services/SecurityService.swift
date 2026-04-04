import Foundation
import Security
import LocalAuthentication
import UIKit

@Observable
class SecurityService {
    static let shared = SecurityService()

    var isJailbroken: Bool = false
    var securityScore: Int = 0
    var lastActiveDate: Date = Date()
    var sessionExpiryDays: Int = 30
    var isDataWipeEnabled: Bool = false
    var maxWipeAttempts: Int = 15
    var screenshotProtectionEnabled: Bool = false

    private let database = DatabaseService.shared
    private let keychain = KeychainService.shared

    private let sessionExpiryKey = "security_session_expiry_days"
    private let dataWipeEnabledKey = "security_data_wipe_enabled"
    private let maxWipeAttemptsKey = "security_max_wipe_attempts"
    private let lastActiveKey = "security_last_active"
    private let screenshotProtectionKey = "security_screenshot_protection"

    init() {
        isJailbroken = performJailbreakCheck()
        loadSettings()
        recordActivity()
    }

    func recordActivity() {
        lastActiveDate = Date()
        database.setDouble(lastActiveDate.timeIntervalSince1970, forKey: lastActiveKey)
    }

    var isSessionExpired: Bool {
        let lastActive = database.getDouble(forKey: lastActiveKey)
        guard lastActive > 0 else { return false }
        let lastDate = Date(timeIntervalSince1970: lastActive)
        let daysSince = Calendar.current.dateComponents([.day], from: lastDate, to: Date()).day ?? 0
        return daysSince >= sessionExpiryDays
    }

    func setSessionExpiry(_ days: Int) {
        sessionExpiryDays = days
        database.setInt(days, forKey: sessionExpiryKey)
    }

    func setDataWipeEnabled(_ enabled: Bool) {
        isDataWipeEnabled = enabled
        database.setBool(enabled, forKey: dataWipeEnabledKey)
    }

    func setMaxWipeAttempts(_ attempts: Int) {
        maxWipeAttempts = attempts
        database.setInt(attempts, forKey: maxWipeAttemptsKey)
    }

    func setScreenshotProtection(_ enabled: Bool) {
        screenshotProtectionEnabled = enabled
        database.setBool(enabled, forKey: screenshotProtectionKey)
    }

    func shouldWipeData(failedAttempts: Int) -> Bool {
        guard isDataWipeEnabled else { return false }
        return failedAttempts >= maxWipeAttempts
    }

    func authenticateForSensitiveAction(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Cancel"

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }

        do {
            return try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: reason
            )
        } catch {
            return false
        }
    }

    func calculateSecurityScore(
        isAppLockEnabled: Bool,
        authProvider: AppUser.AuthProvider?,
        hasBiometrics: Bool
    ) -> Int {
        var score = 0

        if isAppLockEnabled { score += 25 }
        if hasBiometrics { score += 10 }
        if !isJailbroken { score += 20 }

        switch authProvider {
        case .apple: score += 25
        case .google: score += 20
        case .email: score += 15
        case .guest: score += 0
        case .none: break
        }

        if isDataWipeEnabled { score += 10 }
        if screenshotProtectionEnabled { score += 5 }
        if sessionExpiryDays <= 30 { score += 5 }

        securityScore = min(score, 100)
        return securityScore
    }

    var securityLevel: SecurityLevel {
        switch securityScore {
        case 80...100: return .excellent
        case 60..<80: return .good
        case 40..<60: return .fair
        default: return .needsAttention
        }
    }

    private func loadSettings() {
        let storedExpiry = database.getInt(forKey: sessionExpiryKey)
        sessionExpiryDays = storedExpiry > 0 ? storedExpiry : 30
        isDataWipeEnabled = database.getBool(forKey: dataWipeEnabledKey)
        let storedWipe = database.getInt(forKey: maxWipeAttemptsKey)
        maxWipeAttempts = storedWipe > 0 ? storedWipe : 15
        screenshotProtectionEnabled = database.getBool(forKey: screenshotProtectionKey)

        let lastActive = database.getDouble(forKey: lastActiveKey)
        if lastActive > 0 {
            lastActiveDate = Date(timeIntervalSince1970: lastActive)
        }
    }

    private func performJailbreakCheck() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let suspiciousPaths = [
            "/Applications/Cydia.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt/",
            "/usr/bin/ssh",
            "/private/var/lib/cydia",
            "/private/var/stash",
            "/usr/libexec/sftp-server",
            "/Applications/Sileo.app",
            "/var/jb"
        ]

        for path in suspiciousPaths {
            if FileManager.default.fileExists(atPath: path) {
                return true
            }
        }

        if let file = fopen("/bin/bash", "r") {
            fclose(file)
            return true
        }

        let testPath = "/private/jailbreak_test_\(UUID().uuidString)"
        do {
            try "test".write(toFile: testPath, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: testPath)
            return true
        } catch {
            return false
        }
        #endif
    }

    nonisolated enum SecurityLevel: Sendable {
        case excellent
        case good
        case fair
        case needsAttention

        var label: String {
            switch self {
            case .excellent: return "Excellent"
            case .good: return "Good"
            case .fair: return "Fair"
            case .needsAttention: return "Needs Attention"
            }
        }

        var icon: String {
            switch self {
            case .excellent: return "checkmark.shield.fill"
            case .good: return "shield.lefthalf.filled"
            case .fair: return "shield.fill"
            case .needsAttention: return "exclamationmark.shield.fill"
            }
        }

        var color: (primary: String, secondary: String) {
            switch self {
            case .excellent: return ("green", "green")
            case .good: return ("blue", "blue")
            case .fair: return ("orange", "orange")
            case .needsAttention: return ("red", "red")
            }
        }
    }

    nonisolated enum SessionExpiryOption: Int, CaseIterable, Sendable {
        case sevenDays = 7
        case fourteenDays = 14
        case thirtyDays = 30
        case sixtyDays = 60
        case ninetyDays = 90

        var label: String {
            switch self {
            case .sevenDays: return "7 days"
            case .fourteenDays: return "14 days"
            case .thirtyDays: return "30 days"
            case .sixtyDays: return "60 days"
            case .ninetyDays: return "90 days"
            }
        }
    }
}
