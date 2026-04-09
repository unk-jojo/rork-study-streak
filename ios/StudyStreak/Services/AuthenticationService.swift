import SwiftUI
import LocalAuthentication
import AuthenticationServices
import CryptoKit
import Security
import GoogleSignIn

@Observable
class AuthenticationService {
    var currentUser: AppUser?
    var isAuthenticated: Bool = false
    var isAppLockEnabled: Bool = false
    var isAppLocked: Bool = false
    var autoLockTimeout: AutoLockTimeout = .immediately

    private var pendingVerificationCode: String?
    private var pendingVerificationEmail: String?
    private var verificationCodeExpiry: Date?
    private var verificationAttempts: Int = 0
    private let maxVerificationAttempts = 5

    private let userKey = "current_user"
    private let appLockKey = "app_lock_enabled"
    private let autoLockKey = "auto_lock_timeout"
    private let loginAttemptsKey = "login_attempts"
    private let lockoutUntilKey = "lockout_until"
    private let keychain = KeychainService.shared
    private let database = DatabaseService.shared
    private let security = SecurityService.shared
    private let maxLoginAttempts = 5
    private let baseLockoutDuration: TimeInterval = 60
    private let maxPasswordLength = 128
    private let maxEmailLength = 254
    private var lastInteractionDate: Date = Date()
    private let lastInteractionKey = "last_interaction_date"

    init() {
        loadUser()
        isAppLockEnabled = database.getBool(forKey: appLockKey)
        let timeoutRaw = database.getString(forKey: autoLockKey) ?? AutoLockTimeout.immediately.rawValue
        autoLockTimeout = AutoLockTimeout(rawValue: timeoutRaw) ?? .immediately
        let storedInteraction = database.getDouble(forKey: lastInteractionKey)
        if storedInteraction > 0 {
            lastInteractionDate = Date(timeIntervalSince1970: storedInteraction)
        }
        if isAuthenticated && isAppLockEnabled {
            isAppLocked = true
        }
        if isAuthenticated && security.isSessionExpired {
            signOut()
        }
    }

    var biometricType: LABiometryType {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return context.biometryType
    }

    var canUseBiometrics: Bool {
        let context = LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    var isLockedOut: Bool {
        let lockoutTimestamp = database.getDouble(forKey: lockoutUntilKey)
        guard lockoutTimestamp > 0 else { return false }
        let lockoutUntil = Date(timeIntervalSince1970: lockoutTimestamp)
        if Date() < lockoutUntil {
            return true
        }
        database.removeValue(forKey: lockoutUntilKey)
        database.setInt(0, forKey: loginAttemptsKey)
        return false
    }

    var remainingLockoutSeconds: Int {
        let lockoutTimestamp = database.getDouble(forKey: lockoutUntilKey)
        guard lockoutTimestamp > 0 else { return 0 }
        let lockoutUntil = Date(timeIntervalSince1970: lockoutTimestamp)
        return max(0, Int(lockoutUntil.timeIntervalSinceNow))
    }

    var remainingLoginAttempts: Int {
        let attempts = database.getInt(forKey: loginAttemptsKey)
        return max(0, maxLoginAttempts - attempts)
    }

    var failedAttemptCount: Int {
        database.getInt(forKey: loginAttemptsKey)
    }

    func authenticateWithBiometrics() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Use Passcode"

        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }

