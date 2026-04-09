import Foundation
import GoogleSignIn

class GoogleClassroomService {
    static let shared = GoogleClassroomService()

    private let googleClientId: String = Config.EXPO_PUBLIC_GOOGLE_CLIENT_ID
    private let classroomBaseURL = "https://classroom.googleapis.com/v1"
    private let database = DatabaseService.shared
    private let userRoleKey = "gc_user_role"

    private let studentScopes = [
        "https://www.googleapis.com/auth/classroom.courses.readonly",
        "https://www.googleapis.com/auth/classroom.coursework.me.readonly",
        "https://www.googleapis.com/auth/classroom.student-submissions.me.readonly",
        "https://www.googleapis.com/auth/classroom.announcements.readonly",
        "https://www.googleapis.com/auth/classroom.coursework.me",
        "https://www.googleapis.com/auth/classroom.student-submissions.me"
    ]

    private let teacherScopes = [
        "https://www.googleapis.com/auth/classroom.courses.readonly",
        "https://www.googleapis.com/auth/classroom.coursework.students.readonly",
        "https://www.googleapis.com/auth/classroom.student-submissions.students.readonly",
        "https://www.googleapis.com/auth/classroom.rosters.readonly",
        "https://www.googleapis.com/auth/classroom.profile.emails",
        "https://www.googleapis.com/auth/classroom.profile.photos",
        "https://www.googleapis.com/auth/classroom.announcements.readonly"
    ]

