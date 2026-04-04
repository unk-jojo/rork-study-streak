import Foundation

nonisolated struct StudyAvatar: Codable, Sendable {
    var skinTone: AvatarSkinTone
    var hairStyle: AvatarHairStyle
    var hairColor: AvatarHairColor
    var eyeStyle: AvatarEyeStyle
    var accessory: AvatarAccessory?
    var backgroundColor: String

    nonisolated enum AvatarSkinTone: String, Codable, CaseIterable, Sendable {
        case light, medium, tan, dark, deep

        var emoji: String {
            switch self {
            case .light: return "🏻"
            case .medium: return "🏼"
            case .tan: return "🏽"
            case .dark: return "🏾"
            case .deep: return "🏿"
            }
        }
    }

    nonisolated enum AvatarHairStyle: String, Codable, CaseIterable, Sendable {
        case short, medium, long, curly, spiky, bun

        var displayName: String {
            rawValue.capitalized
        }
    }

    nonisolated enum AvatarHairColor: String, Codable, CaseIterable, Sendable {
        case black, brown, blonde, red, blue, purple, pink

        var displayName: String {
            rawValue.capitalized
        }
    }

    nonisolated enum AvatarEyeStyle: String, Codable, CaseIterable, Sendable {
        case normal, happy, cool, wink, determined

        var emoji: String {
            switch self {
            case .normal: return "👀"
            case .happy: return "😊"
            case .cool: return "😎"
            case .wink: return "😉"
            case .determined: return "🧐"
            }
        }
    }

    nonisolated enum AvatarAccessory: String, Codable, CaseIterable, Sendable {
        case glasses, headphones, hat, pencil, star

        var icon: String {
            switch self {
            case .glasses: return "eyeglasses"
            case .headphones: return "headphones"
            case .hat: return "graduationcap.fill"
            case .pencil: return "pencil"
            case .star: return "star.fill"
            }
        }

        var displayName: String {
            rawValue.capitalized
        }
    }

    static let `default` = StudyAvatar(
        skinTone: .medium,
        hairStyle: .short,
        hairColor: .brown,
        eyeStyle: .happy,
        accessory: nil,
        backgroundColor: "orange"
    )
}