        do {
            let success = try await context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Unlock StudyStreak to access your data"
            )
            if success {
                isAppLocked = false
            }
            return success
        } catch {
            return false
        }
    }

    func signInWithApple(authorization: ASAuthorization) -> Result<Void, AuthError> {
        guard let credential = authorization.credential as? ASAuthorizationAppleIDCredential else { return .failure(.unknown) }

        let userId = credential.user
        let fullName = [credential.fullName?.givenName, credential.fullName?.familyName]
            .compactMap { $0 }
            .joined(separator: " ")
        let email = credential.email

        let existingUser = keychain.loadCodable(for: userKey, as: AppUser.self)
        let resolvedEmail = email ?? existingUser?.email

        let user = AppUser(
            id: userId,
            displayName: fullName.isEmpty ? (existingUser?.displayName ?? "Student") : fullName,
            email: resolvedEmail,
            photoURL: nil,
            authProvider: .apple,
            createdAt: existingUser?.createdAt ?? Date(),
            lastLoginAt: Date()
        )

        resetLoginAttempts()
        saveUser(user)
        return .success(())
    }

    func validateLoginCredentials(email: String, password: String) -> Result<Void, AuthError> {
        guard !isLockedOut else { return .failure(.accountLocked) }

        let sanitizedEmail = sanitizeEmail(email)
        guard sanitizedEmail.count <= maxEmailLength else { return .failure(.invalidEmail) }
        guard isValidEmail(sanitizedEmail) else { return .failure(.invalidEmail) }
        guard password.count >= 8 else { return .failure(.invalidCredentials) }
        guard password.count <= maxPasswordLength else { return .failure(.invalidCredentials) }

        if let storedSalt = keychain.loadString(for: "salt_\(sanitizedEmail)"),
           let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let passwordHash = hashPassword(password, salt: storedSalt)
            guard timingSafeCompare(storedHash, passwordHash) else {
                recordFailedAttempt()
                return .failure(.invalidCredentials)
            }
            return .success(())
        } else if let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let legacyComputed = legacyHashPassword(password)
            if timingSafeCompare(legacyComputed, storedHash) {
                return .success(())
            }
        }

        recordFailedAttempt()
        return .failure(.invalidCredentials)
    }

    func completeLogin(email: String, password: String) -> Result<Void, AuthError> {
        let sanitizedEmail = sanitizeEmail(email)

        if let storedSalt = keychain.loadString(for: "salt_\(sanitizedEmail)"),
           let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let passwordHash = hashPassword(password, salt: storedSalt)
            guard timingSafeCompare(storedHash, passwordHash) else {
                return .failure(.invalidCredentials)
            }
            if let existingUser = keychain.loadCodable(for: "user_\(sanitizedEmail)", as: AppUser.self) {
                var user = existingUser
                user.lastLoginAt = Date()
                resetLoginAttempts()
                saveUser(user)
                return .success(())
            }
            return .failure(.userNotFound)
        } else if let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let legacyComputed = legacyHashPassword(password)
            if timingSafeCompare(legacyComputed, storedHash) {
                migrateLegacyPassword(email: sanitizedEmail, password: password)
                if let existingUser = keychain.loadCodable(for: "user_\(sanitizedEmail)", as: AppUser.self) {
                    var user = existingUser
                    user.lastLoginAt = Date()
                    resetLoginAttempts()
                    saveUser(user)
                    return .success(())
                }
            }
        }

        return .failure(.invalidCredentials)
    }

    func signInWithEmail(email: String, password: String, isNewAccount: Bool) -> Result<Void, AuthError> {
        guard !isLockedOut else { return .failure(.accountLocked) }

        let sanitizedEmail = sanitizeEmail(email)
        guard sanitizedEmail.count <= maxEmailLength else { return .failure(.invalidEmail) }
        guard isValidEmail(sanitizedEmail) else { return .failure(.invalidEmail) }
        guard password.count >= 8 else { return .failure(.weakPassword) }
        guard password.count <= maxPasswordLength else { return .failure(.weakPassword) }

        if isNewAccount {
            guard Self.passwordStrength(password) != .weak else {
                return .failure(.weakPassword)
            }

            if keychain.loadString(for: "salt_\(sanitizedEmail)") != nil {
                return .failure(.emailAlreadyInUse)
            }

            let salt = generateSalt()
            let passwordHash = hashPassword(password, salt: salt)

            try? keychain.saveString(salt, for: "salt_\(sanitizedEmail)")
            try? keychain.saveString(passwordHash, for: "pwd_\(sanitizedEmail)")

            let user = AppUser(
                id: UUID().uuidString,
                displayName: sanitizedEmail.components(separatedBy: "@").first ?? "Student",
                email: sanitizedEmail,
                photoURL: nil,
                authProvider: .email,
                createdAt: Date(),
                lastLoginAt: Date()
            )

            try? keychain.saveCodable(user, for: "user_\(sanitizedEmail)")
            resetLoginAttempts()
            saveUser(user)
            return .success(())
        } else {
            guard let storedSalt = keychain.loadString(for: "salt_\(sanitizedEmail)"),
                  let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") else {
                if let legacyHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
                    let legacyComputed = legacyHashPassword(password)
                    if legacyComputed == legacyHash {
                        migrateLegacyPassword(email: sanitizedEmail, password: password)
                        if let existingUser = keychain.loadCodable(for: "user_\(sanitizedEmail)", as: AppUser.self) {
                            var user = existingUser
                            user.lastLoginAt = Date()
                            resetLoginAttempts()
                            saveUser(user)
                            return .success(())
                        }
                    }
                }
                recordFailedAttempt()
                return .failure(.invalidCredentials)
            }

            let passwordHash = hashPassword(password, salt: storedSalt)
            guard timingSafeCompare(storedHash, passwordHash) else {
                recordFailedAttempt()
                return .failure(.invalidCredentials)
            }

            if let existingUser = keychain.loadCodable(for: "user_\(sanitizedEmail)", as: AppUser.self) {
                var user = existingUser
                user.lastLoginAt = Date()
                resetLoginAttempts()
                saveUser(user)
                return .success(())
            }

            return .failure(.userNotFound)
        }
    }

    func signInAsGuest() {
        let user = AppUser(
            id: "guest_\(UUID().uuidString)",
            displayName: "Guest",
            email: nil,
            photoURL: nil,
            authProvider: .guest,
            createdAt: Date(),
            lastLoginAt: Date()
        )
        resetLoginAttempts()
        saveUser(user)
    }

    func signInWithGoogle(user gidUser: GIDGoogleUser) -> Result<Void, AuthError> {
        let userId = gidUser.userID ?? UUID().uuidString
        let fullName = gidUser.profile?.name ?? "Student"
        let email = gidUser.profile?.email
        let photoURL = gidUser.profile?.imageURL(withDimension: 200)?.absoluteString

        let resolvedEmail = email ?? keychain.loadCodable(for: userKey, as: AppUser.self)?.email

        let existingUser = keychain.loadCodable(for: userKey, as: AppUser.self)

        let user = AppUser(
            id: userId,
            displayName: fullName.isEmpty ? (existingUser?.displayName ?? "Student") : fullName,
            email: resolvedEmail,
            photoURL: photoURL,
            authProvider: .google,
            createdAt: existingUser?.createdAt ?? Date(),
            lastLoginAt: Date()
        )

        resetLoginAttempts()
        saveUser(user)
        return .success(())
    }



    func signOut() {
        currentUser = nil
        isAuthenticated = false
        isAppLocked = false
        keychain.delete(userKey)
        database.removeValue(forKey: appLockKey)
        isAppLockEnabled = false
    }

    func toggleAppLock(_ enabled: Bool) {
        isAppLockEnabled = enabled
        database.setBool(enabled, forKey: appLockKey)
        if !enabled {
            isAppLocked = false
        }
    }

    func setAutoLockTimeout(_ timeout: AutoLockTimeout) {
        autoLockTimeout = timeout
        database.setString(timeout.rawValue, forKey: autoLockKey)
    }

    func lockApp() {
        guard isAppLockEnabled else { return }
        isAppLocked = true
    }

    func lockAppIfNeeded() {
        guard isAppLockEnabled, isAuthenticated else { return }
        let elapsed = Date().timeIntervalSince(lastInteractionDate)
        let threshold = autoLockTimeout.seconds
        if threshold == 0 || elapsed >= threshold {
            isAppLocked = true
        }
    }

    func recordInteraction() {
        lastInteractionDate = Date()
        database.setDouble(lastInteractionDate.timeIntervalSince1970, forKey: lastInteractionKey)
        security.recordActivity()
    }

    func updateDisplayName(_ name: String) {
        guard var user = currentUser, !name.isEmpty else { return }
        user.displayName = name
        saveUser(user)
    }

    func updateEmail(_ email: String) {
        guard var user = currentUser, isValidEmail(email) else { return }
        user.email = email
        saveUser(user)
    }

    func changePassword(currentPassword: String, newPassword: String) -> Result<Void, AuthError> {
        guard let email = currentUser?.email else { return .failure(.unknown) }
        guard newPassword.count >= 8 else { return .failure(.weakPassword) }
        guard newPassword.count <= maxPasswordLength else { return .failure(.weakPassword) }
        guard Self.passwordStrength(newPassword) != .weak else { return .failure(.weakPassword) }
        guard currentPassword != newPassword else { return .failure(.samePassword) }

        let sanitizedEmail = sanitizeEmail(email)

        if let storedSalt = keychain.loadString(for: "salt_\(sanitizedEmail)"),
           let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let currentHash = hashPassword(currentPassword, salt: storedSalt)
            guard timingSafeCompare(storedHash, currentHash) else { return .failure(.invalidCredentials) }
        } else if let storedHash = keychain.loadString(for: "pwd_\(sanitizedEmail)") {
            let legacyHash = legacyHashPassword(currentPassword)
            guard timingSafeCompare(storedHash, legacyHash) else { return .failure(.invalidCredentials) }
        } else {
            return .failure(.invalidCredentials)
        }

        let newSalt = generateSalt()
        let newHash = hashPassword(newPassword, salt: newSalt)
        try? keychain.saveString(newSalt, for: "salt_\(sanitizedEmail)")
        try? keychain.saveString(newHash, for: "pwd_\(sanitizedEmail)")
        return .success(())
    }

    func generateVerificationCode(for email: String) -> String {
        let code = String(format: "%06d", Int.random(in: 0...999999))
        pendingVerificationCode = code
        pendingVerificationEmail = sanitizeEmail(email)
        verificationCodeExpiry = Date().addingTimeInterval(600)
        verificationAttempts = 0
        return code
    }

    func verifyCode(_ code: String) -> Result<Void, AuthError> {
        guard let expectedCode = pendingVerificationCode,
              let expiry = verificationCodeExpiry else {
            return .failure(.verificationExpired)
        }

        guard Date() < expiry else {
            clearVerification()
            return .failure(.verificationExpired)
        }

        verificationAttempts += 1
        guard verificationAttempts <= maxVerificationAttempts else {
            clearVerification()
            return .failure(.tooManyVerificationAttempts)
        }

        guard code == expectedCode else {
            return .failure(.invalidVerificationCode)
        }

        clearVerification()
        return .success(())
    }

    func resendVerificationCode() -> String? {
        guard let email = pendingVerificationEmail else { return nil }
        return generateVerificationCode(for: email)
    }

    private func clearVerification() {
        pendingVerificationCode = nil
        pendingVerificationEmail = nil
        verificationCodeExpiry = nil
        verificationAttempts = 0
    }

    func deleteAccount() {
        if let email = currentUser?.email {
            let sanitizedEmail = email.lowercased()
            keychain.delete("pwd_\(sanitizedEmail)")
            keychain.delete("salt_\(sanitizedEmail)")
            keychain.delete("user_\(sanitizedEmail)")
        }
        signOut()
    }

    func wipeAllData() {
        if let email = currentUser?.email {
            let sanitizedEmail = email.lowercased()
            keychain.delete("pwd_\(sanitizedEmail)")
            keychain.delete("salt_\(sanitizedEmail)")
            keychain.delete("user_\(sanitizedEmail)")
        }
        keychain.deleteAll()
        Task { await AsyncStorageService.shared.clear() }
        signOut()
    }

    static func passwordStrength(_ password: String) -> PasswordStrength {
        guard !password.isEmpty else { return .empty }
        var score = 0
        if password.count >= 8 { score += 1 }
        if password.count >= 12 { score += 1 }
        if password.range(of: "[A-Z]", options: .regularExpression) != nil { score += 1 }
        if password.range(of: "[a-z]", options: .regularExpression) != nil { score += 1 }
        if password.range(of: "[0-9]", options: .regularExpression) != nil { score += 1 }
        if password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil { score += 1 }

        switch score {
        case 0...2: return .weak
        case 3...4: return .medium
        default: return .strong
        }
    }

    static func passwordRequirements(_ password: String) -> [PasswordRequirement] {
        [
            PasswordRequirement(label: "8+ characters", isMet: password.count >= 8),
            PasswordRequirement(label: "Uppercase letter", isMet: password.range(of: "[A-Z]", options: .regularExpression) != nil),
            PasswordRequirement(label: "Lowercase letter", isMet: password.range(of: "[a-z]", options: .regularExpression) != nil),
            PasswordRequirement(label: "Number", isMet: password.range(of: "[0-9]", options: .regularExpression) != nil),
            PasswordRequirement(label: "Special character", isMet: password.range(of: "[^A-Za-z0-9]", options: .regularExpression) != nil),
        ]
    }

    private func saveUser(_ user: AppUser) {
        currentUser = user
        isAuthenticated = true
        try? keychain.saveCodable(user, for: userKey)
    }

    private func loadUser() {
        if let user = keychain.loadCodable(for: userKey, as: AppUser.self) {
            currentUser = user
            isAuthenticated = true
        }
    }

    private func sanitizeEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .filter { !$0.isNewline }
    }

    private func isValidEmail(_ email: String) -> Bool {
        let pattern = #"^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$"#
        return email.range(of: pattern, options: .regularExpression) != nil
    }

    static func isStudentEmail(_ email: String) -> Bool {
        let lowered = email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        let studentDomains = [
            ".edu",
            ".edu.au",
            ".edu.br",
            ".edu.cn",
            ".edu.co",
            ".edu.eg",
            ".edu.hk",
            ".edu.in",
            ".edu.mx",
            ".edu.my",
            ".edu.ng",
            ".edu.ph",
            ".edu.pk",
            ".edu.sg",
            ".edu.tr",
            ".edu.tw",
            ".edu.za",
            ".edu.ar",
            ".edu.bd",
            ".edu.bo",
            ".edu.cl",
            ".edu.do",
            ".edu.ec",
            ".edu.gh",
            ".edu.gt",
            ".edu.hn",
            ".edu.jm",
            ".edu.jo",
            ".edu.kh",
            ".edu.kw",
            ".edu.lb",
            ".edu.lk",
            ".edu.mm",
            ".edu.mo",
            ".edu.mt",
            ".edu.np",
            ".edu.om",
            ".edu.pa",
            ".edu.pe",
            ".edu.pl",
            ".edu.pr",
            ".edu.py",
            ".edu.qa",
            ".edu.ru",
            ".edu.sa",
            ".edu.sv",
            ".edu.tt",
            ".edu.uy",
            ".edu.ve",
            ".edu.vn",
            ".edu.za",
            ".ac.uk",
            ".ac.jp",
            ".ac.kr",
            ".ac.nz",
            ".ac.za",
            ".ac.in",
            ".ac.id",
            ".ac.th",
            ".ac.il",
            ".ac.ir",
            ".ac.at",
            ".ac.be",
            ".ac.ke",
            ".ac.tz",
            ".ac.ug",
            ".ac.rw",
            ".ac.cy",
            ".ac.lk",
            ".ac.bd",
            ".ac.pg",
            ".ac.fj",
            ".ac.mu",
            ".ac.mw",
            ".ac.zw",
            ".uni-",
            ".college",
            ".school",
            ".student.",
            ".stu.",
            ".ca",
            ".gc.ca",
            ".on.ca",
            ".ab.ca",
            ".bc.ca",
            ".qc.ca",
            ".nl",
            ".dk",
            ".se",
            ".fi",
            ".no",
            ".ie",
            ".ch",
            ".de",
            ".fr",
            ".it",
            ".es",
            ".pt",
            ".be",
            ".at",
            ".cz",
            ".hu",
            ".pl",
            ".ro",
            ".bg",
            ".hr",
            ".sk",
            ".si",
            ".lt",
            ".lv",
            ".ee",
        ]

        let knownCollegeDomains = [
            "brightspace.com",
            "d2l.com",
            "desire2learn.com",
            "instructure.com",
            "blackboard.com",
            "canvas.com",
            "moodle.org",
            "uwaterloo.ca",
            "utoronto.ca",
            "mcmaster.ca",
            "uoguelph.ca",
            "yorku.ca",
            "uwo.ca",
            "wlu.ca",
            "brocku.ca",
            "torontomu.ca",
            "carleton.ca",
            "uottawa.ca",
            "ontariotechu.ca",
            "queensu.ca",
            "laurentian.ca",
            "ualberta.ca",
            "ucalgary.ca",
            "usask.ca",
            "umanitoba.ca",
            "ubc.ca",
            "sfu.ca",
            "uvic.ca",
            "unb.ca",
            "mcgill.ca",
            "concordia.ca",
            "dal.ca",
            "mun.ca",
            "uregina.ca",
            "tru.ca",
            "conestogac.on.ca",
            "algonquincollege.com",
            "humber.ca",
            "senecacollege.ca",
            "georgebrown.ca",
            "sheridancollege.ca",
            "mohawkcollege.ca",
            "fanshawec.ca",
            "durhamcollege.ca",
            "centennialcollege.ca",
            "niagaracollege.ca",
            "bcit.ca",
            "sait.ca",
            "nait.ca",
            "stonybrook.edu",
            "asu.edu",
            "purdue.edu",
            "umn.edu",
            "byu.edu",
            "usf.edu",
            "ucf.edu",
            "buffalo.edu",
            "gre.ac.uk",
            "leeds.ac.uk",
            "strath.ac.uk",
            "dcu.ie",
            "ul.ie",
            "griffith.edu.au",
            "deakin.edu.au",
            "tudelft.nl",
            "smu.edu.sg",
            "ku.dk",
        ]

        guard let atIndex = lowered.lastIndex(of: "@") else { return false }
        let domain = String(lowered[lowered.index(after: atIndex)...])
        let domainWithAt = String(lowered[atIndex...])

        if knownCollegeDomains.contains(where: { domain.hasSuffix($0) || domain == $0 }) {
            return true
        }

        return studentDomains.contains { domainWithAt.contains($0) }
    }

    private func timingSafeCompare(_ a: String, _ b: String) -> Bool {
        guard a.count == b.count else { return false }
        let aBytes = Array(a.utf8)
        let bBytes = Array(b.utf8)
        var result: UInt8 = 0
        for i in 0..<aBytes.count {
            result |= aBytes[i] ^ bBytes[i]
        }
        return result == 0
    }

    private func generateSalt() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return Data(bytes).base64EncodedString()
    }

    private func hashPassword(_ password: String, salt: String) -> String {
        let combined = salt + password
        let data = Data(combined.utf8)
        var hash = SHA256.hash(data: data)
        for _ in 0..<10000 {
            var nextData = Data(hash)
            nextData.append(data)
            hash = SHA256.hash(data: nextData)
        }
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    private func legacyHashPassword(_ password: String) -> String {
        let data = Data(password.utf8)
        let hash = SHA256.hash(data: data)
        return hash.compactMap { String(format: "%02x", $0) }.joined()
    }

    private func migrateLegacyPassword(email: String, password: String) {
        let salt = generateSalt()
        let newHash = hashPassword(password, salt: salt)
        try? keychain.saveString(salt, for: "salt_\(email)")
        try? keychain.saveString(newHash, for: "pwd_\(email)")
    }

    private func recordFailedAttempt() {
        var attempts = database.getInt(forKey: loginAttemptsKey)
        attempts += 1
        database.setInt(attempts, forKey: loginAttemptsKey)

        if security.shouldWipeData(failedAttempts: attempts) {
            wipeAllData()
            return
        }

        if attempts >= maxLoginAttempts {
            let multiplier = Double(attempts / maxLoginAttempts)
            let duration = baseLockoutDuration * min(multiplier, 5)
            let lockoutUntil = Date().addingTimeInterval(duration)
            database.setDouble(lockoutUntil.timeIntervalSince1970, forKey: lockoutUntilKey)
        }
    }

    private func resetLoginAttempts() {
        database.setInt(0, forKey: loginAttemptsKey)
        database.removeValue(forKey: lockoutUntilKey)
    }

    nonisolated struct PasswordRequirement: Sendable, Identifiable {
        let id = UUID()
        let label: String
        let isMet: Bool
    }

    nonisolated enum PasswordStrength: Sendable {
        case empty, weak, medium, strong

        var label: String {
            switch self {
            case .empty: return ""
            case .weak: return "Weak"
            case .medium: return "Fair"
            case .strong: return "Strong"
            }
        }

        var color: Color {
            switch self {
            case .empty: return .clear
            case .weak: return .red
            case .medium: return .orange
            case .strong: return .green
            }
        }

        var progress: Double {
            switch self {
            case .empty: return 0
            case .weak: return 0.33
            case .medium: return 0.66
            case .strong: return 1.0
            }
        }
    }

    nonisolated enum AutoLockTimeout: String, CaseIterable, Sendable {
        case immediately = "Immediately"
        case thirtySeconds = "30 seconds"
        case oneMinute = "1 minute"
        case fiveMinutes = "5 minutes"
        case fifteenMinutes = "15 minutes"

        var seconds: TimeInterval {
            switch self {
            case .immediately: return 0
            case .thirtySeconds: return 30
            case .oneMinute: return 60
            case .fiveMinutes: return 300
            case .fifteenMinutes: return 900
            }
        }
    }

    nonisolated enum AuthError: Error, LocalizedError, Sendable {
        case invalidEmail
        case weakPassword
        case invalidCredentials
        case userNotFound
        case accountLocked
        case emailAlreadyInUse
        case notStudentEmail
        case samePassword
        case invalidVerificationCode
        case verificationExpired
        case tooManyVerificationAttempts
        case unknown

        nonisolated var errorDescription: String? {
            switch self {
            case .invalidEmail: return "Please enter a valid email address."
            case .notStudentEmail: return "Only student or college emails (.edu, .ac.uk, etc.) are allowed. Please use your school email."
            case .weakPassword: return "Password needs at least 8 characters with uppercase, lowercase, and a number."
            case .invalidCredentials: return "Incorrect email or password."
            case .userNotFound: return "No account found with that email."
            case .accountLocked: return "Too many failed attempts. Please wait before trying again."
            case .emailAlreadyInUse: return "An account with this email already exists. Try signing in instead."
            case .samePassword: return "New password must be different from your current password."
            case .invalidVerificationCode: return "Incorrect verification code. Please try again."
            case .verificationExpired: return "Verification code has expired. Please request a new one."
            case .tooManyVerificationAttempts: return "Too many incorrect attempts. Please request a new code."
            case .unknown: return "Something went wrong. Please try again."
            }
        }
    }
}
