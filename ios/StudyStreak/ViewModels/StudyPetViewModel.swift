import SwiftUI

@Observable
class StudyPetViewModel {
    var pet: StudyPet
    var avatar: StudyAvatar
    var showLevelUp: Bool = false
    var showFeedAnimation: Bool = false
    var showEvolutionAnimation: Bool = false
    var petBounce: Int = 0
    var showSpeechBubble: Bool = false
    var currentMessage: String = ""
    var heartParticles: Int = 0
    var playParticles: Int = 0

    private let petKey = "study_pet"
    private let avatarKey = "study_avatar"
    private let hasPetKey = "has_study_pet"
    private let database = DatabaseService.shared

    var hasPet: Bool {
        database.getBool(forKey: hasPetKey)
    }

    init() {
        if let decoded = database.loadCollection(forKey: petKey, as: StudyPet.self) {
            pet = decoded
        } else {
            pet = .default
        }
        if let decoded = database.loadCollection(forKey: avatarKey, as: StudyAvatar.self) {
            avatar = decoded
        } else {
            avatar = .default
        }
        updateMood()
        updateCareStreak()
    }

    func adoptPet(name: String, species: StudyPet.PetSpecies) {
        pet = StudyPet(
            name: name,
            species: species,
            level: 1,
            experience: 0,
            mood: .happy,
            hunger: 1.0,
            lastFedDate: Date(),
            lastStudyDate: nil,
            totalStudyMinutesFed: 0,
            hatAccessory: nil,
            backgroundAccessory: nil,
            careStreak: 1,
            lastCareDate: Date(),
            happiness: 0.7,
            interactionCount: 0,
            totalPets: 0,
            totalPlays: 0,
            treatCount: 0
        )
        database.setBool(true, forKey: hasPetKey)
        savePet()
    }

    func feedWithStudy(minutes: Int) {
        let previousTier = pet.evolutionTier
        let streakBonus = min(pet.careStreak, 7)
        let xpGained = minutes * 2 + streakBonus
        pet.experience += xpGained
        pet.totalStudyMinutesFed += minutes
        pet.lastFedDate = Date()
        pet.lastStudyDate = Date()
        pet.hunger = min(pet.hunger + Double(minutes) / 60.0, 1.0)
        pet.happiness = min(pet.happiness + 0.1, 1.0)

        if pet.experience >= pet.experienceForNextLevel {
            pet.experience -= pet.experienceForNextLevel
            pet.level += 1
            showLevelUp = true

            if pet.evolutionTier != previousTier {
                showEvolutionAnimation = true
            }
        }

        showFeedAnimation = true
        recordCareActivity()
        updateMood()
        savePet()
    }

    func petThePet() {
        pet.totalPets += 1
        pet.interactionCount += 1
        pet.happiness = min(pet.happiness + 0.05, 1.0)
        heartParticles += 1
        recordCareActivity()
        triggerSpeechBubble()
        updateMood()
        savePet()
    }

    func playWithPet() {
        pet.totalPlays += 1
        pet.interactionCount += 1
        pet.happiness = min(pet.happiness + 0.08, 1.0)
        pet.experience += 5
        playParticles += 1

        if pet.experience >= pet.experienceForNextLevel {
            let previousTier = pet.evolutionTier
            pet.experience -= pet.experienceForNextLevel
            pet.level += 1
            showLevelUp = true
            if pet.evolutionTier != previousTier {
                showEvolutionAnimation = true
            }
        }

        recordCareActivity()
        triggerSpeechBubble()
        updateMood()
        savePet()
    }

    func giveTreat() {
        pet.treatCount += 1
        pet.interactionCount += 1
        pet.hunger = min(pet.hunger + 0.15, 1.0)
        pet.happiness = min(pet.happiness + 0.06, 1.0)
        pet.experience += 3
        recordCareActivity()
        triggerSpeechBubble()
        updateMood()
        savePet()
    }

