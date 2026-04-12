import SwiftUI
import UIKit
import AuthenticationServices

@Observable
class BrightspaceViewModel {
    var enrollments: [BSMyEnrollment] = []
    var gradeValues: [Int: [BSGradeValue]] = [:]
    var dropboxFolders: [Int: [BSDropboxFolder]] = [:]
    var newsItems: [Int: [BSNewsItem]] = [:]
    var contentModules: [Int: [BSContentModule]] = [:]
    var discussionForums: [Int: [BSDiscussionForum]] = [:]
    var calendarEvents: [Int: [BSCalendarEvent]] = [:]
    var quizzes: [Int: [BSQuiz]] = [:]

    var isSignedIn: Bool = false
    var isLoading: Bool = false
    var isSigningIn: Bool = false
    var isSyncing: Bool = false
    var errorMessage: String?
    var signInError: String?
    var userProfile: BSWhoAmIResponse?
    var lastSyncedAt: Date?
    var sessionExpired: Bool = false
    var syncProgress: Double = 0
    var failedCourseLoads: Int = 0

    var institutionURL: String = ""
    var clientId: String = ""
    var showSetupSheet: Bool = false
    var showWebLogin: Bool = false
    var showAdvancedSetup: Bool = false
    var recentSchools: [(name: String, url: String)] = []
    var isValidatingSession: Bool = false
    var selectedTab: BrightspaceTab = .dashboard
    var courseSearchText: String = ""
    var selectedCourseDetail: BSMyEnrollment?
    var whatIfGrades: [Int: [BSWhatIfGrade]] = [:]
    var showGPACalculator: Bool = false
    var selectedGPACourse: Int?
    var courseNotificationPrefs: [Int: Bool] = [:]
    var upcomingFilter: UpcomingFilter = .all
    var showWhatIfCalculator: [Int: Bool] = [:]
    var isSubmitting: Bool = false
    var submissionError: String?
    var submissionSuccess: Bool = false
    var dropboxSubmissions: [String: [BSDropboxSubmission]] = [:]
    var previousGradeValues: [Int: [BSGradeValue]] = [:]
    var newGradeCount: Int = 0
    var gradeChanges: [(courseName: String, itemName: String, oldPct: Double?, newPct: Double)] = []
    var pinnedCourseIds: Set<Int> = []
    var gradeGoals: [Int: Double] = [:]
    var assignmentReminders: [Int: Date] = [:]
    var studyStreak: Int = 0
    var lastStudyDate: Date?
    var courseNotes: [Int: String] = [:]
    var completedAssignmentIds: Set<Int> = []

    enum UpcomingFilter: String, CaseIterable {
        case all = "All"
        case dueToday = "Today"
        case dueSoon = "Next 48h"
        case thisWeek = "This Week"
        case overdue = "Overdue"
    }

    enum BrightspaceTab: String, CaseIterable {
        case dashboard = "Dashboard"
        case courses = "Courses"
        case upcoming = "Upcoming"
        case grades = "Grades"
        case calendar = "Calendar"
        case news = "News"
    }

    private let service = BrightspaceService.shared
    private var authSession: ASWebAuthenticationSession?
    private var contextProvider: BSPresentationContextProvider?
    private var sessionExpiredHandled = false
    private var freshLoginGracePeriod = false

    private let recentSchoolsKey = "bs_recent_schools"
    private let pinnedCoursesKey = "bs_pinned_courses"
    private let gradeGoalsKey = "bs_grade_goals"
    private let studyStreakKey = "bs_study_streak"
    private let lastStudyDateKey = "bs_last_study_date"
    private let courseNotesKey = "bs_course_notes"
    private let completedAssignmentsKey = "bs_completed_assignments"
    private let notificationPrefsKey = "bs_notification_prefs"

    init() {
        isSignedIn = service.isSignedIn
        userProfile = service.savedUserProfile
        institutionURL = service.savedInstitutionURL ?? ""
        clientId = service.savedClientId ?? ""
        loadRecentSchools()
        loadPinnedCourses()
        loadGradeGoals()
        loadStudyStreak()
        loadCourseNotes()
        loadCompletedAssignments()
        loadNotificationPrefs()
        if isSignedIn {
            service.restoreSavedCookies()
        }
    }

    var hasInstitutionURL: Bool {
        !institutionURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isConfigured: Bool {
        !institutionURL.isEmpty && !clientId.isEmpty
    }

    func saveInstitutionURL() {
        let cleaned = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        service.saveInstitutionURL(cleaned)
        institutionURL = cleaned
    }

    func saveConfiguration() {
        let cleaned = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        service.saveInstitutionURL(cleaned)
        service.saveClientId(clientId.trimmingCharacters(in: .whitespacesAndNewlines))
        institutionURL = cleaned
    }

    // MARK: - Web Login (Cookie-Based)

    func startWebLogin() {
        var trimmed = institutionURL.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            signInError = "Please enter your institution's Brightspace URL."
            return
        }

        if trimmed.hasPrefix("www.") {
            trimmed = String(trimmed.dropFirst(4))
        }

        guard let normalized = BrightspaceService.normalizeInstitutionURL(trimmed) else {
            signInError = "Please enter your institution's Brightspace URL."
            return
        }

        var cleaned = normalized
        if cleaned.hasPrefix("https://") { cleaned = String(cleaned.dropFirst(8)) }
        if cleaned.hasPrefix("http://") { cleaned = String(cleaned.dropFirst(7)) }

        while cleaned.hasSuffix("/") {
            cleaned = String(cleaned.dropLast())
        }

        if !cleaned.contains(".") {
            signInError = "That doesn't look like a valid URL. Try searching for your school's name or enter its Brightspace URL (e.g. myschool.brightspace.com)"
            return
        }

        let hostPart: String
        if let slashIdx = cleaned.firstIndex(of: "/") {
            hostPart = String(cleaned[..<slashIdx])
        } else {
            hostPart = cleaned
        }
        let parts = hostPart.split(separator: ".")
        guard parts.count >= 2, let tld = parts.last, tld.count >= 2 else {
            signInError = "That doesn't look like a valid URL. Make sure it includes a domain (e.g. myschool.brightspace.com)"
            return
        }

        institutionURL = cleaned
        saveInstitutionURL()
        signInError = nil
        sessionExpired = false
        showWebLogin = true
    }

    func saveRecentSchool(name: String, url: String) {
        recentSchools.removeAll { $0.url == url }
        recentSchools.insert((name: name, url: url), at: 0)
        if recentSchools.count > 5 {
            recentSchools = Array(recentSchools.prefix(5))
        }
        let encoded = recentSchools.map { "\($0.name)|\($0.url)" }
        DatabaseService.shared.setString(encoded.joined(separator: ";;;"), forKey: recentSchoolsKey)
    }

