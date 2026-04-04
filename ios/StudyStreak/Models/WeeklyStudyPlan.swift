import Foundation

nonisolated struct StudyPlanEntry: Identifiable, Codable, Sendable {
    var id: UUID
    var weekday: Weekday
    var subjectId: UUID
    var startTime: Date
    var durationMinutes: Int
    var notes: String
    var isCompleted: Bool

    init(id: UUID = UUID(), weekday: Weekday, subjectId: UUID, startTime: Date = Date(), durationMinutes: Int = 60, notes: String = "", isCompleted: Bool = false) {
        self.id = id
        self.weekday = weekday
        self.subjectId = subjectId
        self.startTime = startTime
        self.durationMinutes = durationMinutes
        self.notes = notes
        self.isCompleted = isCompleted
    }
}
