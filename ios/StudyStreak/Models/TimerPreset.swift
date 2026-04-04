import Foundation

nonisolated struct TimerPreset: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var minutes: Int
    var iconName: String
    var isFavorite: Bool

    init(id: UUID = UUID(), name: String, minutes: Int, iconName: String = "timer", isFavorite: Bool = false) {
        self.id = id
        self.name = name
        self.minutes = minutes
        self.iconName = iconName
        self.isFavorite = isFavorite
    }

    var formattedDuration: String {
        if minutes >= 60 {
            let hours = minutes / 60
            let mins = minutes % 60
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(minutes)m"
    }

    static let quickPresets: [TimerPreset] = [
        TimerPreset(name: "Quick Focus", minutes: 15, iconName: "bolt.fill"),
        TimerPreset(name: "Standard", minutes: 25, iconName: "brain.head.profile.fill"),
        TimerPreset(name: "Deep Work", minutes: 45, iconName: "flame.fill"),
        TimerPreset(name: "Power Hour", minutes: 60, iconName: "sparkles"),
        TimerPreset(name: "Marathon", minutes: 90, iconName: "trophy.fill"),
        TimerPreset(name: "Extended", minutes: 120, iconName: "moon.stars.fill")
    ]
}