    private func loadRecentSchools() {
        guard let stored = DatabaseService.shared.getString(forKey: recentSchoolsKey), !stored.isEmpty else { return }
        recentSchools = stored.components(separatedBy: ";;;").compactMap { entry in
            let parts = entry.components(separatedBy: "|")
            guard parts.count == 2 else { return nil }
            return (name: parts[0], url: parts[1])
        }
    }

    func handleWebLoginSuccess(cookies: [HTTPCookie]) {
        service.saveCookieLogin(cookies: cookies)
        isSignedIn = true
        showWebLogin = false
        signInError = nil
        sessionExpired = false
        errorMessage = nil
        sessionExpiredHandled = false
        freshLoginGracePeriod = true
        Task {
            try? await Task.sleep(for: .seconds(2.0))
            service.restoreSavedCookies()

            await service.discoverAPIVersion()

            var retries = 0
            var valid = false
            while retries < 6 && !valid {
                let result = await service.validateConnectionDetailed()
                valid = result == .valid
                if !valid {
                    retries += 1
                    if retries <= 2 {
                        service.restoreSavedCookies()
                    }
                    try? await Task.sleep(for: .seconds(Double(retries) * 1.5))
                    service.restoreSavedCookies()
                }
            }
            await loadInitialData()
            freshLoginGracePeriod = false
        }
    }

    func handleWebLoginDismiss() {
        showWebLogin = false
    }

    // MARK: - OAuth2 Login

    func signInWithOAuth() {
        signInError = nil

        guard isConfigured else {
            signInError = "Please configure your institution URL and Client ID first."
            showAdvancedSetup = true
            return
        }

        saveConfiguration()

        guard let authURL = service.buildAuthURL() else {
            signInError = "Failed to build authentication URL. Check your Client ID."
            return
        }

        isSigningIn = true

        let session = ASWebAuthenticationSession(url: authURL, callback: .customScheme("studystreak")) { [weak self] callbackURL, error in
            Task { @MainActor in
                guard let self else { return }
                defer { self.isSigningIn = false }

                if let error {
                    if (error as NSError).code == ASWebAuthenticationSessionError.canceledLogin.rawValue {
                        return
                    }
                    self.signInError = "Sign-in failed: \(error.localizedDescription)"
                    return
                }

                guard let callbackURL,
                      let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                      let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                    self.signInError = "Failed to get authorization code."
                    return
                }

                if let errorParam = components.queryItems?.first(where: { $0.name == "error" })?.value {
                    self.signInError = "Brightspace returned error: \(errorParam)"
                    return
                }

                do {
                    _ = try await self.service.exchangeCodeForToken(code: code)
                    self.isSignedIn = true
                    self.sessionExpired = false
                    await self.loadInitialData()
                } catch {
                    self.signInError = error.localizedDescription
                }
            }
        }

        session.prefersEphemeralWebBrowserSession = false

        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first,
              window.rootViewController != nil else {
            isSigningIn = false
            return
        }