    func triggerSpeechBubble() {
        currentMessage = pet.speechBubbleMessage
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            showSpeechBubble = true
        }
        Task {
            try? await Task.sleep(for: .seconds(3))
            withAnimation(.easeOut(duration: 0.3)) {
                showSpeechBubble = false
            }
        }
    }

    func updateMood() {
        let hoursSinceLastFed: Double
        if let lastFed = pet.lastFedDate {
            hoursSinceLastFed = Date().timeIntervalSince(lastFed) / 3600
        } else {
            hoursSinceLastFed = 48
        }

        if pet.hunger < 0.15 {
            pet.mood = .hungry
        } else if hoursSinceLastFed < 1 && pet.happiness > 0.8 {
            pet.mood = .ecstatic
        } else if hoursSinceLastFed < 2 && pet.hunger > 0.7 {
            pet.mood = .ecstatic
        } else if pet.happiness > 0.7 && hoursSinceLastFed < 4 {
            pet.mood = .playful
        } else if hoursSinceLastFed < 6 && pet.hunger > 0.5 {
            pet.mood = .happy
        } else if hoursSinceLastFed < 12 {
            pet.mood = .content
        } else if hoursSinceLastFed < 24 {
            pet.mood = .neutral
        } else if hoursSinceLastFed < 48 {
            pet.mood = .sad
        } else {
            pet.mood = .sleepy
        }

        pet.hunger = max(pet.hunger - hoursSinceLastFed * 0.04, 0)
        pet.happiness = max(pet.happiness - hoursSinceLastFed * 0.02, 0)
        savePet()
    }

    private func updateCareStreak() {
        guard let lastCare = pet.lastCareDate else { return }
        let calendar = Calendar.current
        let daysSinceLastCare = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastCare), to: calendar.startOfDay(for: Date())).day ?? 0
        if daysSinceLastCare > 1 {
            pet.careStreak = 0
            savePet()
        }
    }

    private func recordCareActivity() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        if let lastCare = pet.lastCareDate {
            let lastCareDay = calendar.startOfDay(for: lastCare)
            let dayDiff = calendar.dateComponents([.day], from: lastCareDay, to: today).day ?? 0
            if dayDiff == 1 {
                pet.careStreak += 1
            } else if dayDiff > 1 {
                pet.careStreak = 1
            }
        } else {
            pet.careStreak = 1
        }
        pet.lastCareDate = Date()
    }

    func equipAccessory(_ accessory: StudyPet.PetAccessory) {
        if accessory.isHat {
            pet.hatAccessory = pet.hatAccessory == accessory ? nil : accessory
        } else {
            pet.backgroundAccessory = pet.backgroundAccessory == accessory ? nil : accessory
        }
        savePet()
    }

    var unlockedAccessories: [StudyPet.PetAccessory] {
        StudyPet.PetAccessory.allCases.filter { $0.requiredLevel <= pet.level }
    }

    var lockedAccessories: [StudyPet.PetAccessory] {
        StudyPet.PetAccessory.allCases.filter { $0.requiredLevel > pet.level }
    }

    var milestones: [(title: String, description: String, achieved: Bool)] {
        [
            ("First Steps", "Adopt your first pet", hasPet),
            ("Study Buddy", "Feed your pet 10 times", pet.totalStudyMinutesFed >= 10),
            ("Loving Owner", "Pet your companion 25 times", pet.totalPets >= 25),
            ("Playful Spirit", "Play with your pet 15 times", pet.totalPlays >= 15),
            ("Dedicated Carer", "Maintain a 7-day care streak", pet.careStreak >= 7),
            ("Level 5", "Reach level 5 (Teen evolution)", pet.level >= 5),
            ("Level 10", "Reach level 10 (Adult evolution)", pet.level >= 10),
            ("Master Trainer", "Reach level 20 (Master evolution)", pet.level >= 20),
            ("Study Marathon", "Feed 500 total study minutes", pet.totalStudyMinutesFed >= 500),
            ("Best Friends", "100 total interactions", pet.interactionCount >= 100),
        ]
    }

    var achievedMilestoneCount: Int {
        milestones.filter(\.achieved).count
    }

    func saveAvatar() {
        database.saveCollection(avatar, forKey: avatarKey)
    }

    private func savePet() {
        database.saveCollection(pet, forKey: petKey)
    }
}
