import Foundation

nonisolated struct DistractionEvent: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var sessionId: UUID
    var date: Date
    var type: DistractionType
    var durationSeconds: Int

    init(id: UUID = UUID(), sessionId: UUID, date: Date = Date(), type: DistractionType, durationSeconds: Int = 0) {
        self.id = id
        self.sessionId = sessionId
        self.date = date
        self.type = type
        self.durationSeconds = durationSeconds
    }

    nonisolated enum DistractionType: String, Codable, Sendable {
        case appLeft = "Left App"
        case sessionPaused = "Paused Session"
        case focusBroken = "Focus Broken"
    }
}