        let provider = BSPresentationContextProvider(anchor: window)
        contextProvider = provider
        authSession = session
        session.presentationContextProvider = provider
        session.start()
    }

    func signOut() {
        service.signOut()
        isSignedIn = false
        sessionExpired = false
        enrollments = []
        gradeValues = [:]
        dropboxFolders = [:]
        newsItems = [:]
        contentModules = [:]
        discussionForums = [:]
        calendarEvents = [:]
        quizzes = [:]
        userProfile = nil
        signInError = nil
        errorMessage = nil
        authSession = nil
        contextProvider = nil
        courseSearchText = ""
        selectedCourseDetail = nil
        syncProgress = 0
        failedCourseLoads = 0
    }

    func reconnect() {
        sessionExpired = false
        sessionExpiredHandled = false
        signInError = nil
        errorMessage = nil
        service.restoreSavedCookies()
        startWebLogin()
    }

    func tryAutoReconnect() async {
        guard isSignedIn || sessionExpired else { return }
        isValidatingSession = true
        defer { isValidatingSession = false }

        service.restoreSavedCookies()

        var result = await service.validateConnectionDetailed()
        if result != .valid {
            for attempt in 1...3 {
                try? await Task.sleep(for: .seconds(Double(attempt) * 1.5))
                service.restoreSavedCookies()
                result = await service.validateConnectionDetailed()
                if result == .valid { break }
            }
        }

        switch result {
        case .valid:
            isSignedIn = true
            sessionExpired = false
            sessionExpiredHandled = false
            signInError = nil
            errorMessage = nil
            await loadInitialData()
        case .networkError:
            errorMessage = "Could not connect to Brightspace. Check your internet connection."
        case .serverError:
            errorMessage = "Brightspace server is temporarily unavailable. Try again shortly."
        case .sessionExpired:
            break
        }
    }

    // MARK: - Data Loading

    func loadInitialData() async {
        isSyncing = true
        syncProgress = 0
        failedCourseLoads = 0
        errorMessage = nil
        sessionExpiredHandled = false
        newGradeCount = 0
        gradeChanges = []
        defer {
            isSyncing = false
            lastSyncedAt = Date()
        }

        await loadEnrollments()

        if enrollments.isEmpty && isSignedIn && !sessionExpiredHandled {
            await service.discoverAPIVersion()
            await loadEnrollments()
        }

        guard !enrollments.isEmpty || isSignedIn else { return }
        guard !sessionExpiredHandled else { return }

        do {
            userProfile = try await service.fetchWhoAmI()
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
            return
        } catch let error as BrightspaceError {
            if case .serverError = error {
                errorMessage = error.localizedDescription
            }
        } catch {}

        let courses = activeCourses
        guard !courses.isEmpty else { return }

        let totalTasks = courses.count * 7
        var completedTasks = 0

        let maxConcurrent = 3
        for batchStart in stride(from: 0, to: courses.count, by: maxConcurrent) {
            guard !sessionExpiredHandled else { break }
            let batchEnd = min(batchStart + maxConcurrent, courses.count)
            let batch = Array(courses[batchStart..<batchEnd])

            await withTaskGroup(of: Void.self) { group in
                for enrollment in batch {
                    let orgId = enrollment.orgUnit.id

                    group.addTask {
                        await self.loadGrades(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadDropboxFolders(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadNews(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadContentModules(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadCalendarEvents(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadDiscussionForums(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                    group.addTask {
                        await self.loadQuizzes(for: orgId)
                        completedTasks += 1
                        self.syncProgress = Double(completedTasks) / Double(totalTasks)
                    }
                }
            }
        }

        syncProgress = 1.0

        TeacherPostNotificationService.shared.checkForNewBSNews(newsItems: newsItems, enrollments: activeCourses)
    }

    func refreshIfNeeded() async {
        guard isSignedIn, !isLoading, !isSyncing else { return }
        if let last = lastSyncedAt, Date().timeIntervalSince(last) < 300 { return }

        service.restoreSavedCookies()

        var result = await service.validateConnectionDetailed()
        if result != .valid {
            for attempt in 1...3 {
                try? await Task.sleep(for: .seconds(Double(attempt) * 1.0))
                service.restoreSavedCookies()
                result = await service.validateConnectionDetailed()
                if result == .valid { break }
            }
            if result != .valid {
                switch result {
                case .sessionExpired:
                    handleSessionExpiry()
                case .networkError:
                    errorMessage = "Could not connect to Brightspace. Check your internet connection and try again."
                case .serverError:
                    errorMessage = "Brightspace server is temporarily unavailable. Please try again shortly."
                case .valid:
                    break
                }
                return
            }
        }
        await loadInitialData()
    }

    var lastSyncedLabel: String? {
        guard let lastSyncedAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastSyncedAt, relativeTo: Date())
    }

    func loadEnrollments() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            enrollments = try await service.fetchMyEnrollments()
        } catch let error as BrightspaceError {
            if error.isSessionError {
                service.restoreSavedCookies()
                try? await Task.sleep(for: .seconds(1))
                do {
                    enrollments = try await service.fetchMyEnrollments()
                    return
                } catch let retryError as BrightspaceError where retryError.isSessionError {
                    handleSessionExpiry()
                    return
                } catch let retryError as BrightspaceError {
                    if case .networkError = retryError {
                        errorMessage = "Could not connect to Brightspace. Check your internet connection."
                    } else {
                        errorMessage = retryError.localizedDescription
                    }
                    return
                } catch {
                    errorMessage = error.localizedDescription
                    return
                }
            }
            if case .serverError = error {
                errorMessage = error.localizedDescription
                return
            }
            if case .networkError = error {
                errorMessage = "Could not connect to Brightspace. Check your internet connection."
                return
            }
            errorMessage = error.localizedDescription
        } catch {
            let nsError = error as NSError
            if nsError.domain == NSURLErrorDomain {
                errorMessage = "Could not connect to Brightspace. Check your internet connection."
            } else {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func handleSessionExpiry() {
        guard !sessionExpiredHandled else { return }
        if freshLoginGracePeriod { return }
        sessionExpiredHandled = true
        isSignedIn = false
        sessionExpired = true
        signInError = "Your Brightspace session has expired. Please sign in again to continue."
    }

    func loadGrades(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let grades = try await service.fetchGradeValues(orgUnitId: orgUnitId)
            detectGradeChanges(orgUnitId: orgUnitId, newGrades: grades)
            gradeValues[orgUnitId] = grades
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let grades = try await service.fetchGradeValues(orgUnitId: orgUnitId)
                detectGradeChanges(orgUnitId: orgUnitId, newGrades: grades)
                gradeValues[orgUnitId] = grades
            } catch {
                gradeValues[orgUnitId] = gradeValues[orgUnitId] ?? []
                failedCourseLoads += 1
            }
        }
    }

    private func detectGradeChanges(orgUnitId: Int, newGrades: [BSGradeValue]) {
        let oldGrades = gradeValues[orgUnitId] ?? []
        guard !oldGrades.isEmpty else {
            previousGradeValues[orgUnitId] = newGrades
            return
        }
        let courseName = activeCourses.first(where: { $0.orgUnit.id == orgUnitId })?.orgUnit.name ?? "Course"
        let oldMap = Dictionary(uniqueKeysWithValues: oldGrades.compactMap { g -> (Int, BSGradeValue)? in
            guard g.gradeObjectIdentifier != nil else { return nil }
            return (g.id, g)
        })
        for newGrade in newGrades {
            guard let newPct = newGrade.percentage else { continue }
            if let old = oldMap[newGrade.id] {
                if old.pointsNumerator == nil && newGrade.pointsNumerator != nil {
                    newGradeCount += 1
                    gradeChanges.append((courseName: courseName, itemName: newGrade.gradeObjectName ?? "Grade Item", oldPct: nil, newPct: newPct))
                } else if let oldPct = old.percentage, abs(oldPct - newPct) > 0.01 {
                    gradeChanges.append((courseName: courseName, itemName: newGrade.gradeObjectName ?? "Grade Item", oldPct: oldPct, newPct: newPct))
                }
            } else if newGrade.pointsNumerator != nil {
                newGradeCount += 1
                gradeChanges.append((courseName: courseName, itemName: newGrade.gradeObjectName ?? "Grade Item", oldPct: nil, newPct: newPct))
            }
        }
        previousGradeValues[orgUnitId] = newGrades
    }

    func clearGradeChanges() {
        newGradeCount = 0
        gradeChanges = []
    }

    func loadDropboxFolders(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let folders = try await service.fetchDropboxFolders(orgUnitId: orgUnitId)
            dropboxFolders[orgUnitId] = folders
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let folders = try await service.fetchDropboxFolders(orgUnitId: orgUnitId)
                dropboxFolders[orgUnitId] = folders
            } catch {
                dropboxFolders[orgUnitId] = dropboxFolders[orgUnitId] ?? []
                failedCourseLoads += 1
            }
        }
    }

    func loadNews(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let items = try await service.fetchNews(orgUnitId: orgUnitId)
            newsItems[orgUnitId] = items
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let items = try await service.fetchNews(orgUnitId: orgUnitId)
                newsItems[orgUnitId] = items
            } catch {
                newsItems[orgUnitId] = newsItems[orgUnitId] ?? []
                failedCourseLoads += 1
            }
        }
    }

    // MARK: - Computed Properties

    var activeCourses: [BSMyEnrollment] {
        enrollments.filter { $0.access?.isActive == true || $0.access?.canAccess == true }
    }

    var filteredCourses: [BSMyEnrollment] {
        let courses = activeCourses
        guard !courseSearchText.isEmpty else { return courses }
        return courses.filter {
            $0.orgUnit.name.localizedStandardContains(courseSearchText) ||
            ($0.orgUnit.code ?? "").localizedStandardContains(courseSearchText)
        }
    }

    var overallGPA: Double? {
        let courseAverages = activeCourses.compactMap { courseGradeAverage(for: $0.orgUnit.id) }
        guard !courseAverages.isEmpty else { return nil }
        return courseAverages.reduce(0, +) / Double(courseAverages.count)
    }

    var totalUpcomingCount: Int {
        upcomingAssignments().count
    }

    var totalOverdueCount: Int {
        overdueAssignments().count
    }

    var totalNewsCount: Int {
        newsItems.values.reduce(0) { $0 + $1.count }
    }

    func gradesForCourse(_ orgUnitId: Int) -> [BSGradeValue] {
        gradeValues[orgUnitId] ?? []
    }

    func assignmentsForCourse(_ orgUnitId: Int) -> [BSDropboxFolder] {
        dropboxFolders[orgUnitId] ?? []
    }

    func newsForCourse(_ orgUnitId: Int) -> [BSNewsItem] {
        newsItems[orgUnitId] ?? []
    }

    func courseGradeAverage(for orgUnitId: Int) -> Double? {
        let grades = gradesForCourse(orgUnitId)
        let graded = grades.filter { $0.pointsNumerator != nil && $0.pointsDenominator != nil }
        guard !graded.isEmpty else { return nil }
        var totalNum: Double = 0
        var totalDen: Double = 0
        for g in graded {
            totalNum += g.pointsNumerator ?? 0
            totalDen += g.pointsDenominator ?? 0
        }
        guard totalDen > 0 else { return nil }
        return (totalNum / totalDen) * 100
    }

    func upcomingAssignments() -> [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)] {
        var result: [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)] = []
        let now = Date()
        for enrollment in activeCourses {
            let folders = assignmentsForCourse(enrollment.orgUnit.id)
            for folder in folders {
                if let due = folder.dueAsDate, due > now {
                    result.append((enrollment: enrollment, folder: folder))
                }
            }
        }
        return result.sorted { ($0.folder.dueAsDate ?? .distantFuture) < ($1.folder.dueAsDate ?? .distantFuture) }
    }

    func overdueAssignments() -> [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)] {
        var result: [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)] = []
        let now = Date()
        for enrollment in activeCourses {
            let folders = assignmentsForCourse(enrollment.orgUnit.id)
            for folder in folders {
                if let due = folder.dueAsDate, due < now {
                    result.append((enrollment: enrollment, folder: folder))
                }
            }
        }
        return result.sorted { ($0.folder.dueAsDate ?? .distantPast) > ($1.folder.dueAsDate ?? .distantPast) }
    }

    var allNewsItems: [(enrollment: BSMyEnrollment, news: BSNewsItem)] {
        var result: [(enrollment: BSMyEnrollment, news: BSNewsItem)] = []
        for enrollment in activeCourses {
            let items = newsForCourse(enrollment.orgUnit.id)
            for item in items {
                result.append((enrollment: enrollment, news: item))
            }
        }
        return result
    }

    var totalAssignments: Int {
        dropboxFolders.values.reduce(0) { $0 + $1.count }
    }

    var totalGradedItems: Int {
        gradeValues.values.reduce(0) { total, grades in
            total + grades.filter { $0.pointsNumerator != nil }.count
        }
    }

    func contentForCourse(_ orgUnitId: Int) -> [BSContentModule] {
        contentModules[orgUnitId] ?? []
    }

    func forumsForCourse(_ orgUnitId: Int) -> [BSDiscussionForum] {
        discussionForums[orgUnitId] ?? []
    }

    func eventsForCourse(_ orgUnitId: Int) -> [BSCalendarEvent] {
        calendarEvents[orgUnitId] ?? []
    }

    func loadContentModules(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let modules = try await service.fetchContentModules(orgUnitId: orgUnitId)
            contentModules[orgUnitId] = modules
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let modules = try await service.fetchContentModules(orgUnitId: orgUnitId)
                contentModules[orgUnitId] = modules
            } catch {
                contentModules[orgUnitId] = contentModules[orgUnitId] ?? []
            }
        }
    }

    func loadDiscussionForums(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let forums = try await service.fetchDiscussionForums(orgUnitId: orgUnitId)
            discussionForums[orgUnitId] = forums
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let forums = try await service.fetchDiscussionForums(orgUnitId: orgUnitId)
                discussionForums[orgUnitId] = forums
            } catch {
                discussionForums[orgUnitId] = discussionForums[orgUnitId] ?? []
            }
        }
    }

    func loadCalendarEvents(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let events = try await service.fetchCalendarEvents(orgUnitId: orgUnitId)
            calendarEvents[orgUnitId] = events
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            try? await Task.sleep(for: .seconds(1))
            do {
                let events = try await service.fetchCalendarEvents(orgUnitId: orgUnitId)
                calendarEvents[orgUnitId] = events
            } catch {
                calendarEvents[orgUnitId] = calendarEvents[orgUnitId] ?? []
            }
        }
    }

    func loadQuizzes(for orgUnitId: Int) async {
        guard !sessionExpiredHandled else { return }
        do {
            let items = try await service.fetchQuizzes(orgUnitId: orgUnitId)
            quizzes[orgUnitId] = items
        } catch let error as BrightspaceError where error.isSessionError {
            handleSessionExpiry()
        } catch {
            quizzes[orgUnitId] = quizzes[orgUnitId] ?? []
        }
    }

    func quizzesForCourse(_ orgUnitId: Int) -> [BSQuiz] {
        quizzes[orgUnitId] ?? []
    }

    var totalQuizCount: Int {
        quizzes.values.reduce(0) { $0 + $1.count }
    }

    var upcomingQuizzes: [(enrollment: BSMyEnrollment, quiz: BSQuiz)] {
        let now = Date()
        var result: [(enrollment: BSMyEnrollment, quiz: BSQuiz)] = []
        for enrollment in activeCourses {
            let courseQuizzes = quizzesForCourse(enrollment.orgUnit.id)
            for quiz in courseQuizzes {
                if let due = quiz.dueAsDate, due > now {
                    result.append((enrollment: enrollment, quiz: quiz))
                }
            }
        }
        return result.sorted { ($0.quiz.dueAsDate ?? .distantFuture) < ($1.quiz.dueAsDate ?? .distantFuture) }
    }

    var upcomingQuizCount: Int {
        upcomingQuizzes.count
    }

    // MARK: - Pinned Courses

    func isPinned(_ orgUnitId: Int) -> Bool {
        pinnedCourseIds.contains(orgUnitId)
    }

    func togglePinned(_ orgUnitId: Int) {
        if pinnedCourseIds.contains(orgUnitId) {
            pinnedCourseIds.remove(orgUnitId)
        } else {
            pinnedCourseIds.insert(orgUnitId)
        }
        savePinnedCourses()
    }

    private func savePinnedCourses() {
        let ids = pinnedCourseIds.map { String($0) }.joined(separator: ",")
        DatabaseService.shared.setString(ids, forKey: pinnedCoursesKey)
    }

    private func loadPinnedCourses() {
        guard let stored = DatabaseService.shared.getString(forKey: pinnedCoursesKey), !stored.isEmpty else { return }
        pinnedCourseIds = Set(stored.components(separatedBy: ",").compactMap { Int($0) })
    }

    var sortedActiveCourses: [BSMyEnrollment] {
        let courses = activeCourses
        let pinned = courses.filter { pinnedCourseIds.contains($0.orgUnit.id) }
        let unpinned = courses.filter { !pinnedCourseIds.contains($0.orgUnit.id) }
        return pinned + unpinned
    }

    // MARK: - Grade Goals

    func gradeGoal(for orgUnitId: Int) -> Double? {
        gradeGoals[orgUnitId]
    }

    func setGradeGoal(_ target: Double, for orgUnitId: Int) {
        gradeGoals[orgUnitId] = target
        saveGradeGoals()
    }

    func removeGradeGoal(for orgUnitId: Int) {
        gradeGoals.removeValue(forKey: orgUnitId)
        saveGradeGoals()
    }

    private func saveGradeGoals() {
        let pairs = gradeGoals.map { "\($0.key):\($0.value)" }.joined(separator: ",")
        DatabaseService.shared.setString(pairs, forKey: gradeGoalsKey)
    }

    private func loadGradeGoals() {
        guard let stored = DatabaseService.shared.getString(forKey: gradeGoalsKey), !stored.isEmpty else { return }
        for pair in stored.components(separatedBy: ",") {
            let parts = pair.components(separatedBy: ":")
            guard parts.count == 2, let id = Int(parts[0]), let val = Double(parts[1]) else { continue }
            gradeGoals[id] = val
        }
    }

    var coursesNeedingAttention: [(enrollment: BSMyEnrollment, current: Double, goal: Double)] {
        activeCourses.compactMap { enrollment in
            guard let goal = gradeGoals[enrollment.orgUnit.id],
                  let current = courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
            guard current < goal else { return nil }
            return (enrollment: enrollment, current: current, goal: goal)
        }.sorted { ($0.goal - $0.current) > ($1.goal - $1.current) }
    }

    var coursesOnTrack: [(enrollment: BSMyEnrollment, current: Double, goal: Double)] {
        activeCourses.compactMap { enrollment in
            guard let goal = gradeGoals[enrollment.orgUnit.id],
                  let current = courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
            guard current >= goal else { return nil }
            return (enrollment: enrollment, current: current, goal: goal)
        }
    }

    // MARK: - Assignment Reminders

    func scheduleReminder(for folderId: Int, at date: Date) {
        assignmentReminders[folderId] = date
    }

    func hasReminder(for folderId: Int) -> Bool {
        assignmentReminders[folderId] != nil
    }

    func removeReminder(for folderId: Int) {
        assignmentReminders.removeValue(forKey: folderId)
    }

    // MARK: - Study Streak

    func recordStudyActivity() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())

        if let lastDate = lastStudyDate {
            let lastDay = cal.startOfDay(for: lastDate)
            if lastDay == today { return }
            let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
            if lastDay == yesterday {
                studyStreak += 1
            } else {
                studyStreak = 1
            }
        } else {
            studyStreak = 1
        }
        lastStudyDate = Date()
        saveStudyStreak()
    }

    private func saveStudyStreak() {
        DatabaseService.shared.setDouble(Double(studyStreak), forKey: studyStreakKey)
        if let date = lastStudyDate {
            DatabaseService.shared.setDouble(date.timeIntervalSince1970, forKey: lastStudyDateKey)
        }
    }

    private func loadStudyStreak() {
        studyStreak = Int(DatabaseService.shared.getDouble(forKey: studyStreakKey))
        let ts = DatabaseService.shared.getDouble(forKey: lastStudyDateKey)
        if ts > 0 {
            lastStudyDate = Date(timeIntervalSince1970: ts)
            let cal = Calendar.current
            let today = cal.startOfDay(for: Date())
            let lastDay = cal.startOfDay(for: lastStudyDate!)
            let yesterday = cal.date(byAdding: .day, value: -1, to: today)!
            if lastDay != today && lastDay != yesterday {
                studyStreak = 0
                saveStudyStreak()
            }
        }
    }

    // MARK: - Course Notes

    func setCourseNote(_ note: String, for orgUnitId: Int) {
        if note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            courseNotes.removeValue(forKey: orgUnitId)
        } else {
            courseNotes[orgUnitId] = note
        }
        saveCourseNotes()
    }

    func courseNote(for orgUnitId: Int) -> String {
        courseNotes[orgUnitId] ?? ""
    }

    private func saveCourseNotes() {
        let pairs = courseNotes.map { "\($0.key)=\($0.value.replacingOccurrences(of: ";;;", with: ""))" }.joined(separator: ";;;")
        DatabaseService.shared.setString(pairs, forKey: courseNotesKey)
    }

    private func loadCourseNotes() {
        guard let stored = DatabaseService.shared.getString(forKey: courseNotesKey), !stored.isEmpty else { return }
        for pair in stored.components(separatedBy: ";;;") {
            if let eqIdx = pair.firstIndex(of: "=") {
                let key = String(pair[pair.startIndex..<eqIdx])
                let value = String(pair[pair.index(after: eqIdx)...])
                if let id = Int(key) {
                    courseNotes[id] = value
                }
            }
        }
    }

    // MARK: - Completed Assignments

    func markAssignmentCompleted(_ folderId: Int) {
        completedAssignmentIds.insert(folderId)
        saveCompletedAssignments()
    }

    func unmarkAssignmentCompleted(_ folderId: Int) {
        completedAssignmentIds.remove(folderId)
        saveCompletedAssignments()
    }

    func isAssignmentCompleted(_ folderId: Int) -> Bool {
        completedAssignmentIds.contains(folderId)
    }

    private func saveCompletedAssignments() {
        let ids = completedAssignmentIds.map { String($0) }.joined(separator: ",")
        DatabaseService.shared.setString(ids, forKey: completedAssignmentsKey)
    }

    private func loadCompletedAssignments() {
        guard let stored = DatabaseService.shared.getString(forKey: completedAssignmentsKey), !stored.isEmpty else { return }
        completedAssignmentIds = Set(stored.components(separatedBy: ",").compactMap { Int($0) })
    }

    // MARK: - Persistent Notification Prefs

    func toggleNotificationsPersistent(for orgUnitId: Int) {
        let current = courseNotificationPrefs[orgUnitId] ?? true
        courseNotificationPrefs[orgUnitId] = !current
        saveNotificationPrefs()
    }

    private func saveNotificationPrefs() {
        let disabled = courseNotificationPrefs.filter { !$0.value }.map { String($0.key) }.joined(separator: ",")
        DatabaseService.shared.setString(disabled, forKey: notificationPrefsKey)
    }

    private func loadNotificationPrefs() {
        guard let stored = DatabaseService.shared.getString(forKey: notificationPrefsKey), !stored.isEmpty else { return }
        for idStr in stored.components(separatedBy: ",") {
            if let id = Int(idStr) {
                courseNotificationPrefs[id] = false
            }
        }
    }

    // MARK: - Study Priority

    struct StudyPriorityItem: Identifiable {
        let id: String
        let courseName: String
        let itemName: String
        let reason: String
        let urgencyScore: Int
        let icon: String
        let color: Color
        let dueDate: Date?
        let orgUnitId: Int
        let folderId: Int?
    }

    var studyPriorityList: [StudyPriorityItem] {
        var items: [StudyPriorityItem] = []
        let now = Date()
        let cal = Calendar.current

        for item in overdueAssignments() {
            guard !isAssignmentCompleted(item.folder.id) else { continue }
            items.append(StudyPriorityItem(
                id: "overdue-\(item.folder.id)",
                courseName: item.enrollment.orgUnit.name,
                itemName: item.folder.name,
                reason: "Overdue",
                urgencyScore: 100,
                icon: "exclamationmark.triangle.fill",
                color: .red,
                dueDate: item.folder.dueAsDate,
                orgUnitId: item.enrollment.orgUnit.id,
                folderId: item.folder.id
            ))
        }

        for item in upcomingAssignments() {
            guard !isAssignmentCompleted(item.folder.id) else { continue }
            guard let due = item.folder.dueAsDate else { continue }
            let hours = cal.dateComponents([.hour], from: now, to: due).hour ?? 999
            let score: Int
            let reason: String
            let color: Color
            if hours <= 6 {
                score = 90; reason = "Due in \(hours)h"; color = .red
            } else if hours <= 24 {
                score = 75; reason = "Due today"; color = .orange
            } else if hours <= 48 {
                score = 60; reason = "Due tomorrow"; color = .yellow
            } else if hours <= 168 {
                score = 40; reason = "Due this week"; color = .blue
            } else {
                continue
            }
            items.append(StudyPriorityItem(
                id: "upcoming-\(item.folder.id)",
                courseName: item.enrollment.orgUnit.name,
                itemName: item.folder.name,
                reason: reason,
                urgencyScore: score,
                icon: hours <= 24 ? "flame.fill" : "clock.fill",
                color: color,
                dueDate: due,
                orgUnitId: item.enrollment.orgUnit.id,
                folderId: item.folder.id
            ))
        }

        for course in coursesNeedingAttention {
            items.append(StudyPriorityItem(
                id: "grade-\(course.enrollment.orgUnit.id)",
                courseName: course.enrollment.orgUnit.name,
                itemName: "Grade below goal",
                reason: "\(Int(course.current))% → \(Int(course.goal))%",
                urgencyScore: 30,
                icon: "chart.line.downtrend.xyaxis",
                color: .orange,
                dueDate: nil,
                orgUnitId: course.enrollment.orgUnit.id,
                folderId: nil
            ))
        }

        return items.sorted { $0.urgencyScore > $1.urgencyScore }
    }

    var completionRate: Double {
        let total = dropboxFolders.values.reduce(0) { $0 + $1.count }
        guard total > 0 else { return 0 }
        let completed = dropboxFolders.values.reduce(0) { total, folders in
            total + folders.filter { isAssignmentCompleted($0.id) }.count
        }
        return Double(completed) / Double(total) * 100
    }

    var sortedNewsItems: [(enrollment: BSMyEnrollment, news: BSNewsItem)] {
        allNewsItems.sorted { lhs, rhs in
            let lhsDate = parseISO8601(lhs.news.createdDate)
            let rhsDate = parseISO8601(rhs.news.createdDate)
            return (lhsDate ?? .distantPast) > (rhsDate ?? .distantPast)
        }
    }

    var allCalendarEvents: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)] {
        var result: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)] = []
        for enrollment in activeCourses {
            let events = eventsForCourse(enrollment.orgUnit.id)
            for event in events {
                result.append((enrollment: enrollment, event: event))
            }
        }
        return result.sorted {
            ($0.event.startAsDate ?? .distantFuture) < ($1.event.startAsDate ?? .distantFuture)
        }
    }

    var upcomingCalendarEvents: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)] {
        let now = Date()
        return allCalendarEvents.filter { ($0.event.startAsDate ?? .distantPast) >= now }
    }

    var todayEvents: [(enrollment: BSMyEnrollment, event: BSCalendarEvent)] {
        let cal = Calendar.current
        return allCalendarEvents.filter {
            guard let date = $0.event.startAsDate else { return false }
            return cal.isDateInToday(date)
        }
    }

    var thisWeekAssignmentCount: Int {
        let now = Date()
        let weekEnd = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
        return upcomingAssignments().filter {
            guard let due = $0.folder.dueAsDate else { return false }
            return due >= now && due <= weekEnd
        }.count
    }

    var unreadNewsCount: Int {
        let oneDayAgo = Date().addingTimeInterval(-86400)
        return sortedNewsItems.filter {
            let date = parseISO8601($0.news.createdDate)
            return (date ?? .distantPast) > oneDayAgo
        }.count
    }

    func parseISO8601(_ string: String?) -> Date? {
        guard let string else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: string) ?? ISO8601DateFormatter().date(from: string)
    }

    func upcomingAssignmentsForCourse(_ orgUnitId: Int) -> [BSDropboxFolder] {
        let now = Date()
        return (dropboxFolders[orgUnitId] ?? [])
            .filter { folder in
                guard let due = folder.dueAsDate, due > now else { return false }
                return true
            }
            .sorted { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
    }

    var weeklyDeadlineTimeline: [BSWeekDay] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).map { offset in
            let date = cal.date(byAdding: .day, value: offset, to: today)!
            let assignments = upcomingAssignments().filter { item in
                guard let due = item.folder.dueAsDate else { return false }
                return cal.isDate(due, inSameDayAs: date)
            }
            return BSWeekDay(date: date, assignments: assignments.map { $0.folder }, courseNames: assignments.map { $0.enrollment.orgUnit.name })
        }
    }

    var courseCompletionStats: [(enrollment: BSMyEnrollment, graded: Int, total: Int)] {
        activeCourses.compactMap { enrollment in
            let orgId = enrollment.orgUnit.id
            let totalAssignments = assignmentsForCourse(orgId).count
            guard totalAssignments > 0 else { return nil }
            let gradedCount = gradesForCourse(orgId).filter { $0.pointsNumerator != nil }.count
            return (enrollment: enrollment, graded: gradedCount, total: totalAssignments)
        }
    }

    var highestGradeCourse: (name: String, grade: Double)? {
        let courseAverages = activeCourses.compactMap { enrollment -> (String, Double)? in
            guard let avg = courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
            return (enrollment.orgUnit.name, avg)
        }
        return courseAverages.max(by: { $0.1 < $1.1 })
    }

    var lowestGradeCourse: (name: String, grade: Double)? {
        let courseAverages = activeCourses.compactMap { enrollment -> (String, Double)? in
            guard let avg = courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
            return (enrollment.orgUnit.name, avg)
        }
        return courseAverages.min(by: { $0.1 < $1.1 })
    }

    var nextDeadline: (folder: BSDropboxFolder, courseName: String, timeRemaining: String)? {
        guard let next = upcomingAssignments().first else { return nil }
        guard let due = next.folder.dueAsDate else { return nil }
        let remaining = due.timeIntervalSince(Date())
        let hours = Int(remaining / 3600)
        let timeStr: String
        if hours < 1 {
            timeStr = "\(max(1, Int(remaining / 60)))m left"
        } else if hours < 24 {
            timeStr = "\(hours)h left"
        } else {
            let days = hours / 24
            timeStr = "\(days)d \(hours % 24)h left"
        }
        return (folder: next.folder, courseName: next.enrollment.orgUnit.name, timeRemaining: timeStr)
    }

    var dueTodayCount: Int {
        let cal = Calendar.current
        return upcomingAssignments().filter {
            guard let due = $0.folder.dueAsDate else { return false }
            return cal.isDateInToday(due)
        }.count
    }

    var dueTomorrowCount: Int {
        let cal = Calendar.current
        return upcomingAssignments().filter {
            guard let due = $0.folder.dueAsDate else { return false }
            return cal.isDateInTomorrow(due)
        }.count
    }

    // MARK: - Dropbox Submission

    func submitToDropbox(orgUnitId: Int, folderId: Int, comment: String, fileURLs: [URL]) async {
        isSubmitting = true
        submissionError = nil
        submissionSuccess = false
        defer { isSubmitting = false }

        do {
            try await service.submitToDropbox(orgUnitId: orgUnitId, folderId: folderId, comment: comment, fileURLs: fileURLs)
            submissionSuccess = true
            await loadMySubmissions(orgUnitId: orgUnitId, folderId: folderId)
        } catch let error as BrightspaceError {
            if error.isSessionError {
                submissionError = "Session expired. Please sign in again."
            } else {
                submissionError = error.localizedDescription
            }
        } catch {
            submissionError = error.localizedDescription
        }
    }

    func loadMySubmissions(orgUnitId: Int, folderId: Int) async {
        let key = "\(orgUnitId)-\(folderId)"
        do {
            let submissions = try await service.fetchMyDropboxSubmissions(orgUnitId: orgUnitId, folderId: folderId)
            dropboxSubmissions[key] = submissions
        } catch {
            dropboxSubmissions[key] = []
        }
    }

    func submissionsForFolder(orgUnitId: Int, folderId: Int) -> [BSDropboxSubmission] {
        dropboxSubmissions["\(orgUnitId)-\(folderId)"] ?? []
    }

    func resetSubmissionState() {
        submissionError = nil
        submissionSuccess = false
    }

    // MARK: - GPA Calculator

    func initializeWhatIfGrades(for orgUnitId: Int) {
        let grades = gradesForCourse(orgUnitId)
        whatIfGrades[orgUnitId] = grades.map { grade in
            BSWhatIfGrade(
                gradeObjectId: grade.id,
                originalNumerator: grade.pointsNumerator,
                originalDenominator: grade.pointsDenominator,
                whatIfNumerator: grade.pointsNumerator ?? 0,
                whatIfDenominator: grade.pointsDenominator ?? 100,
                name: grade.gradeObjectName ?? "Grade Item"
            )
        }
    }

    func whatIfAverage(for orgUnitId: Int) -> Double? {
        guard let grades = whatIfGrades[orgUnitId], !grades.isEmpty else { return nil }
        let graded = grades.filter { $0.whatIfDenominator > 0 }
        guard !graded.isEmpty else { return nil }
        var totalNum: Double = 0
        var totalDen: Double = 0
        for g in graded {
            totalNum += g.whatIfNumerator
            totalDen += g.whatIfDenominator
        }
        guard totalDen > 0 else { return nil }
        return (totalNum / totalDen) * 100
    }

    func resetWhatIfGrades(for orgUnitId: Int) {
        initializeWhatIfGrades(for: orgUnitId)
    }

    func gradeTrend(for orgUnitId: Int) -> [BSGradeTrend] {
        let grades = gradesForCourse(orgUnitId).filter { $0.pointsNumerator != nil && $0.pointsDenominator != nil }
        return grades.enumerated().compactMap { index, grade in
            guard let pct = grade.percentage else { return nil }
            return BSGradeTrend(id: grade.id, name: grade.gradeObjectName ?? "Item \(index + 1)", percentage: pct, index: index)
        }
    }

    func cumulativeGradeTrend(for orgUnitId: Int) -> [BSGradeTrend] {
        let grades = gradesForCourse(orgUnitId).filter { $0.pointsNumerator != nil && $0.pointsDenominator != nil }
        var cumNum: Double = 0
        var cumDen: Double = 0
        return grades.enumerated().compactMap { index, grade in
            guard let num = grade.pointsNumerator, let den = grade.pointsDenominator, den > 0 else { return nil }
            cumNum += num
            cumDen += den
            let pct = (cumNum / cumDen) * 100
            return BSGradeTrend(id: grade.id, name: grade.gradeObjectName ?? "Item \(index + 1)", percentage: pct, index: index)
        }
    }

    func assignmentStatus(_ folder: BSDropboxFolder) -> BSAssignmentStatus {
        guard let due = folder.dueAsDate else { return .noDate }
        let now = Date()
        let cal = Calendar.current
        if due < now { return .overdue }
        if cal.isDateInToday(due) { return .dueToday }
        let hoursUntilDue = cal.dateComponents([.hour], from: now, to: due).hour ?? 0
        if hoursUntilDue <= 48 { return .dueSoon }
        return .upcoming
    }

    // MARK: - Notification Preferences

    func isNotificationsEnabled(for orgUnitId: Int) -> Bool {
        courseNotificationPrefs[orgUnitId] ?? true
    }

    func toggleNotifications(for orgUnitId: Int) {
        courseNotificationPrefs[orgUnitId] = !(courseNotificationPrefs[orgUnitId] ?? true)
    }

    // MARK: - Semester Stats

    var semesterCreditsAttempted: Int {
        activeCourses.count
    }

    var semesterGradedCourses: Int {
        activeCourses.filter { courseGradeAverage(for: $0.orgUnit.id) != nil }.count
    }

    var gradeLetterDistribution: [String: Int] {
        var dist: [String: Int] = [:]
        for course in activeCourses {
            guard let avg = courseGradeAverage(for: course.orgUnit.id) else { continue }
            let letter = gradeLetter(for: avg)
            dist[letter, default: 0] += 1
        }
        return dist
    }

    func gradeLetter(for percentage: Double) -> String {
        switch percentage {
        case 93...200: return "A"
        case 90..<93: return "A-"
        case 87..<90: return "B+"
        case 83..<87: return "B"
        case 80..<83: return "B-"
        case 77..<80: return "C+"
        case 73..<77: return "C"
        case 70..<73: return "C-"
        case 67..<70: return "D+"
        case 60..<67: return "D"
        default: return "F"
        }
    }

    func gradePoints(for percentage: Double) -> Double {
        switch percentage {
        case 93...200: return 4.0
        case 90..<93: return 3.7
        case 87..<90: return 3.3
        case 83..<87: return 3.0
        case 80..<83: return 2.7
        case 77..<80: return 2.3
        case 73..<77: return 2.0
        case 70..<73: return 1.7
        case 67..<70: return 1.3
        case 60..<67: return 1.0
        default: return 0.0
        }
    }

    var estimatedSemesterGPA: Double? {
        let gradedCourses = activeCourses.compactMap { enrollment -> Double? in
            guard let avg = courseGradeAverage(for: enrollment.orgUnit.id) else { return nil }
            return gradePoints(for: avg)
        }
        guard !gradedCourses.isEmpty else { return nil }
        return gradedCourses.reduce(0, +) / Double(gradedCourses.count)
    }

    var workloadScore: WorkloadLevel {
        let overdue = overdueAssignments().count
        let dueToday = dueTodayCount
        let dueTomorrow = dueTomorrowCount
        let thisWeek = thisWeekAssignmentCount

        let score = overdue * 4 + dueToday * 3 + dueTomorrow * 2 + thisWeek
        if score >= 10 { return .heavy }
        if score >= 5 { return .moderate }
        if score >= 1 { return .light }
        return .clear
    }

    enum WorkloadLevel: String {
        case clear = "All Clear"
        case light = "Light"
        case moderate = "Moderate"
        case heavy = "Heavy"

        var icon: String {
            switch self {
            case .clear: return "checkmark.seal.fill"
            case .light: return "leaf.fill"
            case .moderate: return "flame.fill"
            case .heavy: return "bolt.fill"
            }
        }

        var color: Color {
            switch self {
            case .clear: return .green
            case .light: return .blue
            case .moderate: return .orange
            case .heavy: return .red
            }
        }

        var suggestion: String {
            switch self {
            case .clear: return "No pending deadlines. Great time to review or get ahead!"
            case .light: return "A few things coming up. Stay on track and you'll be fine."
            case .moderate: return "Several deadlines approaching. Prioritize the most urgent ones."
            case .heavy: return "Heavy workload ahead! Focus on overdue items first, then today's deadlines."
            }
        }
    }

    var urgentItemsCount: Int {
        let dueTodayOrTomorrow = upcomingAssignments().filter { item in
            guard let due = item.folder.dueAsDate else { return false }
            let cal = Calendar.current
            return cal.isDateInToday(due) || cal.isDateInTomorrow(due)
        }.count
        return dueTodayOrTomorrow + overdueAssignments().count
    }

    func filteredUpcomingAssignments() -> [(enrollment: BSMyEnrollment, folder: BSDropboxFolder)] {
        let now = Date()
        let cal = Calendar.current
        switch upcomingFilter {
        case .all:
            return upcomingAssignments()
        case .dueToday:
            return upcomingAssignments().filter {
                guard let due = $0.folder.dueAsDate else { return false }
                return cal.isDateInToday(due)
            }
        case .dueSoon:
            return upcomingAssignments().filter {
                guard let due = $0.folder.dueAsDate else { return false }
                let hours = cal.dateComponents([.hour], from: now, to: due).hour ?? 0
                return hours <= 48
            }
        case .thisWeek:
            let weekEnd = cal.date(byAdding: .day, value: 7, to: now) ?? now
            return upcomingAssignments().filter {
                guard let due = $0.folder.dueAsDate else { return false }
                return due <= weekEnd
            }
        case .overdue:
            return overdueAssignments()
        }
    }

    var totalDiscussionForums: Int {
        discussionForums.values.reduce(0) { $0 + $1.count }
    }

    var totalDiscussionTopics: Int {
        discussionForums.values.reduce(0) { total, forums in
            total + forums.reduce(0) { $0 + ($1.topics?.count ?? 0) }
        }
    }

    var focusNowItem: (folder: BSDropboxFolder, courseName: String, reason: String, urgencyLevel: Int)? {
        let overdue = overdueAssignments()
        if let first = overdue.first {
            return (folder: first.folder, courseName: first.enrollment.orgUnit.name, reason: "Overdue — submit ASAP", urgencyLevel: 3)
        }
        let cal = Calendar.current
        let dueTodayItems = upcomingAssignments().filter {
            guard let due = $0.folder.dueAsDate else { return false }
            return cal.isDateInToday(due)
        }
        if let first = dueTodayItems.first {
            return (folder: first.folder, courseName: first.enrollment.orgUnit.name, reason: "Due today", urgencyLevel: 2)
        }
        let dueSoonItems = upcomingAssignments().filter {
            guard let due = $0.folder.dueAsDate else { return false }
            let hours = cal.dateComponents([.hour], from: Date(), to: due).hour ?? 0
            return hours <= 48
        }
        if let first = dueSoonItems.first {
            return (folder: first.folder, courseName: first.enrollment.orgUnit.name, reason: "Due within 48 hours", urgencyLevel: 1)
        }
        return nil
    }
}

final class BSPresentationContextProvider: NSObject, ASWebAuthenticationPresentationContextProviding {
    let anchor: ASPresentationAnchor

    init(anchor: ASPresentationAnchor) {
        self.anchor = anchor
    }

    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        MainActor.assumeIsolated { anchor }
    }
}
