import Foundation
import AuthenticationServices

class GoogleClassroomService: NSObject {
    static let shared = GoogleClassroomService()

    private let googleClientId: String = Config.EXPO_PUBLIC_GOOGLE_CLIENT_ID

    private let classroomBaseURL = "https://classroom.googleapis.com/v1"
    private let tokenURL = "https://oauth2.googleapis.com/token"
    private let authURL = "https://accounts.google.com/o/oauth2/v2/auth"
    private let keychain = KeychainService.shared

    private let studentScopes = [
        "https://www.googleapis.com/auth/classroom.courses.readonly",
        "https://www.googleapis.com/auth/classroom.coursework.me.readonly",
        "https://www.googleapis.com/auth/classroom.student-submissions.me.readonly",
        "https://www.googleapis.com/auth/classroom.announcements.readonly",
        "https://www.googleapis.com/auth/userinfo.profile",
        "https://www.googleapis.com/auth/userinfo.email"
    ]

    private let teacherScopes = [
        "https://www.googleapis.com/auth/classroom.courses.readonly",
        "https://www.googleapis.com/auth/classroom.coursework.students.readonly",
        "https://www.googleapis.com/auth/classroom.student-submissions.students.readonly",
        "https://www.googleapis.com/auth/classroom.rosters.readonly",
        "https://www.googleapis.com/auth/classroom.profile.emails",
        "https://www.googleapis.com/auth/classroom.profile.photos",
        "https://www.googleapis.com/auth/classroom.announcements.readonly",
        "https://www.googleapis.com/auth/userinfo.profile",
        "https://www.googleapis.com/auth/userinfo.email"
    ]

    private let accessTokenKey = "gc_access_token"
    private let refreshTokenKey = "gc_refresh_token"
    private let tokenExpiryKey = "gc_token_expiry"
    private let userRoleKey = "gc_user_role"
    private let userProfileKey = "gc_user_profile"

    private var cachedToken: String?
    private var tokenExpiry: Date?
    private var isRefreshing = false
    private let database = DatabaseService.shared

    override init() {
        super.init()
        cachedToken = keychain.loadString(for: accessTokenKey)
        let expiryTimestamp = database.getDouble(forKey: tokenExpiryKey)
        if expiryTimestamp > 0 {
            tokenExpiry = Date(timeIntervalSince1970: expiryTimestamp)
        }
    }

    var isSignedIn: Bool {
        let token = keychain.loadString(for: accessTokenKey)
        return token != nil && !token!.isEmpty
    }

    var savedRole: UserRole {
        let raw = database.getString(forKey: userRoleKey) ?? "Student"
        return UserRole(rawValue: raw) ?? .student
    }

    var savedUserProfile: GCUserProfileResponse? {
        keychain.loadCodable(for: userProfileKey, as: GCUserProfileResponse.self)
    }

