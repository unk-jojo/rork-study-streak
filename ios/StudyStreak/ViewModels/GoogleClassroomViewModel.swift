import SwiftUI
import UIKit
import GoogleSignIn

@Observable
class GoogleClassroomViewModel {
    var courses: [GCCourse] = []
    var courseWork: [String: [GCCourseWork]] = [:]
    var announcements: [String: [GCAnnouncement]] = [:]
    var submissions: [String: GCStudentSubmission] = [:]
    var selectedTab: ClassroomTab = .courses

    var userRole: UserRole = .student
    var isSignedIn: Bool = false
    var isLoading: Bool = false
    var isLoadingWork: [String: Bool] = [:]
    var errorMessage: String?
    var expandedCourseId: String?
    var signInError: String?

    var teachers: [String: [GCTeacher]] = [:]
    var students: [String: [GCStudent]] = [:]
    var allStudentSubmissions: [String: [GCStudentSubmission]] = [:]
    var topics: [String: [GCTopic]] = [:]
    var courseMaterials: [String: [GCCourseMaterial]] = [:]
    var studentPerformances: [StudentPerformance] = []
    var isLoadingStudents: Bool = false
    var selectedTeacherTab: TeacherTab = .overview
    var selectedCourseFilter: String? = nil
    var searchText: String = ""
    var userProfile: GCUserProfileResponse?
    var isSigningIn: Bool = false
    var lastSyncedAt: Date?
    var isSyncing: Bool = false
    var selectedCourseForDetail: GCCourse?

    enum ClassroomTab: String, CaseIterable {
        case upcoming = "Upcoming"
        case stream = "Stream"
        case courses = "Courses"
        case announcements = "News"
        case grades = "Grades"
    }

    enum TeacherTab: String, CaseIterable {
        case overview = "Overview"
        case struggling = "At Risk"
        case roster = "Students"
        case courses = "Courses"
        case announcements = "News"
    }

    private let service = GoogleClassroomService.shared

    init() {
        isSignedIn = service.isSignedIn
        userRole = service.savedRole
        userProfile = service.currentUserProfile
        tryRestorePreviousSignIn()
    }

    private func tryRestorePreviousSignIn() {
        guard !isSignedIn else { return }
        Task { @MainActor in
            do {
                try await service.restorePreviousSignIn()
                isSignedIn = service.isSignedIn
                userProfile = service.currentUserProfile
                if isSignedIn {
                    await loadInitialData()
                }
            } catch {
                isSignedIn = false
            }
        }
    }

    func signIn(as role: UserRole) {
        userRole = role
        service.saveRole(role)
        signInError = nil
        isSigningIn = true

        Task {
            defer { isSigningIn = false }

            do {
                try await service.signIn(as: role)
                isSignedIn = true
                userProfile = service.currentUserProfile
                await loadInitialData()
            } catch let error as GoogleClassroomError {
                if case .scopesDenied = error {
                    signInError = error.localizedDescription
                } else if case .missingClientId = error {
                    signInError = "Google Client ID not configured. Add it in project settings."
                } else if case .noPresentingViewController = error {
                    signInError = error.localizedDescription
                } else {
                    signInError = error.localizedDescription
                }
            } catch {
                let nsError = error as NSError
                if nsError.code == GIDSignInError.canceled.rawValue {
                    return
                }
                signInError = "Sign-in failed: \(error.localizedDescription)"
            }
        }
    }

    func signOut() {
        service.signOut()
        isSignedIn = false
        courses = []
        courseWork = [:]
        announcements = [:]
        submissions = [:]
        teachers = [:]
        students = [:]
        allStudentSubmissions = [:]
        studentPerformances = []
        topics = [:]
        courseMaterials = [:]
        expandedCourseId = nil
        userProfile = nil
        selectedCourseFilter = nil
        searchText = ""
        signInError = nil
        lastSyncedAt = nil
    }

