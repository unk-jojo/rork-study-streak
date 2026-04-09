import Foundation

nonisolated struct BSDropboxSubmission: Identifiable, Codable, Sendable {
    let id: Int
    let submittedBy: BSSubmitter?
    let submissionDate: String?
    let comment: BSRichText?
    let files: [BSSubmissionFile]?

    var submittedDate: Date? {
        guard let submissionDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: submissionDate) ?? ISO8601DateFormatter().date(from: submissionDate)
    }

    var formattedSubmissionDate: String? {
        guard let date = submittedDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case submittedBy = "SubmittedBy"
        case submissionDate = "SubmissionDate"
        case comment = "Comment"
        case files = "Files"
    }
}

nonisolated struct BSSubmitter: Codable, Sendable {
    let identifier: String?
    let displayName: String?

    enum CodingKeys: String, CodingKey {
        case identifier = "Identifier"
        case displayName = "DisplayName"
    }
}

nonisolated struct BSSubmissionFile: Identifiable, Codable, Sendable {
    let fileId: Int
    let fileName: String?
    let size: Int?

    var id: Int { fileId }

    var formattedSize: String {
        guard let size, size > 0 else { return "" }
        if size < 1024 { return "\(size) B" }
        if size < 1024 * 1024 { return "\(size / 1024) KB" }
        return String(format: "%.1f MB", Double(size) / (1024 * 1024))
    }

    enum CodingKeys: String, CodingKey {
        case fileId = "FileId"
        case fileName = "FileName"
        case size = "Size"
    }
}
