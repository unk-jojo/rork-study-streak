import Foundation

nonisolated struct GCAnnouncement: Identifiable, Codable, Sendable {
    let id: String
    let courseId: String
    let text: String
    let creationTime: String?
    let updateTime: String?
    let creatorUserId: String?
    let alternateLink: String?

    var formattedDate: String? {
        guard let creationTime else { return nil }
        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = isoFormatter.date(from: creationTime) ?? ISO8601DateFormatter().date(from: creationTime) else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

nonisolated struct GCAnnouncementsResponse: Codable, Sendable {
    let announcements: [GCAnnouncement]?
    let nextPageToken: String?
}

nonisolated struct GCStudentSubmission: Identifiable, Codable, Sendable {
    let id: String
    let courseId: String
    let courseWorkId: String
    let userId: String?
    let state: String?
    let assignedGrade: Double?
    let alternateLink: String?
    let late: Bool?

    var stateLabel: String {
        switch state {
        case "TURNED_IN": return "Turned In"
        case "RETURNED": return "Graded"
        case "CREATED": return "Assigned"
        case "NEW": return "Not Started"
        case "RECLAIMED_BY_STUDENT": return "Reclaimed"
        default: return state ?? "Unknown"
        }
    }

    var isCompleted: Bool {
        state == "TURNED_IN" || state == "RETURNED"
    }
}

nonisolated struct GCSubmissionsResponse: Codable, Sendable {
    let studentSubmissions: [GCStudentSubmission]?
    let nextPageToken: String?
}
