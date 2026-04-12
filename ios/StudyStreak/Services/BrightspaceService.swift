import Foundation
import AuthenticationServices
import WebKit

nonisolated enum BSAuthMode: String, Sendable {
    case cookieSession
    case oauth2
}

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
    private let authModeKey = "bs_auth_mode"
    private let cookieDataKey = "bs_cookie_data"
    private let apiVersionKey = "bs_api_version"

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

    var cachedToken: String?
    var tokenExpiry: Date?
    private var isRefreshing = false
    var detectedAPIVersion: String = "1.50"
    private let apiVersionFallbacks = ["1.50", "1.67", "1.47", "1.43", "1.35", "1.28"]

    lazy var cookieSession: URLSession = {
        let config = URLSessionConfiguration.default
        config.httpCookieAcceptPolicy = .always
        config.httpCookieStorage = HTTPCookieStorage.shared
        config.httpShouldSetCookies = true
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        config.waitsForConnectivity = true
        return URLSession(configuration: config, delegate: nil, delegateQueue: nil)
    }()

    override init() {
        super.init()
        cachedToken = keychain.loadString(for: accessTokenKey)
        let expiryTimestamp = database.getDouble(forKey: tokenExpiryKey)
        if expiryTimestamp > 0 {
            tokenExpiry = Date(timeIntervalSince1970: expiryTimestamp)
        }
        if let savedVersion = database.getString(forKey: apiVersionKey), !savedVersion.isEmpty {
            detectedAPIVersion = savedVersion
        }
        restoreSavedCookies()
    }

    var currentAuthMode: BSAuthMode {
        guard let mode = database.getString(forKey: authModeKey) else { return .cookieSession }
        return BSAuthMode(rawValue: mode) ?? .cookieSession
    }

    var isSignedIn: Bool {
        switch currentAuthMode {
        case .oauth2:
            let token = keychain.loadString(for: accessTokenKey)
            return token != nil && !token!.isEmpty
        case .cookieSession:
            return database.getBool(forKey: "bs_cookie_logged_in")
        }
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

    func setAuthMode(_ mode: BSAuthMode) {
        database.setString(mode.rawValue, forKey: authModeKey)
    }

    var institutionBaseURL: String? {
        guard let url = savedInstitutionURL, !url.isEmpty else { return nil }
        return Self.normalizeInstitutionURL(url)
    }

    static func normalizeInstitutionURL(_ raw: String) -> String? {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }

        cleaned = cleaned.replacingOccurrences(of: "\u{00A0}", with: "")
        cleaned = cleaned.replacingOccurrences(of: "\t", with: "")

        if cleaned.hasPrefix("http://www.") {
            cleaned = "https://" + String(cleaned.dropFirst("http://www.".count))
        } else if cleaned.hasPrefix("https://www.") {
            cleaned = "https://" + String(cleaned.dropFirst("https://www.".count))
        } else if cleaned.hasPrefix("www.") {
            cleaned = "https://" + String(cleaned.dropFirst("www.".count))
        } else if !cleaned.hasPrefix("https://") && !cleaned.hasPrefix("http://") {
            cleaned = "https://\(cleaned)"
        } else if cleaned.hasPrefix("http://") {
            cleaned = "https://" + String(cleaned.dropFirst("http://".count))
        }

        if let comps = URLComponents(string: cleaned) {
            var normalized = URLComponents()
            normalized.scheme = "https"
            normalized.host = comps.host?.lowercased()
            if let port = comps.port, port != 443, port != 80 {
                normalized.port = port
            }
            let pathOnly = comps.path
            if let host = normalized.host, !host.isEmpty {
                normalized.path = pathOnly
                cleaned = normalized.string ?? cleaned
            }
        }

        if let qIdx = cleaned.firstIndex(of: "?") {
            cleaned = String(cleaned[..<qIdx])
        }
        if let hIdx = cleaned.firstIndex(of: "#") {
            cleaned = String(cleaned[..<hIdx])
        }

        while cleaned.hasSuffix("/") {
            cleaned = String(cleaned.dropLast())
        }

        let d2lPathPrefixes = [
            "/d2l/lp/auth/login/login.d2l",
            "/d2l/lp/auth/login",
            "/d2l/lp/auth/saml/login",
            "/d2l/lp/homepage",
            "/d2l/lp/profile",
            "/d2l/lp/ouhome",
            "/d2l/lp/navbars",
            "/d2l/lp/manageHomepage",
            "/d2l/le/content",
            "/d2l/le/calendar",
            "/d2l/le/lessons",
            "/d2l/le/grades",
            "/d2l/le/news",
            "/d2l/le/discovery",
            "/d2l/le",
            "/d2l/login",
            "/d2l/home",
            "/d2l/my",
            "/d2l/ep",
            "/d2l/minibar",
            "/d2l/common",
            "/d2l/lms",
            "/d2l/api",
            "/d2l"
        ]
        let lowerCleaned = cleaned.lowercased()
        for prefix in d2lPathPrefixes {
            if let range = lowerCleaned.range(of: prefix) {
                cleaned = String(cleaned[cleaned.startIndex..<range.lowerBound])
                break
            }
        }

        while cleaned.hasSuffix("/") {
            cleaned = String(cleaned.dropLast())
        }

        if cleaned == "https://" || cleaned == "https:" || cleaned.isEmpty {
            return nil
        }

        return cleaned
    }

    // MARK: - Cookie-Based Auth

    func saveCookieLogin(cookies: [HTTPCookie]) {
        let existingCookies = HTTPCookieStorage.shared.cookies ?? []
        var merged: [String: HTTPCookie] = [:]
        for cookie in existingCookies { merged[cookie.name + cookie.domain] = cookie }
        for cookie in cookies { merged[cookie.name + cookie.domain] = cookie }

        for cookie in merged.values {
            HTTPCookieStorage.shared.setCookie(cookie)
        }

        if let baseURL = institutionBaseURL, let url = URL(string: baseURL) {
            for cookie in cookies {
                HTTPCookieStorage.shared.setCookie(cookie)
            }
            let d2lCookies = cookies.filter { cookie in
                cookie.name.lowercased().contains("d2l") ||
                cookie.name.lowercased() == "d2lsessionval" ||
                cookie.name.lowercased() == "d2lsecuressessionval"
            }
            for cookie in d2lCookies {
                if var props = cookie.properties {
                    props[.domain] = url.host ?? cookie.domain
                    if let newCookie = HTTPCookie(properties: props) {
                        HTTPCookieStorage.shared.setCookie(newCookie)
                        merged[newCookie.name + newCookie.domain] = newCookie
                    }
                }
            }
        }

        let cookieProperties = Array(merged.values).compactMap { $0.properties }
        if let data = try? NSKeyedArchiver.archivedData(withRootObject: cookieProperties, requiringSecureCoding: false) {
            database.saveCollection(data, forKey: cookieDataKey)
        }

        cookieSession.configuration.httpCookieStorage = HTTPCookieStorage.shared

        database.setBool(true, forKey: "bs_cookie_logged_in")
        setAuthMode(.cookieSession)
    }

    func restoreSavedCookies() {
        guard let data: Data = database.loadCollection(forKey: cookieDataKey, as: Data.self) else { return }
        guard let properties = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: [NSArray.self, NSDictionary.self, NSString.self, NSNumber.self, NSDate.self, NSURL.self], from: data) as? [[HTTPCookiePropertyKey: Any]] else { return }
        for props in properties {
            if let cookie = HTTPCookie(properties: props) {
                HTTPCookieStorage.shared.setCookie(cookie)
            }
        }
    }

    // MARK: - OAuth2 Auth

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
        setAuthMode(.oauth2)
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

    func getValidAccessToken() async throws -> String {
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

    // MARK: - Authenticated Requests

    func authenticatedRequest(url: String, retryCount: Int = 0) async throws -> (Data, HTTPURLResponse) {
        switch currentAuthMode {
        case .oauth2:
            return try await oauthAuthenticatedRequest(url: url, retryCount: retryCount)
        case .cookieSession:
            return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount)
        }
    }

    private func oauthAuthenticatedRequest(url: String, retryCount: Int = 0) async throws -> (Data, HTTPURLResponse) {
        let token = try await getValidAccessToken()

        guard let requestURL = URL(string: url) else {
            throw BrightspaceError.apiFailed("Invalid URL: \(url)")
        }

        var request = URLRequest(url: requestURL)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 30

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw BrightspaceError.apiFailed("Invalid response")
            }

            if httpResponse.statusCode == 401 && retryCount < 1 {
                try await refreshAccessToken()
                return try await oauthAuthenticatedRequest(url: url, retryCount: retryCount + 1)
            }

            if httpResponse.statusCode >= 500 && httpResponse.statusCode < 600 {
                if retryCount < 3 {
                    let delay = Double(retryCount + 1) * 1.5
                    try await Task.sleep(for: .seconds(delay))
                    return try await oauthAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                }
                throw BrightspaceError.serverError(httpResponse.statusCode)
            }

            return (data, httpResponse)
        } catch let error as BrightspaceError {
            throw error
        } catch {
            if retryCount < 2 {
                try await Task.sleep(for: .seconds(1))
                return try await oauthAuthenticatedRequest(url: url, retryCount: retryCount + 1)
            }
            throw BrightspaceError.networkError(error.localizedDescription)
        }
    }

    private func cookieAuthenticatedRequest(url: String, retryCount: Int = 0) async throws -> (Data, HTTPURLResponse) {
        guard let requestURL = URL(string: url) else {
            throw BrightspaceError.apiFailed("Invalid URL: \(url)")
        }

        var request = URLRequest(url: requestURL)
        request.timeoutInterval = 30
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("XMLHttpRequest", forHTTPHeaderField: "X-Requested-With")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")
        if let baseURL = institutionBaseURL {
            request.setValue("\(baseURL)/d2l/home", forHTTPHeaderField: "Referer")
            request.setValue(baseURL, forHTTPHeaderField: "Origin")
        }
        request.httpShouldHandleCookies = true

        var allCookies: [String: HTTPCookie] = [:]
        for cookie in (HTTPCookieStorage.shared.cookies ?? []) {
            allCookies[cookie.name + cookie.domain] = cookie
        }
        if let baseURL = institutionBaseURL, let baseRequestURL = URL(string: baseURL) {
            for cookie in (HTTPCookieStorage.shared.cookies(for: baseRequestURL) ?? []) {
                allCookies[cookie.name + cookie.domain] = cookie
            }
            if let d2lURL = URL(string: "\(baseURL)/d2l") {
                for cookie in (HTTPCookieStorage.shared.cookies(for: d2lURL) ?? []) {
                    allCookies[cookie.name + cookie.domain] = cookie
                }
            }
            if let apiURL = URL(string: "\(baseURL)/d2l/api") {
                for cookie in (HTTPCookieStorage.shared.cookies(for: apiURL) ?? []) {
                    allCookies[cookie.name + cookie.domain] = cookie
                }
            }
        }
        for cookie in (HTTPCookieStorage.shared.cookies(for: requestURL) ?? []) {
            allCookies[cookie.name + cookie.domain] = cookie
        }
        let headers = HTTPCookie.requestHeaderFields(with: Array(allCookies.values))
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        do {
            let (data, response) = try await cookieSession.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw BrightspaceError.apiFailed("Invalid response")
            }

            persistResponseCookies(from: httpResponse, for: requestURL)

            if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                if retryCount < 2 {
                    restoreSavedCookies()
                    try await Task.sleep(for: .seconds(Double(retryCount + 1) * 1.0))
                    return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                }
                if httpResponse.statusCode == 403 {
                    if !url.contains("/d2l/api/lp/") && !url.contains("/users/whoami") {
                        throw BrightspaceError.apiFailed("Access denied (HTTP 403). You may not have permission to access this resource.")
                    }
                }
                database.setBool(false, forKey: "bs_cookie_logged_in")
                throw BrightspaceError.sessionExpired
            }

            if httpResponse.statusCode >= 500 && httpResponse.statusCode < 600 {
                if retryCount < 3 {
                    let delay = Double(retryCount + 1) * 1.5
                    try await Task.sleep(for: .seconds(delay))
                    return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                }
                throw BrightspaceError.serverError(httpResponse.statusCode)
            }

            if httpResponse.statusCode == 302 || httpResponse.statusCode == 301 {
                if let location = httpResponse.value(forHTTPHeaderField: "Location") {
                    let loc = location.lowercased()
                    let loginRedirects = [
                        "/d2l/login", "/d2l/lp/auth/login",
                        "adfs/ls", "shibboleth/login",
                        "microsoftonline.com/", "login.microsoft.com/",
                        "accounts.google.com/"
                    ]
                    if loginRedirects.contains(where: { loc.contains($0) }) {
                        if retryCount < 1 {
                            restoreSavedCookies()
                            try await Task.sleep(for: .seconds(1.5))
                            return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                        }
                        database.setBool(false, forKey: "bs_cookie_logged_in")
                        throw BrightspaceError.sessionExpired
                    }
                }
            }

            if httpResponse.statusCode == 429 {
                if retryCount < 3 {
                    let delay = Double(retryCount + 1) * 2.5
                    try await Task.sleep(for: .seconds(delay))
                    return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                }
                throw BrightspaceError.apiFailed("Too many requests. Please try again shortly.")
            }

            if let contentType = httpResponse.value(forHTTPHeaderField: "Content-Type"),
               contentType.contains("text/html"),
               !url.contains("/d2l/login") {
                let dataSize = data.count
                if dataSize < 100000,
                   let html = String(data: data, encoding: .utf8) {
                    let htmlLower = html.lowercased()
                    let loginSignals = [
                        htmlLower.contains("<form") && htmlLower.contains("/d2l/lp/auth/login"),
                        htmlLower.contains("d2l-login") && htmlLower.contains("action="),
                        htmlLower.contains("loginform") && htmlLower.contains("password"),
                        htmlLower.contains("login.microsoftonline.com"),
                        htmlLower.contains("accounts.google.com/signin"),
                        htmlLower.contains("adfs/ls") && htmlLower.contains("<form"),
                        htmlLower.contains("shibboleth") && htmlLower.contains("<form"),
                        htmlLower.contains("saml") && htmlLower.contains("samlrequest"),
                        htmlLower.contains("cas/login") && htmlLower.contains("<form"),
                        htmlLower.contains("okta.com") && htmlLower.contains("signin"),
                        htmlLower.contains("duosecurity.com") || (htmlLower.contains("duo_iframe") && htmlLower.contains("<iframe"))
                    ]
                    let matchCount = loginSignals.filter { $0 }.count
                    if matchCount >= 1 {
                        if retryCount < 1 {
                            restoreSavedCookies()
                            try await Task.sleep(for: .seconds(1.5))
                            return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
                        }
                        database.setBool(false, forKey: "bs_cookie_logged_in")
                        throw BrightspaceError.sessionExpired
                    }
                }
            }

            return (data, httpResponse)
        } catch let error as BrightspaceError {
            throw error
        } catch let error as URLError {
            if retryCount < 2 {
                try await Task.sleep(for: .seconds(Double(retryCount + 1) * 1.5))
                return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
            }
            switch error.code {
            case .timedOut:
                throw BrightspaceError.networkError("Request timed out. Please check your connection.")
            case .notConnectedToInternet:
                throw BrightspaceError.networkError("No internet connection. Please check your network settings.")
            case .cannotFindHost, .dnsLookupFailed:
                throw BrightspaceError.networkError("Could not find Brightspace server. Check your institution URL.")
            case .cannotConnectToHost:
                throw BrightspaceError.networkError("Cannot reach the Brightspace server. It may be down for maintenance.")
            case .networkConnectionLost:
                throw BrightspaceError.networkError("Connection was lost. Please try again.")
            default:
                throw BrightspaceError.networkError(error.localizedDescription)
            }
        } catch {
            if retryCount < 2 {
                try await Task.sleep(for: .seconds(1))
                return try await cookieAuthenticatedRequest(url: url, retryCount: retryCount + 1)
            }
            throw BrightspaceError.networkError(error.localizedDescription)
        }
    }

    func persistResponseCookies(from response: HTTPURLResponse, for url: URL) {
        guard let headerFields = response.allHeaderFields as? [String: String] else { return }
        let newCookies = HTTPCookie.cookies(withResponseHeaderFields: headerFields, for: url)
        guard !newCookies.isEmpty else { return }
        for cookie in newCookies {
            HTTPCookieStorage.shared.setCookie(cookie)
        }
        let allCookies = HTTPCookieStorage.shared.cookies(for: url) ?? []
        if let baseURL = institutionBaseURL, let baseRequestURL = URL(string: baseURL) {
            let baseCookies = HTTPCookieStorage.shared.cookies(for: baseRequestURL) ?? []
            var merged: [String: HTTPCookie] = [:]
            for cookie in baseCookies { merged[cookie.name] = cookie }
            for cookie in allCookies { merged[cookie.name] = cookie }
            let mergedCookies = Array(merged.values)
            let cookieProperties = mergedCookies.compactMap { $0.properties }
            if let data = try? NSKeyedArchiver.archivedData(withRootObject: cookieProperties, requiringSecureCoding: false) {
                database.saveCollection(data, forKey: cookieDataKey)
            }
        }
    }

    // MARK: - API Methods

    func fetchMyEnrollments(versionAttempt: Int = 0) async throws -> [BSMyEnrollment] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        var allEnrollments: [BSMyEnrollment] = []
        var bookmark: String? = nil
        var pageCount = 0
        let maxPages = 10

        repeat {
            var urlString = "\(baseURL)/d2l/api/lp/\(detectedAPIVersion)/enrollments/myenrollments/?orgUnitTypeId=3"
            if let bookmark {
                urlString += "&bookmark=\(bookmark)"
            }

            let (data, httpResponse) = try await authenticatedRequest(url: urlString)

            if httpResponse.statusCode == 404 {
                if let nextVersion = nextAPIVersionFallback(after: detectedAPIVersion), versionAttempt < 5 {
                    detectedAPIVersion = nextVersion
                    database.setString(detectedAPIVersion, forKey: apiVersionKey)
                    return try await fetchMyEnrollments(versionAttempt: versionAttempt + 1)
                }
            }

            guard httpResponse.statusCode == 200 else {
                if httpResponse.statusCode >= 500 {
                    throw BrightspaceError.serverError(httpResponse.statusCode)
                }
                throw BrightspaceError.apiFailed("Failed to fetch enrollments (HTTP \(httpResponse.statusCode))")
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

            pageCount += 1
        } while bookmark != nil && pageCount < maxPages

        return allEnrollments
    }

    func fetchGradeValues(orgUnitId: Int) async throws -> [BSGradeValue] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/grades/values/myGradeValues/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSGradeValue].self, from: data)
    }

    func fetchDropboxFolders(orgUnitId: Int) async throws -> [BSDropboxFolder] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/dropbox/folders/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSDropboxFolder].self, from: data)
    }

    func fetchNews(orgUnitId: Int) async throws -> [BSNewsItem] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/news/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSNewsItem].self, from: data)
    }

    func fetchWhoAmI(versionAttempt: Int = 0) async throws -> BSWhoAmIResponse {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/lp/\(detectedAPIVersion)/users/whoami"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        if httpResponse.statusCode == 404 {
            if let nextVersion = nextAPIVersionFallback(after: detectedAPIVersion), versionAttempt < 5 {
                detectedAPIVersion = nextVersion
                database.setString(detectedAPIVersion, forKey: apiVersionKey)
                return try await fetchWhoAmI(versionAttempt: versionAttempt + 1)
            }
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode >= 500 {
                throw BrightspaceError.serverError(httpResponse.statusCode)
            }
            throw BrightspaceError.apiFailed("Failed to fetch profile (HTTP \(httpResponse.statusCode))")
        }

        let profile = try JSONDecoder().decode(BSWhoAmIResponse.self, from: data)
        try? keychain.saveCodable(profile, for: userProfileKey)
        return profile
    }

    func fetchContentModules(orgUnitId: Int) async throws -> [BSContentModule] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/content/root/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSContentModule].self, from: data)
    }

    func fetchDiscussionForums(orgUnitId: Int) async throws -> [BSDiscussionForum] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/discussions/forums/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSDiscussionForum].self, from: data)
    }

    func fetchCalendarEvents(orgUnitId: Int) async throws -> [BSCalendarEvent] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/calendar/events/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        return try JSONDecoder().decode([BSCalendarEvent].self, from: data)
    }

    func fetchQuizzes(orgUnitId: Int) async throws -> [BSQuiz] {
        guard let baseURL = institutionBaseURL else {
            throw BrightspaceError.missingConfiguration
        }

        let urlString = "\(baseURL)/d2l/api/le/\(detectedAPIVersion)/\(orgUnitId)/quizzes/"
        let (data, httpResponse) = try await authenticatedRequest(url: urlString)

        guard httpResponse.statusCode == 200 else { return [] }

        if let quizList = try? JSONDecoder().decode([BSQuiz].self, from: data) {
            return quizList
        }
        if let wrapper = try? JSONDecoder().decode(BSQuizListResponse.self, from: data) {
            return wrapper.objects ?? []
        }
        return []
    }

    enum ConnectionValidationResult: Sendable {
        case valid
        case sessionExpired
        case networkError
        case serverError
    }

    func validateConnection() async -> Bool {
        let result = await validateConnectionDetailed()
        return result == .valid
    }

    func validateConnectionDetailed(versionAttempt: Int = 0) async -> ConnectionValidationResult {
        guard let baseURL = institutionBaseURL else { return .sessionExpired }

        restoreSavedCookies()

        let urlString = "\(baseURL)/d2l/api/lp/\(detectedAPIVersion)/users/whoami"
        do {
            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            if httpResponse.statusCode == 200 {
                if let profile = try? JSONDecoder().decode(BSWhoAmIResponse.self, from: data) {
                    try? keychain.saveCodable(profile, for: userProfileKey)
                }
                return .valid
            }
            if httpResponse.statusCode == 404 {
                if let nextVersion = nextAPIVersionFallback(after: detectedAPIVersion), versionAttempt < 5 {
                    detectedAPIVersion = nextVersion
                    database.setString(detectedAPIVersion, forKey: apiVersionKey)
                    return await validateConnectionDetailed(versionAttempt: versionAttempt + 1)
                }
                return .sessionExpired
            }
            if httpResponse.statusCode >= 500 {
                return .serverError
            }
            if httpResponse.statusCode == 401 || httpResponse.statusCode == 403 {
                return .sessionExpired
            }
            return .sessionExpired
        } catch let error as BrightspaceError {
            switch error {
            case .sessionExpired, .notSignedIn:
                return .sessionExpired
            case .serverError:
                return .serverError
            case .networkError:
                return .networkError
            default:
                return .networkError
            }
        } catch {
            return .networkError
        }
    }

    private func nextAPIVersionFallback(after current: String) -> String? {
        guard let currentIndex = apiVersionFallbacks.firstIndex(of: current) else {
            return apiVersionFallbacks.first(where: { $0 != current })
        }
        let nextIndex = currentIndex + 1
        guard nextIndex < apiVersionFallbacks.count else { return nil }
        return apiVersionFallbacks[nextIndex]
    }

    func discoverAPIVersion() async {
        guard let baseURL = institutionBaseURL else { return }
        let urlString = "\(baseURL)/d2l/api/lp/versions/"
        do {
            let (data, httpResponse) = try await authenticatedRequest(url: urlString)
            if httpResponse.statusCode == 200,
               let versions = try? JSONDecoder().decode([BSAPIVersion].self, from: data),
               let lpVersion = versions.first(where: { $0.productCode == "lp" }),
               let latest = lpVersion.latestVersion {
                detectedAPIVersion = latest
                database.setString(latest, forKey: apiVersionKey)
            }
        } catch {}
    }

    func signOut() {
        keychain.delete(accessTokenKey)
        keychain.delete(refreshTokenKey)
        keychain.delete(userProfileKey)
        cachedToken = nil
        tokenExpiry = nil
        database.removeValue(forKey: tokenExpiryKey)
        database.setBool(false, forKey: "bs_cookie_logged_in")
        database.removeValue(forKey: cookieDataKey)

        if let baseURL = institutionBaseURL, let url = URL(string: baseURL) {
            if let cookies = HTTPCookieStorage.shared.cookies(for: url) {
                for cookie in cookies {
                    HTTPCookieStorage.shared.deleteCookie(cookie)
                }
            }
        }

        let dataTypes: Set<String> = [
            WKWebsiteDataTypeCookies,
            WKWebsiteDataTypeSessionStorage,
            WKWebsiteDataTypeLocalStorage
        ]
        WKWebsiteDataStore.default().removeData(
            ofTypes: dataTypes,
            modifiedSince: .distantPast
        ) {}
    }
}
