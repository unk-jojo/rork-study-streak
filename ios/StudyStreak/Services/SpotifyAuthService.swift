import Foundation
import AuthenticationServices
import CryptoKit

@Observable
class SpotifyAuthService {
    var isAuthenticated: Bool = false
    var userProfile: SpotifyUserProfile?
    var isAuthenticating: Bool = false
    var authError: String?

    private(set) var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry: Date?
    private var codeVerifier: String?

    private let clientID: String
    private let redirectURI = "studystreak://spotify-callback"
    private let keychain = KeychainService.shared

    private let accessTokenKey = "spotify_user_access_token"
    private let refreshTokenKey = "spotify_user_refresh_token"
    private let tokenExpiryKey = "spotify_user_token_expiry"
    private let profileKey = "spotify_user_profile"

    static let shared = SpotifyAuthService()

    let scopes = [
        "user-read-private",
        "user-read-email",
        "playlist-read-private",
        "playlist-read-collaborative",
        "user-library-read",
        "user-read-recently-played",
        "user-top-read",
        "streaming",
        "user-modify-playback-state",
        "user-read-playback-state",
        "user-read-currently-playing"
    ].joined(separator: " ")

    init() {
        self.clientID = Config.EXPO_PUBLIC_SPOTIFY_CLIENT_ID
        loadStoredTokens()
    }

    var isTokenValid: Bool {
        guard accessToken != nil, let expiry = tokenExpiry else { return false }
        return Date() < expiry
    }

    func getValidToken() async -> String? {
        if isTokenValid, let token = accessToken {
            return token
        }
        if refreshToken != nil {
            return await refreshAccessToken()
        }
        return nil
    }

