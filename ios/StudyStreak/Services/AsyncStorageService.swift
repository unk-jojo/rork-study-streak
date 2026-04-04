import Foundation
import SQLite3

final class AsyncStorageService: @unchecked Sendable {
    static let shared = AsyncStorageService()

    private var db: OpaquePointer?
    private let queue = DispatchQueue(label: "com.studystreak.asyncstorage", qos: .userInitiated)

    private init() {
        openDatabase()
        createTables()
    }

    deinit {
        sqlite3_close(db)
    }

    private func openDatabase() {
        let fileURL = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("asyncstorage.sqlite")

        if sqlite3_open(fileURL.path, &db) != SQLITE_OK {
            sqlite3_close(db)
            db = nil
        }

        execute("PRAGMA journal_mode=WAL")
        execute("PRAGMA synchronous=NORMAL")
    }

    private func createTables() {
        execute("""
            CREATE TABLE IF NOT EXISTS store (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL,
                expires_at REAL,
                updated_at REAL NOT NULL DEFAULT 0
            )
        """)
    }

    // MARK: - Core Async API

    func getItem(_ key: String) async -> String? {
        await withCheckedContinuation { continuation in
            queue.async { [weak self] in
                guard let self, let db = self.db else {
                    continuation.resume(returning: nil)
                    return
                }
                var stmt: OpaquePointer?
                let sql = "SELECT value, expires_at FROM store WHERE key = ?"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume(returning: nil)
                    return
                }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
                guard sqlite3_step(stmt) == SQLITE_ROW else {
                    continuation.resume(returning: nil)
                    return
                }

                if sqlite3_column_type(stmt, 1) != SQLITE_NULL {
                    let expiresAt = sqlite3_column_double(stmt, 1)
                    if Date().timeIntervalSince1970 > expiresAt {
                        self.removeExpired(key: key)
                        continuation.resume(returning: nil)
                        return
                    }
                }

                guard let cStr = sqlite3_column_text(stmt, 0) else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: String(cString: cStr))
            }
        }
    }

    func setItem(_ key: String, value: String, ttl: TimeInterval? = nil) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                guard let self, let db = self.db else {
                    continuation.resume()
                    return
                }
                var stmt: OpaquePointer?
                let sql = "INSERT OR REPLACE INTO store (key, value, expires_at, updated_at) VALUES (?, ?, ?, ?)"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume()
                    return
                }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
                sqlite3_bind_text(stmt, 2, (value as NSString).utf8String, -1, nil)
                if let ttl {
                    sqlite3_bind_double(stmt, 3, Date().timeIntervalSince1970 + ttl)
                } else {
                    sqlite3_bind_null(stmt, 3)
                }
                sqlite3_bind_double(stmt, 4, Date().timeIntervalSince1970)
                sqlite3_step(stmt)
                continuation.resume()
            }
        }
    }

    func removeItem(_ key: String) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                guard let self, let db = self.db else {
                    continuation.resume()
                    return
                }
                var stmt: OpaquePointer?
                let sql = "DELETE FROM store WHERE key = ?"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume()
                    return
                }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
                sqlite3_step(stmt)
                continuation.resume()
            }
        }
    }

    // MARK: - Batch Operations

    func multiGet(_ keys: [String]) async -> [String: String] {
        await withCheckedContinuation { continuation in
            queue.async { [weak self] in
                guard let self, let db = self.db, !keys.isEmpty else {
                    continuation.resume(returning: [:])
                    return
                }
                let placeholders = keys.map { _ in "?" }.joined(separator: ", ")
                let sql = "SELECT key, value, expires_at FROM store WHERE key IN (\(placeholders))"
                var stmt: OpaquePointer?
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume(returning: [:])
                    return
                }
                defer { sqlite3_finalize(stmt) }
                for (i, key) in keys.enumerated() {
                    sqlite3_bind_text(stmt, Int32(i + 1), (key as NSString).utf8String, -1, nil)
                }
                var result: [String: String] = [:]
                let now = Date().timeIntervalSince1970
                while sqlite3_step(stmt) == SQLITE_ROW {
                    guard let keyStr = sqlite3_column_text(stmt, 0),
                          let valStr = sqlite3_column_text(stmt, 1) else { continue }

                    if sqlite3_column_type(stmt, 2) != SQLITE_NULL {
                        let expiresAt = sqlite3_column_double(stmt, 2)
                        if now > expiresAt { continue }
                    }

                    result[String(cString: keyStr)] = String(cString: valStr)
                }
                continuation.resume(returning: result)
            }
        }
    }

    func multiSet(_ items: [String: String], ttl: TimeInterval? = nil) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                guard let self, let db = self.db, !items.isEmpty else {
                    continuation.resume()
                    return
                }
                sqlite3_exec(db, "BEGIN TRANSACTION", nil, nil, nil)
                let sql = "INSERT OR REPLACE INTO store (key, value, expires_at, updated_at) VALUES (?, ?, ?, ?)"
                var stmt: OpaquePointer?
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    sqlite3_exec(db, "ROLLBACK", nil, nil, nil)
                    continuation.resume()
                    return
                }
                defer { sqlite3_finalize(stmt) }
                let now = Date().timeIntervalSince1970
                for (key, value) in items {
                    sqlite3_reset(stmt)
                    sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
                    sqlite3_bind_text(stmt, 2, (value as NSString).utf8String, -1, nil)
                    if let ttl {
                        sqlite3_bind_double(stmt, 3, now + ttl)
                    } else {
                        sqlite3_bind_null(stmt, 3)
                    }
                    sqlite3_bind_double(stmt, 4, now)
                    sqlite3_step(stmt)
                }
                sqlite3_exec(db, "COMMIT", nil, nil, nil)
                continuation.resume()
            }
        }
    }

    func multiRemove(_ keys: [String]) async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                guard let self, let db = self.db, !keys.isEmpty else {
                    continuation.resume()
                    return
                }
                let placeholders = keys.map { _ in "?" }.joined(separator: ", ")
                let sql = "DELETE FROM store WHERE key IN (\(placeholders))"
                var stmt: OpaquePointer?
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume()
                    return
                }
                defer { sqlite3_finalize(stmt) }
                for (i, key) in keys.enumerated() {
                    sqlite3_bind_text(stmt, Int32(i + 1), (key as NSString).utf8String, -1, nil)
                }
                sqlite3_step(stmt)
                continuation.resume()
            }
        }
    }

    // MARK: - Utility

    func getAllKeys() async -> [String] {
        await withCheckedContinuation { continuation in
            queue.async { [weak self] in
                guard let self, let db = self.db else {
                    continuation.resume(returning: [])
                    return
                }
                var stmt: OpaquePointer?
                let sql = "SELECT key FROM store WHERE expires_at IS NULL OR expires_at > ?"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume(returning: [])
                    return
                }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_double(stmt, 1, Date().timeIntervalSince1970)
                var keys: [String] = []
                while sqlite3_step(stmt) == SQLITE_ROW {
                    if let cStr = sqlite3_column_text(stmt, 0) {
                        keys.append(String(cString: cStr))
                    }
                }
                continuation.resume(returning: keys)
            }
        }
    }

    func clear() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                self?.execute("DELETE FROM store")
                continuation.resume()
            }
        }
    }

    func clearExpired() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            queue.async { [weak self] in
                guard let self, let db = self.db else {
                    continuation.resume()
                    return
                }
                var stmt: OpaquePointer?
                let sql = "DELETE FROM store WHERE expires_at IS NOT NULL AND expires_at < ?"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
                    continuation.resume()
                    return
                }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_double(stmt, 1, Date().timeIntervalSince1970)
                sqlite3_step(stmt)
                continuation.resume()
            }
        }
    }

    // MARK: - Typed Convenience

    func getCodable<T: Decodable & Sendable>(_ key: String, as type: T.Type) async -> T? {
        guard let str = await getItem(key),
              let data = str.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    func setCodable<T: Encodable & Sendable>(_ key: String, value: T, ttl: TimeInterval? = nil) async {
        guard let data = try? JSONEncoder().encode(value),
              let str = String(data: data, encoding: .utf8) else { return }
        await setItem(key, value: str, ttl: ttl)
    }

    func getInt(_ key: String) async -> Int? {
        guard let str = await getItem(key) else { return nil }
        return Int(str)
    }

    func setInt(_ key: String, value: Int, ttl: TimeInterval? = nil) async {
        await setItem(key, value: String(value), ttl: ttl)
    }

    func getDouble(_ key: String) async -> Double? {
        guard let str = await getItem(key) else { return nil }
        return Double(str)
    }

    func setDouble(_ key: String, value: Double, ttl: TimeInterval? = nil) async {
        await setItem(key, value: String(value), ttl: ttl)
    }

    func getBool(_ key: String) async -> Bool {
        await getItem(key) == "1"
    }

    func setBool(_ key: String, value: Bool, ttl: TimeInterval? = nil) async {
        await setItem(key, value: value ? "1" : "0", ttl: ttl)
    }

    // MARK: - Private

    private func removeExpired(key: String) {
        var stmt: OpaquePointer?
        let sql = "DELETE FROM store WHERE key = ?"
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
        sqlite3_step(stmt)
    }

    @discardableResult
    private func execute(_ sql: String) -> Bool {
        sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK
    }
}