    func buildAuthURL(role: UserRole) -> URL? {
        let clientId = googleClientId
        guard !clientId.isEmpty else { return nil }

        let reversedClientId = clientId.components(separatedBy: ".").reversed().joined(separator: ".")
        let redirectURI = "\(reversedClientId):/oauth2callback"
        let scopes = role == .teacher ? teacherScopes : studentScopes
        let scopeString = scopes.joined(separator: " ")

        var components = URLComponents(string: authURL)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopeString),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
            URLQueryItem(name: "include_granted_scopes", value: "true")
        ]
        return components?.url
    }

    var callbackURLScheme: String {
        let clientId = googleClientId
        let reversedClientId = clientId.components(separatedBy: ".").reversed().joined(separator: ".")
        return reversedClientId
    }

    func saveRole(_ role: UserRole) {
        database.setString(role.rawValue, forKey: userRoleKey)
    }

    func exchangeCodeForToken(code: String) async throws -> GCTokenResponse {
        let clientId = googleClientId
        let reversedClientId = clientId.components(separatedBy: ".").reversed().joined(separator: ".")
        let redirectURI = "\(reversedClientId):/oauth2callback"

        var request = URLRequest(url: URL(string: tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let bodyParams = [
            "code=\(code)",
            "client_id=\(clientId)",
            "redirect_uri=\(redirectURI)",
            "grant_type=authorization_code"
        ].joined(separator: "&")
        request.httpBody = Data(bodyParams.utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleClassroomError.tokenExchangeFailed
        }

        guard httpResponse.statusCode == 200 else {
            if let errorBody = try? JSONDecoder().decode(GCOAuthError.self, from: data) {
                throw GoogleClassroomError.oauthError(errorBody.error_description ?? errorBody.error)
            }
            throw GoogleClassroomError.tokenExchangeFailed
        }

        let tokenResponse = try JSONDecoder().decode(GCTokenResponse.self, from: data)
        saveTokens(tokenResponse)
        return tokenResponse
    }

    func saveTokens(_ response: GCTokenResponse) {
        try? keychain.saveString(response.access_token, for: accessTokenKey)
        cachedToken = response.access_token
        if let refreshToken = response.refresh_token {
            try? keychain.saveString(refreshToken, for: refreshTokenKey)
        }
        let expiry = Date().addingTimeInterval(TimeInterval(response.expires_in - 60))
        tokenExpiry = expiry
        database.setDouble(expiry.timeIntervalSince1970, forKey: tokenExpiryKey)
    }

    func saveProfile(_ profile: GCUserProfileResponse) {
        try? keychain.saveCodable(profile, for: userProfileKey)
    }

    func refreshAccessToken() async throws {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        guard let refreshToken = keychain.loadString(for: refreshTokenKey) else {
            throw GoogleClassroomError.notSignedIn
        }

        let clientId = googleClientId
        var request = URLRequest(url: URL(string: tokenURL)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let bodyParams = [
            "refresh_token=\(refreshToken)",
            "client_id=\(clientId)",
            "grant_type=refresh_token"
        ].joined(separator: "&")
        request.httpBody = Data(bodyParams.utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleClassroomError.tokenRefreshFailed
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 400 || httpResponse.statusCode == 401 {
                signOut()
                throw GoogleClassroomError.sessionExpired
            }
            throw GoogleClassroomError.tokenRefreshFailed
        }

        let tokenResponse = try JSONDecoder().decode(GCTokenResponse.self, from: data)
        saveTokens(tokenResponse)
    }

    private func getValidAccessToken() async throws -> String {
        if let expiry = tokenExpiry, expiry < Date() {
            try await refreshAccessToken()
        }

        if let token = cachedToken, !token.isEmpty {
            return token
        }

        guard let token = keychain.loadString(for: accessTokenKey), !token.isEmpty else {
            throw GoogleClassroomError.notSignedIn
        }
        cachedToken = token
        return token
    }

    private func authenticatedRequest(url: String) async throws -> (Data, HTTPURLResponse) {
        let token = try await getValidAccessToken()

        var request = URLRequest(url: URL(string: url)!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw GoogleClassroomError.apiFailed
        }

        if httpResponse.statusCode == 401 {
            try await refreshAccessToken()
            let newToken = try await getValidAccessToken()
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
        guard httpResponse.statusCode == 200 else {
            return []
        }

        let workResponse = try JSONDecoder().decode(GCCourseWorkResponse.self, from: data)
        return workResponse.courseWork ?? []
    }

    func fetchAnnouncements(courseId: String) async throws -> [GCAnnouncement] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/announcements?pageSize=10&orderBy=updateTime%20desc"

        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        let announcementResponse = try JSONDecoder().decode(GCAnnouncementsResponse.self, from: data)
        return announcementResponse.announcements ?? []
    }

    func fetchStudentSubmissions(courseId: String, courseWorkId: String) async throws -> [GCStudentSubmission] {
        let urlString = "\(classroomBaseURL)/courses/\(courseId)/courseWork/\(courseWorkId)/studentSubmissions?pageSize=5"

        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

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
            guard httpResponse.statusCode == 200 else {
                return []
            }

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
            guard httpResponse.statusCode == 200 else {
                return allSubmissions
            }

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

    func fetchUserProfile() async throws -> GCUserProfileResponse {
        let (data, httpResponse) = try await authenticatedRequest(url: "https://classroom.googleapis.com/v1/userProfiles/me")
        guard httpResponse.statusCode == 200 else {
            throw GoogleClassroomError.apiFailed
        }

        let profile = try JSONDecoder().decode(GCUserProfileResponse.self, from: data)
        saveProfile(profile)
        return profile
    }

    func signOut() {
        keychain.delete(accessTokenKey)
        keychain.delete(refreshTokenKey)
        keychain.delete(userProfileKey)
        cachedToken = nil
        tokenExpiry = nil
        database.removeValue(forKey: tokenExpiryKey)
        database.removeValue(forKey: userRoleKey)
    }
}

nonisolated struct GCOAuthError: Codable, Sendable {
    let error: String
    let error_description: String?
}

nonisolated enum GoogleClassroomError: Error, LocalizedError {
    case notSignedIn
    case tokenExchangeFailed
    case tokenRefreshFailed
    case sessionExpired
    case apiFailed
    case missingClientId
    case oauthError(String)

    var errorDescription: String? {
        switch self {
        case .notSignedIn: return "Not signed in to Google Classroom"
        case .tokenExchangeFailed: return "Failed to authenticate with Google. Please try again."
        case .tokenRefreshFailed: return "Session expired. Please sign in again."
        case .sessionExpired: return "Your session has expired. Please sign in again."
        case .apiFailed: return "Failed to fetch data from Google Classroom"
        case .missingClientId: return "Google Client ID not configured"
        case .oauthError(let msg): return msg
        }
    }
}
