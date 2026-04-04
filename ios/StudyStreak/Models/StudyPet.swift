import Foundation

nonisolated struct StudyPet: Codable, Sendable {
    var name: String
    var species: PetSpecies
    var level: Int
    var experience: Int
    var mood: PetMood
    var hunger: Double
    var lastFedDate: Date?
    var lastStudyDate: Date?
    var totalStudyMinutesFed: Int
    var hatAccessory: PetAccessory?
    var backgroundAccessory: PetAccessory?
    var careStreak: Int
    var lastCareDate: Date?
    var happiness: Double
    var interactionCount: Int
    var totalPets: Int
    var totalPlays: Int
    var treatCount: Int

    var experienceForNextLevel: Int {
        level * 100
    }

    var levelProgress: Double {
        guard experienceForNextLevel > 0 else { return 0 }
        return Double(experience) / Double(experienceForNextLevel)
    }

    var evolutionTier: EvolutionTier {
        switch level {
        case 1...4: return .baby
        case 5...9: return .juvenile
        case 10...19: return .adult
        default: return .master
        }
    }

    var petSizeMultiplier: CGFloat {
        switch evolutionTier {
        case .baby: return 1.0
        case .juvenile: return 1.15
        case .adult: return 1.3
        case .master: return 1.45
        }
    }

    nonisolated enum EvolutionTier: String, Codable, Sendable {
        case baby
        case juvenile
        case adult
        case master

        var title: String {
            switch self {
            case .baby: return "Baby"
            case .juvenile: return "Teen"
            case .adult: return "Adult"
            case .master: return "Master"
            }
        }

        var icon: String {
            switch self {
            case .baby: return "sparkle"
            case .juvenile: return "star.fill"
            case .adult: return "star.circle.fill"
            case .master: return "crown.fill"
            }
        }

        var color: String {
            switch self {
            case .baby: return "green"
            case .juvenile: return "blue"
            case .adult: return "purple"
            case .master: return "orange"
            }
        }
    }

    nonisolated enum PetSpecies: String, Codable, CaseIterable, Sendable {
        case cat
        case dog
        case owl
        case fox
        case bunny
        case panda
        case dragon
        case penguin

        var icon: String {
            switch self {
            case .cat: return "cat.fill"
            case .dog: return "dog.fill"
            case .owl: return "bird.fill"
            case .fox: return "hare.fill"
            case .bunny: return "hare.fill"
            case .panda: return "pawprint.fill"
            case .dragon: return "flame.fill"
            case .penguin: return "snow"
            }
        }

        var emoji: String {
            switch self {
            case .cat: return "🐱"
            case .dog: return "🐶"
            case .owl: return "🦉"
            case .fox: return "🦊"
            case .bunny: return "🐰"
            case .panda: return "🐼"
            case .dragon: return "🐉"
            case .penguin: return "🐧"
            }
        }

        var displayName: String {
            switch self {
            case .cat: return "Cat"
            case .dog: return "Dog"
            case .owl: return "Owl"
            case .fox: return "Fox"
            case .bunny: return "Bunny"
            case .panda: return "Panda"
            case .dragon: return "Dragon"
            case .penguin: return "Penguin"
            }
        }

        var personality: String {
            switch self {
            case .cat: return "Independent & curious"
            case .dog: return "Loyal & energetic"
            case .owl: return "Wise & calm"
            case .fox: return "Clever & playful"
            case .bunny: return "Gentle & quick"
            case .panda: return "Chill & focused"
            case .dragon: return "Fierce & determined"
            case .penguin: return "Cool & persistent"
            }
        }
    }

    nonisolated enum PetMood: String, Codable, Sendable {
        case ecstatic
        case happy
        case content
        case neutral
        case sad
        case sleepy
        case hungry
        case playful

        var emoji: String {
            switch self {
            case .ecstatic: return "🤩"
            case .happy: return "😊"
            case .content: return "😌"
            case .neutral: return "😐"
            case .sad: return "😢"
            case .sleepy: return "😴"
            case .hungry: return "🥺"
            case .playful: return "😸"
            }
        }

        var label: String {
            switch self {
            case .ecstatic: return "Ecstatic"
            case .happy: return "Happy"
            case .content: return "Content"
            case .neutral: return "Neutral"
            case .sad: return "Sad"
            case .sleepy: return "Sleepy"
            case .hungry: return "Hungry"
            case .playful: return "Playful"
            }
        }
    }

    nonisolated enum PetAccessory: String, Codable, CaseIterable, Sendable {
        case graduationCap
        case crown
        case partyHat
        case wizardHat
        case bowtie
        case scarf
        case flowerField
        case nightSky
        case library
        case beach
        case space
        case cozyRoom

        var isHat: Bool {
            switch self {
            case .graduationCap, .crown, .partyHat, .wizardHat, .bowtie, .scarf: return true
            default: return false
            }
        }

        var displayName: String {
            switch self {
            case .graduationCap: return "Grad Cap"
            case .crown: return "Crown"
            case .partyHat: return "Party Hat"
            case .wizardHat: return "Wizard Hat"
            case .bowtie: return "Bowtie"
            case .scarf: return "Scarf"
            case .flowerField: return "Flowers"
            case .nightSky: return "Night Sky"
            case .library: return "Library"
            case .beach: return "Beach"
            case .space: return "Space"
            case .cozyRoom: return "Cozy Room"
            }
        }

        var icon: String {
            switch self {
            case .graduationCap: return "graduationcap.fill"
            case .crown: return "crown.fill"
            case .partyHat: return "party.popper"
            case .wizardHat: return "wand.and.stars"
            case .bowtie: return "bowtie"
            case .scarf: return "wind"
            case .flowerField: return "leaf.fill"
            case .nightSky: return "moon.stars.fill"
            case .library: return "books.vertical.fill"
            case .beach: return "sun.max.fill"
            case .space: return "sparkles"
            case .cozyRoom: return "lamp.desk.fill"
            }
        }

        var requiredLevel: Int {
            switch self {
            case .graduationCap: return 1
            case .flowerField: return 2
            case .crown: return 3
            case .nightSky: return 4
            case .partyHat: return 5
            case .library: return 6
            case .bowtie: return 7
            case .wizardHat: return 8
            case .scarf: return 9
            case .beach: return 10
            case .cozyRoom: return 15
            case .space: return 20
            }
        }
    }

    var speechBubbleMessage: String {
        switch mood {
        case .ecstatic:
            let messages = ["I love studying with you! 🎉", "We're unstoppable! ✨", "Best study buddy ever!", "Let's keep this streak going!"]
            return messages[abs(interactionCount) % messages.count]
        case .happy:
            let messages = ["Great job today! 📚", "I'm so happy! 😊", "Study time is the best!", "You're doing amazing!"]
            return messages[abs(interactionCount) % messages.count]
        case .content:
            let messages = ["Things are good 😌", "Ready when you are!", "Nice and cozy here"]
            return messages[abs(interactionCount) % messages.count]
        case .neutral:
            let messages = ["Hey there...", "Wanna study?", "I'm a bit bored 😐"]
            return messages[abs(interactionCount) % messages.count]
        case .sad:
            let messages = ["I miss studying... 😢", "Please come back soon", "Don't forget about me!"]
            return messages[abs(interactionCount) % messages.count]
        case .sleepy:
            let messages = ["Zzz... study... zzz 😴", "So tired without studying...", "*yawn*"]
            return messages[abs(interactionCount) % messages.count]
        case .hungry:
            let messages = ["Feed me with study! 🥺", "I'm so hungry...", "Study sessions = food!"]
            return messages[abs(interactionCount) % messages.count]
        case .playful:
            let messages = ["Let's play! 🎮", "Tap me tap me!", "I'm feeling energetic! ⚡"]
            return messages[abs(interactionCount) % messages.count]
        }
    }

    static let `default` = StudyPet(
        name: "Buddy",
        species: .cat,
        level: 1,
        experience: 0,
        mood: .happy,
        hunger: 1.0,
        lastFedDate: nil,
        lastStudyDate: nil,
        totalStudyMinutesFed: 0,
        hatAccessory: nil,
        backgroundAccessory: nil,
        careStreak: 0,
        lastCareDate: nil,
        happiness: 0.5,
        interactionCount: 0,
        totalPets: 0,
        totalPlays: 0,
        treatCount: 0
    )
}
