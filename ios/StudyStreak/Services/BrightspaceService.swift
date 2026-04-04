import Foundation
import AuthenticationServices

class BrightspaceService: NSObject {
    static let shared = BrightspaceService()

    private let keychain = KeychainService.shared
    private let database = DatabaseService.shared

    private let accessTokenKey = "bs_access_token"
    private let refreshTokenKey = "bs_refresh_token"
    private let tokenExpiryKey = "bs_token_expiry"
    private let institutionURLKey = "bs_institution_url"
    private let clientIdKey = "bs_client_id"
    private let userProfileKey = "bs_user_profile"

    private let authEndpoint = "https://auth.brightspace.com/oauth2/auth"
    private let tokenEndpoint = "https://auth.brightspace.com/core/connect/token"
    private let callbackScheme = "studystreak"
    private let redirectURI = "studystreak://brightspace/callback"

    private let scopes = [
        "enrollment:own_enrollment:read",
        "grades:gradevalues:read",
        "orgunits:course:read",
        "content:topics:read",
        "users:own_profile:read",
        "core:*:*"
    ]

    private var cachedToken: String?
    private var tokenExpiry: Date?
    private var isRefreshing = false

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

    var savedInstitutionURL: String? {
        database.getString(forKey: institutionURLKey)
    }

    var savedClientId: String? {
        keychain.loadString(for: clientIdKey)
    }

    var savedUserProfile: BSWhoAmIResponse? {
        keychain.loadCodable(for: userProfileKey, as: BSWhoAmIResponse.self)
    }

    func saveInstitutionURL(_ url: String) {
        database.setString(url, forKey: institutionURLKey)
    }

    func saveClientId(_ clientId: String) {
        try? keychain.saveString(clientId, for: clientIdKey)
    }

    var institutionBaseURL: String? {
        guard let url = savedInstitutionURL, !url.isEmpty else { return nil }
        var cleaned = url.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleaned.hasPrefix("https://") && !cleaned.hasPrefix("http://") {
            cleaned = "https://\(cleaned)"
        }
        if cleaned.hasSuffix("/") {
            cleaned = String(cleaned.dropLast())
        }
        return cleaned
    }

