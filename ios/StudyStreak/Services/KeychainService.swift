import Foundation
import Security

nonisolated struct KeychainService: Sendable {
    static let shared = KeychainService()

    private let serviceName = "com.studystreaktracker.auth"

    nonisolated enum KeychainError: Error, LocalizedError, Sendable {
        case saveFailed(OSStatus)
        case updateFailed(OSStatus)
        case deleteFailed(OSStatus)
        case loadFailed(OSStatus)
        case encodingFailed
        case decodingFailed
        case dataConversionFailed
        case itemNotFound
        case duplicateItem
        case unexpectedData

        nonisolated var errorDescription: String? {
            switch self {
            case .saveFailed(let status):
                return "Keychain save failed: \(SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error (\(status))")"
            case .updateFailed(let status):
                return "Keychain update failed: \(SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error (\(status))")"
            case .deleteFailed(let status):
                return "Keychain delete failed: \(SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error (\(status))")"
            case .loadFailed(let status):
                return "Keychain load failed: \(SecCopyErrorMessageString(status, nil) as String? ?? "Unknown error (\(status))")"
            case .encodingFailed:
                return "Failed to encode data for keychain storage."
            case .decodingFailed:
                return "Failed to decode data from keychain."
            case .dataConversionFailed:
                return "Failed to convert string data."
            case .itemNotFound:
                return "Keychain item not found."
            case .duplicateItem:
                return "Keychain item already exists."
            case .unexpectedData:
                return "Keychain returned unexpected data format."
            }
        }
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName,
            kSecAttrAccount as String: key
        ]
    }

    func save(_ data: Data, for key: String) throws {
        if exists(for: key) {
            try update(data, for: key)
            return
        }

        var query = baseQuery(for: key)
        query[kSecValueData as String] = data
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

        let status = SecItemAdd(query as CFDictionary, nil)

        switch status {
        case errSecSuccess:
            return
        case errSecDuplicateItem:
            try update(data, for: key)
        default:
            throw KeychainError.saveFailed(status)
        }
    }

    private func update(_ data: Data, for key: String) throws {
        let query = baseQuery(for: key)
        let attributes: [String: Any] = [kSecValueData as String: data]
        let status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)

        guard status == errSecSuccess else {
            throw KeychainError.updateFailed(status)
        }
    }

    func load(for key: String) throws -> Data {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        switch status {
        case errSecSuccess:
            guard let data = result as? Data else {
                throw KeychainError.unexpectedData
            }
            return data
        case errSecItemNotFound:
            throw KeychainError.itemNotFound
        default:
            throw KeychainError.loadFailed(status)
        }
    }

    func loadOptional(for key: String) -> Data? {
        try? load(for: key)
    }

    func exists(for key: String) -> Bool {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = false
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    @discardableResult
    func delete(_ key: String) -> Bool {
        let query = baseQuery(for: key)
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    func deleteOrThrow(_ key: String) throws {
        let query = baseQuery(for: key)
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }

    func deleteAll() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: serviceName
        ]
        SecItemDelete(query as CFDictionary)
    }

    func saveString(_ value: String, for key: String) throws {
        guard let data = value.data(using: .utf8) else {
            throw KeychainError.dataConversionFailed
        }
        try save(data, for: key)
    }

    func loadString(for key: String) -> String? {
        guard let data = loadOptional(for: key) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func loadStringOrThrow(for key: String) throws -> String {
        let data = try load(for: key)
        guard let string = String(data: data, encoding: .utf8) else {
            throw KeychainError.dataConversionFailed
        }
        return string
    }

    func saveCodable<T: Codable & Sendable>(_ value: T, for key: String) throws {
        guard let data = try? JSONEncoder().encode(value) else {
            throw KeychainError.encodingFailed
        }
        try save(data, for: key)
    }

    func loadCodable<T: Codable & Sendable>(for key: String, as type: T.Type) -> T? {
        guard let data = loadOptional(for: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    func loadCodableOrThrow<T: Codable & Sendable>(for key: String, as type: T.Type) throws -> T {
        let data = try load(for: key)
        guard let decoded = try? JSONDecoder().decode(type, from: data) else {
            throw KeychainError.decodingFailed
        }
        return decoded
    }
}
