import SwiftUI

@Observable
class LocalizationManager {
    private let database = DatabaseService.shared
    private let asyncStorage = AsyncStorageService.shared

    var currentLanguage: AppLanguage {
        didSet {
            database.setString(currentLanguage.rawValue, forKey: "app_language")
            Task { await asyncStorage.setItem("pref_language", value: currentLanguage.rawValue) }
        }
    }

    init() {
        let db = DatabaseService.shared
        let stored = db.getString(forKey: "app_language") ?? AppLanguage.english.rawValue
        currentLanguage = AppLanguage(rawValue: stored) ?? .english
    }

    func localized(_ key: String) -> String {
        let table = LocalizedStrings.strings[currentLanguage] ?? LocalizedStrings.strings[.english]!
        return table[key] ?? key
    }

    nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
        case english = "en"
        case spanish = "es"
        case french = "fr"
        case german = "de"
        case portuguese = "pt"
        case arabic = "ar"
        case chinese = "zh"
        case japanese = "ja"
        case korean = "ko"
        case hindi = "hi"
        case italian = "it"
        case turkish = "tr"
        case russian = "ru"
        case indonesian = "id"
        case vietnamese = "vi"
        case thai = "th"
        case polish = "pl"
        case dutch = "nl"
        case swedish = "sv"
        case ukrainian = "uk"

        nonisolated var id: String { rawValue }

        var displayName: String {
            switch self {
            case .english: return "English"
            case .spanish: return "Español"
            case .french: return "Français"
            case .german: return "Deutsch"
            case .portuguese: return "Português"
            case .arabic: return "العربية"
            case .chinese: return "中文"
            case .japanese: return "日本語"
            case .korean: return "한국어"
            case .hindi: return "हिन्दी"
            case .italian: return "Italiano"
            case .turkish: return "Türkçe"
            case .russian: return "Русский"
            case .indonesian: return "Bahasa Indonesia"
            case .vietnamese: return "Tiếng Việt"
            case .thai: return "ไทย"
            case .polish: return "Polski"
            case .dutch: return "Nederlands"
            case .swedish: return "Svenska"
            case .ukrainian: return "Українська"
            }
        }

        var flag: String {
            switch self {
            case .english: return "🇺🇸"
            case .spanish: return "🇪🇸"
            case .french: return "🇫🇷"
            case .german: return "🇩🇪"
            case .portuguese: return "🇧🇷"
            case .arabic: return "🇸🇦"
            case .chinese: return "🇨🇳"
            case .japanese: return "🇯🇵"
            case .korean: return "🇰🇷"
            case .hindi: return "🇮🇳"
            case .italian: return "🇮🇹"
            case .turkish: return "🇹🇷"
            case .russian: return "🇷🇺"
            case .indonesian: return "🇮🇩"
            case .vietnamese: return "🇻🇳"
            case .thai: return "🇹🇭"
            case .polish: return "🇵🇱"
            case .dutch: return "🇳🇱"
            case .swedish: return "🇸🇪"
            case .ukrainian: return "🇺🇦"
            }
        }

        var englishName: String {
            switch self {
            case .english: return "English"
            case .spanish: return "Spanish"
            case .french: return "French"
            case .german: return "German"
            case .portuguese: return "Portuguese"
            case .arabic: return "Arabic"
            case .chinese: return "Chinese"
            case .japanese: return "Japanese"
            case .korean: return "Korean"
            case .hindi: return "Hindi"
            case .italian: return "Italian"
            case .turkish: return "Turkish"
            case .russian: return "Russian"
            case .indonesian: return "Indonesian"
            case .vietnamese: return "Vietnamese"
            case .thai: return "Thai"
            case .polish: return "Polish"
            case .dutch: return "Dutch"
            case .swedish: return "Swedish"
            case .ukrainian: return "Ukrainian"
            }
        }

        var isRTL: Bool {
            self == .arabic
        }
    }
}