    func loadInitialData() async {
        isSyncing = true
        defer {
            isSyncing = false
            lastSyncedAt = Date()
        }

        await loadCourses()

        await withTaskGroup(of: Void.self) { group in
            for course in courses {
                group.addTask { await self.loadCourseWork(for: course.id) }
                group.addTask { await self.loadAnnouncements(for: course.id) }
                group.addTask { await self.loadTeachers(for: course.id) }
                group.addTask { await self.loadTopics(for: course.id) }
                group.addTask { await self.loadCourseMaterials(for: course.id) }
            }
        }

        let notifService = TeacherPostNotificationService.shared
        notifService.checkForNewAnnouncements(announcements: announcements, courses: courses)
        notifService.checkForNewCourseWork(courseWork: courseWork, courses: courses)

        if userRole == .teacher {
            await loadTeacherData()
        } else {
            await loadStudentProfile()
            await loadAllSubmissionsParallel()
        }
    }

    func refreshIfNeeded() async {
        guard isSignedIn, !isLoading, !isSyncing else { return }
        if let last = lastSyncedAt, Date().timeIntervalSince(last) < 300 { return }
        await loadInitialData()
    }

    var lastSyncedLabel: String? {
        guard let lastSyncedAt else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastSyncedAt, relativeTo: Date())
    }

    func courseWorkForLinkedSubject(courseId: String) -> [GCCourseWork] {
        courseWork[courseId] ?? []
    }

    func announcementsForLinkedSubject(courseId: String) -> [GCAnnouncement] {
        announcements[courseId] ?? []
    }

    func upcomingWorkForCourse(_ courseId: String) -> [GCCourseWork] {
        let now = Date()
        return (courseWork[courseId] ?? []).filter { work in
            guard let due = work.dueAsDate, due > now else { return false }
            let sub = submissions[work.id]
            return sub == nil || !(sub?.isCompleted ?? false)
        }.sorted { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
    }

    func courseGradeAverage(for courseId: String) -> Double? {
        guard let work = courseWork[courseId] else { return nil }
        var totalGrade: Double = 0
        var totalMax: Double = 0
        for item in work {
            if let sub = submissions[item.id], let grade = sub.assignedGrade {
                totalGrade += grade
                totalMax += item.maxPoints ?? 100
            }
        }
        guard totalMax > 0 else { return nil }
        return (totalGrade / totalMax) * 100
    }

    func loadTeachers(for courseId: String) async {
        do {
            let courseTeachers = try await service.fetchTeachers(courseId: courseId)
            teachers[courseId] = courseTeachers
        } catch {
            teachers[courseId] = []
        }
    }

    func loadTopics(for courseId: String) async {
        do {
            let courseTopics = try await service.fetchTopics(courseId: courseId)
            topics[courseId] = courseTopics
        } catch {
            topics[courseId] = []
        }
    }

    func loadCourseMaterials(for courseId: String) async {
        do {
            let materials = try await service.fetchCourseMaterials(courseId: courseId)
            courseMaterials[courseId] = materials
        } catch {
            courseMaterials[courseId] = []
        }
    }

    func teacherName(for courseId: String) -> String? {
        guard let courseTeachers = teachers[courseId], let first = courseTeachers.first else { return nil }
        return first.profile?.name?.fullName ?? first.profile?.name?.givenName
    }

    func loadCourses() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            courses = try await service.fetchCourses()
        } catch {
            if case GoogleClassroomError.notSignedIn = error {
                isSignedIn = false
            } else if case GoogleClassroomError.sessionExpired = error {
                isSignedIn = false
                signInError = "Your session expired. Please sign in again."
            }
            errorMessage = error.localizedDescription
        }
    }

    func loadCourseWork(for courseId: String) async {
        isLoadingWork[courseId] = true
        defer { isLoadingWork[courseId] = false }

        do {
            let work = try await service.fetchCourseWork(courseId: courseId)
            courseWork[courseId] = work
        } catch {
            courseWork[courseId] = []
        }
    }

    func toggleCourse(_ courseId: String) {
        if expandedCourseId == courseId {
            expandedCourseId = nil
        } else {
            expandedCourseId = courseId
            if courseWork[courseId] == nil {
                Task { await loadCourseWork(for: courseId) }
            }
        }
    }

    func loadAnnouncements(for courseId: String) async {
        do {
            let items = try await service.fetchAnnouncements(courseId: courseId)
            announcements[courseId] = items
        } catch {
            announcements[courseId] = []
        }
    }

    func loadSubmission(courseId: String, courseWorkId: String) async {
        do {
            let subs = try await service.fetchStudentSubmissions(courseId: courseId, courseWorkId: courseWorkId)
            if let sub = subs.first {
                submissions[courseWorkId] = sub
            }
        } catch {}
    }

    func loadStudentProfile() async {
        if userProfile == nil {
            userProfile = service.currentUserProfile
        }
        if userProfile == nil {
            do {
                userProfile = try await service.fetchUserProfile()
            } catch {}
        }
    }

    func loadAllSubmissionsParallel() async {
        var pairs: [(courseId: String, workId: String)] = []
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                pairs.append((courseId: course.id, workId: item.id))
            }
        }

        await withTaskGroup(of: (String, GCStudentSubmission?).self) { group in
            for pair in pairs {
                group.addTask {
                    do {
                        let subs = try await self.service.fetchStudentSubmissions(courseId: pair.courseId, courseWorkId: pair.workId)
                        return (pair.workId, subs.first)
                    } catch {
                        return (pair.workId, nil)
                    }
                }
            }

            for await (workId, sub) in group {
                if let sub {
                    submissions[workId] = sub
                }
            }
        }
    }

    func loadTeacherData() async {
        isLoadingStudents = true
        defer { isLoadingStudents = false }

        if userProfile == nil {
            userProfile = service.currentUserProfile
        }
        if userProfile == nil {
            do { userProfile = try await service.fetchUserProfile() } catch {}
        }

        for course in courses {
            do {
                let courseStudents = try await service.fetchStudents(courseId: course.id)
                students[course.id] = courseStudents
            } catch {
                students[course.id] = []
            }

            guard let work = courseWork[course.id] else { continue }
            for item in work {
                do {
                    let subs = try await service.fetchAllStudentSubmissions(courseId: course.id, courseWorkId: item.id)
                    let key = "\(course.id)_\(item.id)"
                    allStudentSubmissions[key] = subs
                } catch {}
            }
        }

        buildStudentPerformances()
    }

    func buildStudentPerformances() {
        var performanceMap: [String: StudentPerformance] = [:]

        for course in courses {
            guard let courseStudents = students[course.id],
                  let work = courseWork[course.id] else { continue }

            for student in courseStudents {
                var totalAssignments = 0
                var submittedCount = 0
                var gradedCount = 0
                var totalGradePoints: Double = 0
                var totalMaxPoints: Double = 0
                var missingCount = 0
                var lateCount = 0

                for item in work {
                    let key = "\(course.id)_\(item.id)"
                    guard let subs = allStudentSubmissions[key] else { continue }

                    let studentSub = subs.first(where: { $0.userId == student.userId })
                    totalAssignments += 1

                    if let sub = studentSub {
                        if sub.isCompleted {
                            submittedCount += 1
                        }
                        if let grade = sub.assignedGrade {
                            gradedCount += 1
                            totalGradePoints += grade
                            totalMaxPoints += item.maxPoints ?? 100
                        }
                        if sub.late == true {
                            lateCount += 1
                        }
                        if sub.state == "NEW" || sub.state == "CREATED" {
                            if let due = item.dueAsDate, due < Date() {
                                missingCount += 1
                            }
                        }
                    } else {
                        if let due = item.dueAsDate, due < Date() {
                            missingCount += 1
                        }
                    }
                }

                let avgGrade: Double? = totalMaxPoints > 0 ? (totalGradePoints / totalMaxPoints) * 100 : nil

                let perf = StudentPerformance(
                    studentId: student.userId,
                    name: student.profile?.name?.fullName ?? student.profile?.name?.givenName ?? "Unknown",
                    email: student.profile?.emailAddress,
                    photoUrl: student.profile?.photoUrl,
                    courseName: course.name,
                    courseId: course.id,
                    totalAssignments: totalAssignments,
                    submittedCount: submittedCount,
                    gradedCount: gradedCount,
                    averageGrade: avgGrade,
                    missingCount: missingCount,
                    lateCount: lateCount
                )

                performanceMap[perf.id] = perf
            }
        }

        studentPerformances = Array(performanceMap.values)
    }

    var strugglingStudents: [StudentPerformance] {
        studentPerformances.filter { $0.isStruggling }
            .sorted { ($0.averageGrade ?? 0) < ($1.averageGrade ?? 0) }
    }

    var atRiskStudents: [StudentPerformance] {
        studentPerformances.filter { $0.atRisk }
            .sorted { ($0.averageGrade ?? 0) < ($1.averageGrade ?? 0) }
    }

    var filteredPerformances: [StudentPerformance] {
        var results = studentPerformances
        if let filter = selectedCourseFilter {
            results = results.filter { $0.courseId == filter }
        }
        if !searchText.isEmpty {
            results = results.filter {
                $0.name.localizedStandardContains(searchText) ||
                ($0.email?.localizedStandardContains(searchText) ?? false)
            }
        }
        return results.sorted { $0.name < $1.name }
    }

    var totalStudentCount: Int {
        var uniqueIds = Set<String>()
        for courseStudents in students.values {
            for student in courseStudents {
                uniqueIds.insert(student.userId)
            }
        }
        return uniqueIds.count
    }

    var allAnnouncements: [(course: GCCourse, announcement: GCAnnouncement)] {
        var result: [(course: GCCourse, announcement: GCAnnouncement)] = []
        for course in courses {
            guard let items = announcements[course.id] else { continue }
            for item in items {
                result.append((course: course, announcement: item))
            }
        }
        return result.sorted { a, b in
            let dateA = parseISO(a.announcement.creationTime)
            let dateB = parseISO(b.announcement.creationTime)
            return (dateA ?? .distantPast) > (dateB ?? .distantPast)
        }
    }

    var gradedWork: [(course: GCCourse, work: GCCourseWork, submission: GCStudentSubmission)] {
        var result: [(course: GCCourse, work: GCCourseWork, submission: GCStudentSubmission)] = []
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let sub = submissions[item.id] {
                    result.append((course: course, work: item, submission: sub))
                }
            }
        }
        return result
    }

    var totalAssignments: Int {
        courseWork.values.reduce(0) { $0 + $1.count }
    }

    var completedAssignments: Int {
        submissions.values.filter { $0.isCompleted }.count
    }

    var overallProgress: Double {
        guard totalAssignments > 0 else { return 0 }
        return Double(completedAssignments) / Double(totalAssignments)
    }

    func upcomingAssignments() -> [(course: GCCourse, work: GCCourseWork)] {
        var upcoming: [(course: GCCourse, work: GCCourseWork)] = []
        let now = Date()
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let dueDate = item.dueAsDate, dueDate > now {
                    let sub = submissions[item.id]
                    if sub == nil || !(sub?.isCompleted ?? false) {
                        upcoming.append((course: course, work: item))
                    }
                }
            }
        }
        return upcoming.sorted { ($0.work.dueAsDate ?? .distantFuture) < ($1.work.dueAsDate ?? .distantFuture) }
    }

    func nextDeadlineItem() -> (course: GCCourse, work: GCCourseWork)? {
        let now = Date()
        var closest: (course: GCCourse, work: GCCourseWork)?
        var closestDate: Date = .distantFuture
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let dueDate = item.dueAsDate, dueDate > now, dueDate < closestDate {
                    let sub = submissions[item.id]
                    if sub == nil || !(sub?.isCompleted ?? false) {
                        closest = (course: course, work: item)
                        closestDate = dueDate
                    }
                }
            }
        }
        return closest
    }

    func overdueAssignments() -> [(course: GCCourse, work: GCCourseWork)] {
        var overdue: [(course: GCCourse, work: GCCourseWork)] = []
        let now = Date()
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let dueDate = item.dueAsDate, dueDate < now {
                    let sub = submissions[item.id]
                    if sub == nil || !(sub?.isCompleted ?? false) {
                        overdue.append((course: course, work: item))
                    }
                }
            }
        }
        return overdue.sorted { ($0.work.dueAsDate ?? .distantPast) > ($1.work.dueAsDate ?? .distantPast) }
    }

    func dueTodayAssignments() -> [(course: GCCourse, work: GCCourseWork)] {
        var result: [(course: GCCourse, work: GCCourseWork)] = []
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let dueDate = item.dueAsDate, Calendar.current.isDateInToday(dueDate) {
                    result.append((course: course, work: item))
                }
            }
        }
        return result
    }

    var recentAnnouncements: [(course: GCCourse, announcement: GCAnnouncement)] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
        var result: [(course: GCCourse, announcement: GCAnnouncement)] = []
        for course in courses {
            guard let items = announcements[course.id] else { continue }
            for item in items {
                if let date = parseISO(item.creationTime), date > cutoff {
                    result.append((course: course, announcement: item))
                }
            }
        }
        return result
    }

    var weeklyDeadlineTimeline: [GCWeekDay] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        return (0..<7).map { offset in
            let date = cal.date(byAdding: .day, value: offset, to: today)!
            let dayWork = upcomingAssignments().filter { item in
                guard let due = item.work.dueAsDate else { return false }
                return cal.isDate(due, inSameDayAs: date)
            }
            return GCWeekDay(date: date, assignments: dayWork.map { $0.work }, courseNames: dayWork.map { $0.course.name })
        }
    }

    var thisWeekAssignmentCount: Int {
        let now = Date()
        let weekEnd = Calendar.current.date(byAdding: .day, value: 7, to: now) ?? now
        return upcomingAssignments().filter {
            guard let due = $0.work.dueAsDate else { return false }
            return due >= now && due <= weekEnd
        }.count
    }

    var focusNowItem: (work: GCCourseWork, courseName: String, reason: String, urgencyLevel: Int)? {
        let overdue = overdueAssignments()
        if let first = overdue.first {
            return (work: first.work, courseName: first.course.name, reason: "Overdue \u{2014} submit ASAP", urgencyLevel: 3)
        }
        let cal = Calendar.current
        let dueTodayItems = upcomingAssignments().filter {
            guard let due = $0.work.dueAsDate else { return false }
            return cal.isDateInToday(due)
        }
        if let first = dueTodayItems.first {
            return (work: first.work, courseName: first.course.name, reason: "Due today", urgencyLevel: 2)
        }
        let dueSoonItems = upcomingAssignments().filter {
            guard let due = $0.work.dueAsDate else { return false }
            let hours = cal.dateComponents([.hour], from: Date(), to: due).hour ?? 0
            return hours <= 48
        }
        if let first = dueSoonItems.first {
            return (work: first.work, courseName: first.course.name, reason: "Due within 48 hours", urgencyLevel: 1)
        }
        return nil
    }

    var workloadScore: GCWorkloadLevel {
        let overdue = overdueAssignments().count
        let dueToday = dueTodayAssignments().count
        let thisWeek = thisWeekAssignmentCount

        let score = overdue * 4 + dueToday * 3 + thisWeek
        if score >= 10 { return .heavy }
        if score >= 5 { return .moderate }
        if score >= 1 { return .light }
        return .clear
    }

    enum GCWorkloadLevel: String {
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

        var tip: String {
            switch self {
            case .clear: return "You're all caught up! Review past material or get ahead."
            case .light: return "A few items on your plate. Steady pace will keep you on track."
            case .moderate: return "Several deadlines coming up. Prioritize and stay focused."
            case .heavy: return "Heavy workload! Tackle overdue items first, then today's tasks."
            }
        }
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

    var courseGradeSummaries: [GCCourseGradeSummary] {
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        return courses.compactMap { course in
            guard let avg = courseGradeAverage(for: course.id) else { return nil }
            let workCount = courseWork[course.id]?.count ?? 0
            let gradedCount = courseWork[course.id]?.filter { submissions[$0.id]?.assignedGrade != nil }.count ?? 0
            let hash = abs(course.id.hashValue)
            let color = courseColors[hash % courseColors.count]
            return GCCourseGradeSummary(
                courseId: course.id,
                name: course.name,
                average: avg,
                gradedCount: gradedCount,
                totalCount: workCount,
                letter: gradeLetter(for: avg),
                color: color
            )
        }.sorted { $0.average > $1.average }
    }

    var overallGradeAverage: Double? {
        var totalGrade: Double = 0
        var totalMax: Double = 0
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                if let sub = submissions[item.id], let grade = sub.assignedGrade {
                    totalGrade += grade
                    totalMax += item.maxPoints ?? 100
                }
            }
        }
        guard totalMax > 0 else { return nil }
        return (totalGrade / totalMax) * 100
    }

    var isSubmitting: Bool = false
    var submissionError: String?
    var submissionSuccess: Bool = false

    var classmates: [String: [GCStudent]] = [:]
    var isLoadingClassmates: [String: Bool] = [:]
    var courseSearchText: String = ""

    var filteredCourses: [GCCourse] {
        guard !courseSearchText.isEmpty else { return courses }
        return courses.filter {
            $0.name.localizedStandardContains(courseSearchText) ||
            ($0.section ?? "").localizedStandardContains(courseSearchText) ||
            ($0.room ?? "").localizedStandardContains(courseSearchText)
        }
    }

    var courseAverages: [CourseAverage] {
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        var results: [CourseAverage] = []
        for course in courses {
            guard let work = courseWork[course.id], !work.isEmpty else { continue }
            var totalGrade: Double = 0
            var totalMax: Double = 0
            var hasGrades = false
            for item in work {
                let key = "\(course.id)_\(item.id)"
                guard let subs = allStudentSubmissions[key] else { continue }
                for sub in subs {
                    if let grade = sub.assignedGrade {
                        totalGrade += grade
                        totalMax += item.maxPoints ?? 100
                        hasGrades = true
                    }
                }
            }
            guard hasGrades, totalMax > 0 else { continue }
            let avg = (totalGrade / totalMax) * 100
            let hash = abs(course.id.hashValue)
            let color = courseColors[hash % courseColors.count]
            results.append(CourseAverage(courseId: course.id, name: course.name, average: avg, color: color))
        }
        return results.sorted { $0.average > $1.average }
    }

    func addAttachmentAndTurnIn(courseId: String, courseWorkId: String, submissionId: String, linkURL: String, linkTitle: String?) async {
        isSubmitting = true
        submissionError = nil
        submissionSuccess = false
        defer { isSubmitting = false }

        do {
            if !linkURL.isEmpty {
                _ = try await service.addLinkAttachment(
                    courseId: courseId,
                    courseWorkId: courseWorkId,
                    submissionId: submissionId,
                    url: linkURL,
                    title: linkTitle
                )
            }
            try await service.turnInSubmission(
                courseId: courseId,
                courseWorkId: courseWorkId,
                submissionId: submissionId
            )
            submissionSuccess = true
            await loadSubmission(courseId: courseId, courseWorkId: courseWorkId)
        } catch {
            submissionError = error.localizedDescription
        }
    }

    func turnInOnly(courseId: String, courseWorkId: String, submissionId: String) async {
        isSubmitting = true
        submissionError = nil
        submissionSuccess = false
        defer { isSubmitting = false }

        do {
            try await service.turnInSubmission(
                courseId: courseId,
                courseWorkId: courseWorkId,
                submissionId: submissionId
            )
            submissionSuccess = true
            await loadSubmission(courseId: courseId, courseWorkId: courseWorkId)
        } catch {
            submissionError = error.localizedDescription
        }
    }

    func reclaimSubmission(courseId: String, courseWorkId: String, submissionId: String) async {
        isSubmitting = true
        submissionError = nil
        defer { isSubmitting = false }

        do {
            try await service.reclaimSubmission(
                courseId: courseId,
                courseWorkId: courseWorkId,
                submissionId: submissionId
            )
            await loadSubmission(courseId: courseId, courseWorkId: courseWorkId)
        } catch {
            submissionError = error.localizedDescription
        }
    }

    func addAttachmentOnly(courseId: String, courseWorkId: String, submissionId: String, linkURL: String, linkTitle: String?) async {
        isSubmitting = true
        submissionError = nil
        defer { isSubmitting = false }

        do {
            _ = try await service.addLinkAttachment(
                courseId: courseId,
                courseWorkId: courseWorkId,
                submissionId: submissionId,
                url: linkURL,
                title: linkTitle
            )
            await loadSubmission(courseId: courseId, courseWorkId: courseWorkId)
        } catch {
            submissionError = error.localizedDescription
        }
    }

    func loadClassmates(for courseId: String) async {
        isLoadingClassmates[courseId] = true
        defer { isLoadingClassmates[courseId] = false }
        do {
            let mates = try await service.fetchClassmates(courseId: courseId)
            classmates[courseId] = mates
        } catch {
            classmates[courseId] = []
        }
    }

    var activityStream: [GCActivityItem] {
        var items: [GCActivityItem] = []

        for course in courses {
            if let work = courseWork[course.id] {
                for item in work {
                    let date = parseISO(item.creationTime)
                    let sub = submissions[item.id]
                    if let grade = sub?.assignedGrade, sub?.state == "RETURNED" {
                        items.append(GCActivityItem(
                            id: "grade_\(item.id)",
                            type: .gradeReturned,
                            title: "Grade: \(Int(grade))/\(Int(item.maxPoints ?? 100))",
                            subtitle: item.title,
                            courseName: course.name,
                            courseId: course.id,
                            date: parseISO(item.updateTime) ?? date,
                            icon: "checkmark.seal.fill",
                            color: "green",
                            alternateLink: item.alternateLink
                        ))
                    }
                    items.append(GCActivityItem(
                        id: "work_\(item.id)",
                        type: .assignment,
                        title: item.title,
                        subtitle: item.workType == "ASSIGNMENT" ? "Assignment" : item.workType == "SHORT_ANSWER_QUESTION" ? "Question" : "Coursework",
                        courseName: course.name,
                        courseId: course.id,
                        date: date,
                        icon: "doc.text.fill",
                        color: "blue",
                        alternateLink: item.alternateLink
                    ))
                }
            }

            if let anns = announcements[course.id] {
                for ann in anns {
                    items.append(GCActivityItem(
                        id: "ann_\(ann.id)",
                        type: .announcement,
                        title: String(ann.text.prefix(120)),
                        subtitle: nil,
                        courseName: course.name,
                        courseId: course.id,
                        date: parseISO(ann.creationTime),
                        icon: "megaphone.fill",
                        color: "purple",
                        alternateLink: ann.alternateLink
                    ))
                }
            }

            if let mats = courseMaterials[course.id] {
                for mat in mats {
                    items.append(GCActivityItem(
                        id: "mat_\(mat.id)",
                        type: .material,
                        title: mat.title ?? "Material",
                        subtitle: mat.description,
                        courseName: course.name,
                        courseId: course.id,
                        date: parseISO(mat.creationTime),
                        icon: "folder.fill",
                        color: "orange",
                        alternateLink: mat.alternateLink
                    ))
                }
            }
        }

        return items.sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
    }

    var estimatedGPA: Double? {
        let summaries = courseGradeSummaries
        guard !summaries.isEmpty else { return nil }
        let totalPoints = summaries.reduce(0.0) { $0 + gpaPoints(for: $1.average) }
        return totalPoints / Double(summaries.count)
    }

    func gpaPoints(for percentage: Double) -> Double {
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

    func estimatedStudyTime(for work: GCCourseWork) -> String {
        let baseMinutes: Int
        switch work.workType {
        case "ASSIGNMENT": baseMinutes = 45
        case "SHORT_ANSWER_QUESTION": baseMinutes = 15
        case "MULTIPLE_CHOICE_QUESTION": baseMinutes = 10
        default: baseMinutes = 30
        }
        let pointsMultiplier = min(2.0, (work.maxPoints ?? 50) / 50.0)
        let minutes = Int(Double(baseMinutes) * pointsMultiplier)
        if minutes >= 60 {
            let hours = minutes / 60
            let remaining = minutes % 60
            return remaining > 0 ? "\(hours)h \(remaining)m" : "\(hours)h"
        }
        return "\(minutes)m"
    }

    var missingWorkPriority: [(course: GCCourse, work: GCCourseWork, daysOverdue: Int)] {
        var result: [(course: GCCourse, work: GCCourseWork, daysOverdue: Int)] = []
        let now = Date()
        for course in courses {
            guard let work = courseWork[course.id] else { continue }
            for item in work {
                guard let due = item.dueAsDate, due < now else { continue }
                let sub = submissions[item.id]
                guard sub == nil || !(sub?.isCompleted ?? false) else { continue }
                let days = max(1, Calendar.current.dateComponents([.day], from: due, to: now).day ?? 1)
                result.append((course: course, work: item, daysOverdue: days))
            }
        }
        return result.sorted { $0.daysOverdue > $1.daysOverdue }
    }

    var totalStudyTimeThisWeek: String {
        let upcoming = upcomingAssignments()
        let weekEnd = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
        let thisWeekWork = upcoming.filter {
            guard let due = $0.work.dueAsDate else { return false }
            return due <= weekEnd
        }
        var totalMinutes = 0
        for item in thisWeekWork {
            let base: Int
            switch item.work.workType {
            case "ASSIGNMENT": base = 45
            case "SHORT_ANSWER_QUESTION": base = 15
            case "MULTIPLE_CHOICE_QUESTION": base = 10
            default: base = 30
            }
            let mult = min(2.0, (item.work.maxPoints ?? 50) / 50.0)
            totalMinutes += Int(Double(base) * mult)
        }
        if totalMinutes >= 60 {
            let hours = totalMinutes / 60
            let remaining = totalMinutes % 60
            return remaining > 0 ? "~\(hours)h \(remaining)m" : "~\(hours)h"
        }
        return "~\(totalMinutes)m"
    }

    var courseCompletionRanking: [(course: GCCourse, completionRate: Double)] {
        courses.compactMap { course in
            guard let work = courseWork[course.id], !work.isEmpty else { return nil }
            let completed = work.filter { submissions[$0.id]?.isCompleted == true }.count
            return (course: course, completionRate: Double(completed) / Double(work.count))
        }.sorted { $0.completionRate > $1.completionRate }
    }

    private func parseISO(_ string: String?) -> Date? {
        guard let string else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: string) ?? ISO8601DateFormatter().date(from: string)
    }
}

struct CourseAverage {
    let courseId: String
    let name: String
    let average: Double
    let color: Color
}

struct GCCourseGradeSummary: Identifiable {
    let courseId: String
    let name: String
    let average: Double
    let gradedCount: Int
    let totalCount: Int
    let letter: String
    let color: Color

    var id: String { courseId }
}

struct GCWeekDay {
    let date: Date
    let assignments: [GCCourseWork]
    let courseNames: [String]

    var dayLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInTomorrow(date) { return "Tmrw" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
}
