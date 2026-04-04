import Foundation

nonisolated struct StudySession: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var subjectId: UUID
    var date: Date
    var durationSeconds: Int

    init(id: UUID = UUID(), subjectId: UUID, date: Date = Date(), durationSeconds: Int) {
        self.id = id
        self.subjectId = subjectId
        self.date = date
        self.durationSeconds = durationSeconds
    }

    var durationMinutes: Double {
        Double(durationSeconds) / 60.0
    }
}