    func authenticate() async {
        guard !clientID.isEmpty else {
            authError = "Spotify Client ID not configured"
            return
        }

        isAuthenticating = true
        authError = nil

        let verifier = generateCodeVerifier()
        codeVerifier = verifier
        let challenge = generateCodeChallenge(from: verifier)

        let state = UUID().uuidString

        var components = URLComponents(string: "https://accounts.spotify.com/authorize")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "scope", value: scopes),
            URLQueryItem(name: "state", value: state),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "show_dialog", value: "true")
        ]

        guard let authURL = components.url else {
            isAuthenticating = false
            authError = "Failed to create authorization URL"
            return
        }

        do {
            let callbackURL = try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<URL, Error>) in
                let session = ASWebAuthenticationSession(
                    url: authURL,
                    callbackURLScheme: "studystreak"
                ) { url, error in
                    if let error {
                        continuation.resume(throwing: error)
                    } else if let url {
                        continuation.resume(returning: url)
                    } else {
                        continuation.resume(throwing: SpotifyAuthError.unknown)
                    }
                }
                session.prefersEphemeralWebBrowserSession = false

                Task { @MainActor in
                    let presenter = WebAuthPresenter()
                    session.presentationContextProvider = presenter
                    objc_setAssociatedObject(session, "presenter", presenter, .OBJC_ASSOCIATION_RETAIN)
                    session.start()
                }
            }

            guard let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false),
                  let code = components.queryItems?.first(where: { $0.name == "code" })?.value else {
                isAuthenticating = false
                authError = "No authorization code received"
                return
            }

            await exchangeCodeForToken(code: code, verifier: verifier)
        } catch {
            isAuthenticating = false
            if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                return
            }
            authError = "Authentication failed: \(error.localizedDescription)"
        }
    }

    private func exchangeCodeForToken(code: String, verifier: String) async {
        guard let url = URL(string: "https://accounts.spotify.com/api/token") else {
            isAuthenticating = false
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let bodyParams = [
            "grant_type=authorization_code",
            "code=\(code)",
            "redirect_uri=\(redirectURI.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? redirectURI)",
            "client_id=\(clientID)",
            "code_verifier=\(verifier)"
        ].joined(separator: "&")

        request.httpBody = bodyParams.data(using: .utf8)

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let tokenResponse = try JSONDecoder().decode(SpotifyOAuthTokenResponse.self, from: data)

            accessToken = tokenResponse.access_token
            refreshToken = tokenResponse.refresh_token
            tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expires_in - 60))

            saveTokens()

            await fetchUserProfile()

            isAuthenticated = true
            isAuthenticating = false
        } catch {
            isAuthenticating = false
            authError = "Token exchange failed"
        }
    }

    func refreshAccessToken() async -> String? {
        guard let refresh = refreshToken else { return nil }

        guard let url = URL(string: "https://accounts.spotify.com/api/token") else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let bodyParams = [
            "grant_type=refresh_token",
            "refresh_token=\(refresh)",
            "client_id=\(clientID)"
        ].joined(separator: "&")

        request.httpBody = bodyParams.data(using: .utf8)

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let tokenResponse = try JSONDecoder().decode(SpotifyOAuthTokenResponse.self, from: data)

            accessToken = tokenResponse.access_token
            if let newRefresh = tokenResponse.refresh_token {
                refreshToken = newRefresh
            }
            tokenExpiry = Date().addingTimeInterval(TimeInterval(tokenResponse.expires_in - 60))

            saveTokens()
            return accessToken
        } catch {
            logout()
            return nil
        }
    }

    func fetchUserProfile() async {
        guard let token = await getValidToken() else { return }

        guard let url = URL(string: "https://api.spotify.com/v1/me") else { return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let profile = try JSONDecoder().decode(SpotifyUserProfile.self, from: data)
            userProfile = profile
            try? keychain.saveCodable(profile, for: profileKey)
        } catch {}
    }

    func logout() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        userProfile = nil
        isAuthenticated = false
        authError = nil

        keychain.delete(accessTokenKey)
        keychain.delete(refreshTokenKey)
        keychain.delete(tokenExpiryKey)
        keychain.delete(profileKey)
    }

    private func saveTokens() {
        if let token = accessToken {
            try? keychain.saveString(token, for: accessTokenKey)
        }
        if let refresh = refreshToken {
            try? keychain.saveString(refresh, for: refreshTokenKey)
        }
        if let expiry = tokenExpiry {
            try? keychain.saveString(String(expiry.timeIntervalSince1970), for: tokenExpiryKey)
        }
    }

    private func loadStoredTokens() {
        accessToken = keychain.loadString(for: accessTokenKey)
        refreshToken = keychain.loadString(for: refreshTokenKey)

        if let expiryString = keychain.loadString(for: tokenExpiryKey),
           let interval = Double(expiryString) {
            tokenExpiry = Date(timeIntervalSince1970: interval)
        }

        userProfile = keychain.loadCodable(for: profileKey, as: SpotifyUserProfile.self)
        isAuthenticated = accessToken != nil && refreshToken != nil
    }

    private func generateCodeVerifier() -> String {
        var octets = [UInt8](repeating: 0, count: 32)
        _ = SecRandomCopyBytes(kSecRandomDefault, octets.count, &octets)
        return Data(octets)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private func generateCodeChallenge(from verifier: String) -> String {
        guard let data = verifier.data(using: .ascii) else { return "" }
        let hash = SHA256.hash(data: data)
        return Data(hash)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

class WebAuthPresenter: NSObject, ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        guard let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = scene.windows.first else {
            return ASPresentationAnchor()
        }
        return window
    }
}

nonisolated enum SpotifyAuthError: Error, Sendable {
    case unknown
    case cancelled
    case noCode
}

nonisolated struct SpotifyOAuthTokenResponse: Codable, Sendable {
    let access_token: String
    let token_type: String
    let expires_in: Int
    let refresh_token: String?
    let scope: String?
}

nonisolated struct SpotifyUserProfile: Codable, Sendable {
    let id: String
    let display_name: String?
    let email: String?
    let images: [SpotifyImage]?
    let product: String?
    let country: String?

    var displayName: String {
        display_name ?? "Spotify User"
    }

    var avatarURL: String? {
        images?.first?.url
    }

    var isPremium: Bool {
        product == "premium"
    }
}
