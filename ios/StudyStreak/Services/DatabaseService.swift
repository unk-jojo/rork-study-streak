import Foundation
import SQLite3

final class DatabaseService: @unchecked Sendable {
    static let shared = DatabaseService()

    private var db: OpaquePointer?
    private let dbQueue = DispatchQueue(label: "com.studystreak.database", qos: .userInitiated)

    private init() {
        openDatabase()
        createTables()
        migrateFromUserDefaults()
    }

    deinit {
        sqlite3_close(db)
    }

    private func openDatabase() {
        let fileURL = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("studystreak.sqlite")

        if sqlite3_open(fileURL.path, &db) != SQLITE_OK {
            sqlite3_close(db)
            db = nil
        }

        execute("PRAGMA journal_mode=WAL")
        execute("PRAGMA synchronous=NORMAL")
    }

    private func createTables() {
        execute("""
            CREATE TABLE IF NOT EXISTS collections (
                key TEXT PRIMARY KEY,
                data BLOB NOT NULL
            )
        """)
        execute("""
            CREATE TABLE IF NOT EXISTS settings (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            )
        """)
    }

    // MARK: - Collection Storage (JSON arrays/objects)

    func saveCollection<T: Encodable>(_ value: T, forKey key: String) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        dbQueue.sync {
            var stmt: OpaquePointer?
            let sql = "INSERT OR REPLACE INTO collections (key, data) VALUES (?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            sqlite3_bind_blob(stmt, 2, (data as NSData).bytes, Int32(data.count), nil)
            sqlite3_step(stmt)
        }
    }

    func loadCollection<T: Decodable>(forKey key: String, as type: T.Type) -> T? {
        dbQueue.sync {
            var stmt: OpaquePointer?
            let sql = "SELECT data FROM collections WHERE key = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
            guard let blob = sqlite3_column_blob(stmt, 0) else { return nil }
            let size = Int(sqlite3_column_bytes(stmt, 0))
            let data = Data(bytes: blob, count: size)
            return try? JSONDecoder().decode(type, from: data)
        }
    }

    // MARK: - Settings (simple key-value)

    func setString(_ value: String, forKey key: String) {
        dbQueue.sync {
            var stmt: OpaquePointer?
            let sql = "INSERT OR REPLACE INTO settings (key, value) VALUES (?, ?)"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 2, (value as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
    }

    func getString(forKey key: String) -> String? {
        dbQueue.sync {
            var stmt: OpaquePointer?
            let sql = "SELECT value FROM settings WHERE key = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return nil }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            guard sqlite3_step(stmt) == SQLITE_ROW else { return nil }
            guard let cStr = sqlite3_column_text(stmt, 0) else { return nil }
            return String(cString: cStr)
        }
    }

    func setInt(_ value: Int, forKey key: String) {
        setString(String(value), forKey: key)
    }

    func getInt(forKey key: String) -> Int {
        guard let str = getString(forKey: key) else { return 0 }
        return Int(str) ?? 0
    }

    func setDouble(_ value: Double, forKey key: String) {
        setString(String(value), forKey: key)
    }

    func getDouble(forKey key: String) -> Double {
        guard let str = getString(forKey: key) else { return 0 }
        return Double(str) ?? 0
    }

    func setBool(_ value: Bool, forKey key: String) {
        setString(value ? "1" : "0", forKey: key)
    }

    func getBool(forKey key: String) -> Bool {
        getString(forKey: key) == "1"
    }

    func setStringArray(_ value: [String], forKey key: String) {
        let joined = value.joined(separator: "\u{001F}")
        setString(joined, forKey: key)
    }

    func getStringArray(forKey key: String) -> [String]? {
        guard let str = getString(forKey: key), !str.isEmpty else { return nil }
        return str.components(separatedBy: "\u{001F}")
    }

    func removeValue(forKey key: String) {
        dbQueue.sync {
            var stmt: OpaquePointer?
            let sql = "DELETE FROM settings WHERE key = ?"
            guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
            defer { sqlite3_finalize(stmt) }
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            sqlite3_step(stmt)
        }
    }

    // MARK: - Helpers

    @discardableResult
    private func execute(_ sql: String) -> Bool {
        sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK
    }

    // MARK: - Migration from UserDefaults

    private func migrateFromUserDefaults() {
        let migrationKey = "sqlite_migration_complete_v1"
        guard !getBool(forKey: migrationKey) else { return }

        let collectionKeys = [
            "study_subjects", "study_sessions", "break_discipline", "distraction_events",
            "timer_presets", "homework_assignments", "class_schedule_exams",
            "class_schedule_periods", "flashcard_decks", "study_friends",
            "study_groups", "accountability_partners", "accountability_reminders",
            "weekly_study_plan_entries", "study_pet", "study_avatar"
        ]

        for key in collectionKeys {
            if let data = UserDefaults.standard.data(forKey: key) {
                dbQueue.sync {
                    var stmt: OpaquePointer?
                    let sql = "INSERT OR REPLACE INTO collections (key, data) VALUES (?, ?)"
                    guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
                    defer { sqlite3_finalize(stmt) }
                    sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
                    sqlite3_bind_blob(stmt, 2, (data as NSData).bytes, Int32(data.count), nil)
                    sqlite3_step(stmt)
                }
            }
        }

        let intKeys = ["longest_streak", "login_attempts"]
        for key in intKeys {
            let val = UserDefaults.standard.integer(forKey: key)
            if val != 0 { setInt(val, forKey: key) }
        }

        let doubleKeys = ["best_study_day_minutes", "best_study_day_date"]
        for key in doubleKeys {
            let val = UserDefaults.standard.double(forKey: key)
            if val != 0 { setDouble(val, forKey: key) }
        }

        let boolKeys = ["spotify_connected", "has_study_pet", "app_lock_enabled"]
        for key in boolKeys {
            let val = UserDefaults.standard.bool(forKey: key)
            if val { setBool(val, forKey: key) }
        }

        let stringKeys = [
            "my_friend_code", "app_language", "app_theme",
            "music_preferred_service", "user_role", "auto_lock_timeout"
        ]
        for key in stringKeys {
            if let val = UserDefaults.standard.string(forKey: key) {
                setString(val, forKey: key)
            }
        }

        if let favs = UserDefaults.standard.array(forKey: "music_favorite_ids") as? [String] {
            setStringArray(favs, forKey: "music_favorite_ids")
        }
        if let recent = UserDefaults.standard.array(forKey: "music_recent_ids") as? [String] {
            setStringArray(recent, forKey: "music_recent_ids")
        }

        if let expiry = UserDefaults.standard.object(forKey: "google_token_expiry") as? Date {
            setDouble(expiry.timeIntervalSince1970, forKey: "google_token_expiry")
        }

        if let lockoutUntil = UserDefaults.standard.object(forKey: "lockout_until") as? Date {
            setDouble(lockoutUntil.timeIntervalSince1970, forKey: "lockout_until")
        }

        if let data = UserDefaults.standard.data(forKey: "blocked_apps_selection") {
            dbQueue.sync {
                var stmt: OpaquePointer?
                let sql = "INSERT OR REPLACE INTO collections (key, data) VALUES (?, ?)"
                guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
                defer { sqlite3_finalize(stmt) }
                sqlite3_bind_text(stmt, 1, ("blocked_apps_selection" as NSString).utf8String, -1, nil)
                sqlite3_bind_blob(stmt, 2, (data as NSData).bytes, Int32(data.count), nil)
                sqlite3_step(stmt)
            }
        }

        setBool(true, forKey: migrationKey)
    }
}