    init() {
        if !googleClientId.isEmpty {
            GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: googleClientId)
        }
    }

    var isSignedIn: Bool {
        guard let user = GIDSignIn.sharedInstance.currentUser else { return false }
        let requiredScope = "https://www.googleapis.com/auth/classroom.courses.readonly"
        return user.grantedScopes?.contains(requiredScope) == true
    }

    var savedRole: UserRole {
        let raw = database.getString(forKey: userRoleKey) ?? "Student"
        return UserRole(rawValue: raw) ?? .student
    }

    var currentUserProfile: GCUserProfileResponse? {
        guard let user = GIDSignIn.sharedInstance.currentUser,
              let profile = user.profile else { return nil }
        return GCUserProfileResponse(
            id: user.userID ?? "",
            name: GCName(
                givenName: profile.givenName,
                familyName: profile.familyName,
                fullName: profile.name
            ),
            emailAddress: profile.email,
            photoUrl: profile.imageURL(withDimension: 120)?.absoluteString
        )
    }

    func saveRole(_ role: UserRole) {
        database.setString(role.rawValue, forKey: userRoleKey)
    }

    func signIn(as role: UserRole) async throws {
        guard !googleClientId.isEmpty else {
            throw GoogleClassroomError.missingClientId
        }

        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: googleClientId)

        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootVC = scene.windows.first?.rootViewController else {
            throw GoogleClassroomError.noPresentingViewController
        }

        let scopes = role == .teacher ? teacherScopes : studentScopes

        let result = try await GIDSignIn.sharedInstance.signIn(
            withPresenting: rootVC,
            hint: nil,
            additionalScopes: scopes
        )

        let grantedScopes = result.user.grantedScopes ?? []
        let hasClassroom = grantedScopes.contains("https://www.googleapis.com/auth/classroom.courses.readonly")

        if !hasClassroom {
            _ = try await result.user.addScopes(scopes, presenting: rootVC)
            let updatedScopes = GIDSignIn.sharedInstance.currentUser?.grantedScopes ?? []
            guard updatedScopes.contains("https://www.googleapis.com/auth/classroom.courses.readonly") else {
                throw GoogleClassroomError.scopesDenied
            }
        }

        saveRole(role)
    }

    func restorePreviousSignIn() async throws {
        let user = try await GIDSignIn.sharedInstance.restorePreviousSignIn()
        let hasClassroom = user.grantedScopes?.contains("https://www.googleapis.com/auth/classroom.courses.readonly") == true
        guard hasClassroom else {
            throw GoogleClassroomError.scopesDenied
        }
    }

    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        database.removeValue(forKey: userRoleKey)
    }

    private func getValidAccessToken() async throws -> String {
        guard let user = GIDSignIn.sharedInstance.currentUser else {
            throw GoogleClassroomError.notSignedIn
        }

        try await user.refreshTokensIfNeeded()

        guard let token = user.accessToken.tokenString as String?, !token.isEmpty else {
            throw GoogleClassroomError.notSignedIn
        }

        return token
    }

    private func authenticatedRequest(url: String) async throws -> (Data, HTTPURLResponse) {
        let token = try await getValidAccessToken()

        guard let requestURL = URL(string: url) else {
            throw GoogleClassroomError.apiFailed
        }

        var request = URLRequest(url: requestURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleClassroomError.apiFailed
        }

        if httpResponse.statusCode == 401 {
            guard let user = GIDSignIn.sharedInstance.currentUser else {
                throw GoogleClassroomError.sessionExpired
            }
            try await user.refreshTokensIfNeeded()
            guard let newToken = user.accessToken.tokenString as String? else {
                throw GoogleClassroomError.sessionExpired
            }
            request.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
            let (retryData, retryResponse) = try await URLSession.shared.data(for: request)
            guard let retryHttp = retryResponse as? HTTPURLResponse else {
                throw GoogleClassroomError.apiFailed
            }
            return (retryData, retryHttp)
        }

        return (data, httpResponse)
    }

    func fetchCourses() async throws -> [GCCourse] {
        var allCourses: [GCCourse] = []
        var pageToken: String? = nil

        repeat {
            var urlString = "\(classroomBaseURL)/courses?courseStates=ACTIVE&pageSize=30"
            if let pageToken {
                urlString += "&pageToken=\(pageToken)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else {
                throw GoogleClassroomError.apiFailed
            }

            let coursesResponse = try JSONDecoder().decode(GCCoursesResponse.self, from: data)
            if let courses = coursesResponse.courses {
                allCourses.append(contentsOf: courses)
            }
            pageToken = coursesResponse.nextPageToken
        } while pageToken != nil

        return allCourses
    }

    func fetchCourseWork(courseId: String) async throws -> [GCCourseWork] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork?pageSize=30&orderBy=dueDate%20asc"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let workResponse = try JSONDecoder().decode(GCCourseWorkResponse.self, from: data)
        return workResponse.courseWork ?? []
    }

    func fetchAnnouncements(courseId: String) async throws -> [GCAnnouncement] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/announcements?pageSize=10&orderBy=updateTime%20desc"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let announcementResponse = try JSONDecoder().decode(GCAnnouncementsResponse.self, from: data)
        return announcementResponse.announcements ?? []
    }

    func fetchStudentSubmissions(courseId: String, courseWorkId: String) async throws -> [GCStudentSubmission] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions?pageSize=5"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let submissionResponse = try JSONDecoder().decode(GCSubmissionsResponse.self, from: data)
        return submissionResponse.studentSubmissions ?? []
    }

    func fetchStudents(courseId: String) async throws -> [GCStudent] {
        var allStudents: [GCStudent] = []
        var pageToken: String? = nil

        repeat {
            var urlString = "\(classroomBaseURL)/courses/\(courseId)/students?pageSize=30"
            if let pageToken {
                urlString += "&pageToken=\(pageToken)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else { return [] }

            let studentsResponse = try JSONDecoder().decode(GCStudentsResponse.self, from: data)
            if let students = studentsResponse.students {
                allStudents.append(contentsOf: students)
            }
            pageToken = studentsResponse.nextPageToken
        } while pageToken != nil

        return allStudents
    }

    func fetchAllStudentSubmissions(courseId: String, courseWorkId: String) async throws -> [GCStudentSubmission] {
        var allSubmissions: [GCStudentSubmission] = []
        var pageToken: String? = nil

        repeat {
            var urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions?pageSize=30"
            if let pageToken {
                urlString += "&pageToken=\(pageToken)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else { return allSubmissions }

            let submissionResponse = try JSONDecoder().decode(GCSubmissionsResponse.self, from: data)
            if let subs = submissionResponse.studentSubmissions {
                allSubmissions.append(contentsOf: subs)
            }
            pageToken = submissionResponse.nextPageToken
        } while pageToken != nil

        return allSubmissions
    }

    func fetchTeachers(courseId: String) async throws -> [GCTeacher] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/teachers?pageSize=10"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let response = try JSONDecoder().decode(GCTeachersResponse.self, from: data)
        return response.teachers ?? []
    }

    func fetchTopics(courseId: String) async throws -> [GCTopic] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/topics?pageSize=30"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let response = try JSONDecoder().decode(GCTopicsResponse.self, from: data)
        return response.topic ?? []
    }

    func fetchCourseMaterials(courseId: String) async throws -> [GCCourseMaterial] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWorkMaterials?pageSize=30&orderBy=updateTime%20desc"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else { return [] }
        let response = try JSONDecoder().decode(GCCourseMaterialsResponse.self, from: data)
        return response.courseWorkMaterial ?? []
    }

    func fetchClassmates(courseId: String) async throws -> [GCStudent] {
        var allStudents: [GCStudent] = []
        var pageToken: String? = nil

        repeat {
            var urlString = "\(classroomBaseURL)/courses/\(courseId)/students?pageSize=30"
            if let pageToken {
                urlString += "&pageToken=\(pageToken)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else { return [] }

            let studentsResponse = try JSONDecoder().decode(GCStudentsResponse.self, from: data)
            if let students = studentsResponse.students {
                allStudents.append(contentsOf: students)
            }
            pageToken = studentsResponse.nextPageToken
        } while pageToken != nil

        let currentUserId = GIDSignIn.sharedInstance.currentUser?.userID
        return allStudents.filter { $0.userId != currentUserId }
    }

    func fetchUserProfile() async throws -> GCUserProfileResponse {
        let (data, httpResponse) = try await authenticatedRequest(url: "https://classroom.googleapis.com/v1/userProfiles/me")
        guard httpResponse.statusCode == 200 else {
            throw GoogleClassroomError.apiFailed
        }
        return try JSONDecoder().decode(GCUserProfileResponse.self, from: data)
    }

    func addLinkAttachment(courseId: String, courseWorkId: String, submissionId: String, url: String, title: String?) async throws -> GCStudentSubmission {
        let token = try await getValidAccessToken()
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions/\(submissionId):modifyAttachments"
        guard let requestURL = URL(string: urlString) else { throw GoogleClassroomError.apiFailed }

        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        var linkObj: [String: Any] = ["url": url]
        if let title, !title.isEmpty { linkObj["title"] = title }
        let body: [String: Any] = ["addAttachments": [["link": linkObj]]]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GoogleClassroomError.submissionFailed
        }
        return try JSONDecoder().decode(GCStudentSubmission.self, from: data)
    }

    func turnInSubmission(courseId: String, courseWorkId: String, submissionId: String) async throws {
        let token = try await getValidAccessToken()
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions/\(submissionId):turnIn"
        guard let requestURL = URL(string: urlString) else { throw GoogleClassroomError.apiFailed }

        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)
        request.timeoutInterval = 30

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GoogleClassroomError.submissionFailed
        }
    }

    func reclaimSubmission(courseId: String, courseWorkId: String, submissionId: String) async throws {
        let token = try await getValidAccessToken()
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions/\(submissionId):reclaim"
        guard let requestURL = URL(string: urlString) else { throw GoogleClassroomError.apiFailed }

        var request = URLRequest(url: requestURL)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("{}".utf8)
        request.timeoutInterval = 30

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw GoogleClassroomError.submissionFailed
        }
    }
}

nonisolated enum GoogleClassroomError: Error, LocalizedError, Sendable {
    case notSignedIn
    case tokenExchangeFailed
    case tokenRefreshFailed
    case sessionExpired
    case apiFailed
    case missingClientId
    case scopesDenied
    case noPresentingViewController
    case oauthError(String)
    case submissionFailed

    nonisolated var errorDescription: String? {
        switch self {
        case .notSignedIn: return "Not signed in to Google Classroom"
        case .tokenExchangeFailed: return "Failed to authenticate with Google. Please try again."
        case .tokenRefreshFailed: return "Session expired. Please sign in again."
        case .sessionExpired: return "Your session has expired. Please sign in again."
        case .apiFailed: return "Failed to fetch data from Google Classroom"
        case .missingClientId: return "Google Client ID not configured"
        case .scopesDenied: return "Google Classroom permissions were not granted. Please try again and allow access."
        case .noPresentingViewController: return "Unable to present sign-in. Please try again."
        case .oauthError(let msg): return msg
        case .submissionFailed: return "Failed to submit homework. Please try again."
        }
    }
}
