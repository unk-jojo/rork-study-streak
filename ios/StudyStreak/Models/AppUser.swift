import Foundation

nonisolated struct AppUser: Codable, Sendable, Identifiable {
    let id: String
    var displayName: String
    var email: String?
    var photoURL: String?
    var authProvider: AuthProvider
    var createdAt: Date
    var lastLoginAt: Date

    nonisolated enum AuthProvider: String, Codable, Sendable {
        case apple
        case google
        case email
        case guest
    }
}