    func buildAuthURL() -> URL? {
        guard let clientId = savedClientId, !clientId.isEmpty else { return nil }

        let scopeString = scopes.joined(separator: " ")

        var components = URLComponents(string: authEndpoint)
        components?.queryItems = [
            URLQueryItem(name: "client_id", value: clientId),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopeString),
            URLQueryItem(name: "prompt", value: "login consent")
        ]
        return components?.url
    }

    func exchangeCodeForToken(code: String) async throws -> BSTokenResponse {
        guard let clientId = savedClientId, !clientId.isEmpty else {
            throw BrightspaceError.missingConfiguration
        }

        var request = URLRequest(url: URL(string: tokenEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let bodyParams = [
            "code=\(code)",
            "client_id=\(clientId)",
            "redirect_uri=\(redirectURI)",
            "grant_type=authorization_code",
            "scope=\(scopes.joined(separator: " "))"
        ].joined(separator: "&")
        request.httpBody = Data(bodyParams.utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BrightspaceError.tokenExchangeFailed
        }

        guard httpResponse.statusCode == 200 else {
            if let errorBody = String(data: data, encoding: .utf8), !errorBody.isEmpty {
                throw BrightspaceError.oauthError("Authentication failed: \(errorBody)")
            }
            throw BrightspaceError.tokenExchangeFailed
        }

        let tokenResponse = try JSONDecoder().decode(BSTokenResponse.self, from: data)
        saveTokens(tokenResponse)
        return tokenResponse
    }

    func saveTokens(_ response: BSTokenResponse) {
        try? keychain.saveString(response.access_token, for: accessTokenKey)
        cachedToken = response.access_token
        if let refreshToken = response.refresh_token {
            try? keychain.saveString(refreshToken, for: refreshTokenKey)
        }
        let expiry = Date().addingTimeInterval(TimeInterval(response.expires_in - 60))
        tokenExpiry = expiry
        database.setDouble(expiry.timeIntervalSince1970, forKey: tokenExpiryKey)
    }

    func refreshAccessToken() async throws {
        guard !isRefreshing else { return }
        isRefreshing = true
        defer { isRefreshing = false }

        guard let refreshToken = keychain.loadString(for: refreshTokenKey) else {
            throw BrightspaceError.notSignedIn
        }

        guard let clientId = savedClientId, !clientId.isEmpty else {
            throw BrightspaceError.missingConfiguration
        }

        var request = URLRequest(url: URL(string: tokenEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        let bodyParams = [
            "refresh_token=\(refreshToken)",
            "client_id=\(clientId)",
            "grant_type=refresh_token",
            "scope=\(scopes.joined(separator: " "))"
        ].joined(separator: "&")
        request.httpBody = Data(bodyParams.utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw BrightspaceError.tokenRefreshFailed
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 400 || httpResponse.statusCode == 401 {
                signOut()
                throw BrightspaceError.sessionExpired
            }
            throw BrightspaceError.tokenRefreshFailed
        }

        let tokenResponse = try JSONDecoder().decode(BSTokenResponse.self, from: data)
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
            throw BrightspaceError.notSignedIn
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
            throw BrightspaceError.apiFailed
        }

        if httpResponse.statusCode == 401 {
            try await refreshAccessToken()
            let newToken = try await getValidAccessToken()
            request.setValue("Bearer \(newToken)", forHTTPHeaderField: "Authorization")
            let (retryData, retryResponse) = try await URLSession.shared.data(for: request)
            guard let retryHttp = retryResponse as? HTTPURLResponse else {
                throw BrightspaceError.apiFailed
            }
            return (retryData, retryHttp)
        }

        return (data, httpResponse)
    }

    func fetchMyEnrollments() async throws -> [BSMyEnrollment] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        var allEnrollments: [BSMyEnrollment] = []
        var bookmark: String? = nil

        repeat {
            var urlString = "\(baseURL)/d2l/api/lp/1.50/enrollments/myenrollments/?orgUnitTypeId=3"
            if let bookmark {
                urlString += "&bookmark=\(bookmark)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            guard httpResponse.statusCode == 200 else {
                throw BrightspaceError.apiFailed
            }

            let response = try JSONDecoder().decode(BSMyEnrollmentsResponse.self, from: data)
            if let items = response.items {
                allEnrollments.append(contentsOf: items)
            }

            if response.pagingInfo?.hasMoreItems == true {
                bookmark = response.pagingInfo?.bookmark
            } else {
                bookmark = nil
            }
        } while bookmark != nil

        return allEnrollments
    }

    func fetchGradeValues(orgUnitId: Int) async throws -> [BSGradeValue] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/grades/values/myGradeValues/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        let response = try JSONDecoder().decode([BSGradeValue].self, from: data)
        return response
    }

    func fetchDropboxFolders(orgUnitId: Int) async throws -> [BSDropboxFolder] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/dropbox/folders/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        let folders = try JSONDecoder().decode([BSDropboxFolder].self, from: data)
        return folders
    }

    func fetchNews(orgUnitId: Int) async throws -> [BSNewsItem] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/news/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        let items = try JSONDecoder().decode([BSNewsItem].self, from: data)
        return items
    }

    func fetchWhoAmI() async throws -> BSWhoAmIResponse {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/lp/1.50/users/whoami"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            throw BrightspaceError.apiFailed
        }

        let profile = try JSONDecoder().decode(BSWhoAmIResponse.self, from: data)
        try? keychain.saveCodable(profile, for: userProfileKey)
        return profile
    }

    func fetchContentModules(orgUnitId: Int) async throws -> [BSContentModule] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/content/root/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        return try JSONDecoder().decode([BSContentModule].self, from: data)
    }

    func fetchDiscussionForums(orgUnitId: Int) async throws -> [BSDiscussionForum] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/discussions/forums/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        return try JSONDecoder().decode([BSDiscussionForum].self, from: data)
    }

    func fetchCalendarEvents(orgUnitId: Int) async throws -> [BSCalendarEvent] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/1.50/\(orgUnitId)/calendar/events/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)
        guard httpResponse.statusCode == 200 else {
            return []
        }

        return try JSONDecoder().decode([BSCalendarEvent].self, from: data)
    }

    func signOut() {
        keychain.delete(accessTokenKey)
        keychain.delete(refreshTokenKey)
        keychain.delete(userProfileKey)
        cachedToken = nil
        tokenExpiry = nil
        database.removeValue(forKey: tokenExpiryKey)
    }
}
