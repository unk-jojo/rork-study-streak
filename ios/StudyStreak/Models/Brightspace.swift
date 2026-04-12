import Foundation

nonisolated struct BSCourse: Identifiable, Codable, Sendable, Hashable {
    let orgUnitId: Int
    let name: String
    let code: String?
    let startDate: String?
    let endDate: String?
    let isActive: Bool?
    let courseTemplate: BSOrgUnitInfo?
    let semester: BSOrgUnitInfo?
    let department: BSOrgUnitInfo?

    var id: String { "\(orgUnitId)" }

    var displayCode: String {
        code ?? ""
    }
}

nonisolated struct BSOrgUnitInfo: Codable, Sendable, Hashable {
    let id: Int?
    let name: String?
    let code: String?
}

nonisolated struct BSMyEnrollment: Identifiable, Codable, Sendable, Hashable {
    let orgUnit: BSEnrollmentOrgUnit
    let access: BSAccess?
    let completion: BSCompletion?

    var id: Int { orgUnit.id }
}

nonisolated struct BSEnrollmentOrgUnit: Codable, Sendable, Hashable {
    let id: Int
    let type: BSOrgUnitType?
    let name: String
    let code: String?
    let homeUrl: String?
    let imageUrl: String?

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case type = "Type"
        case name = "Name"
        case code = "Code"
        case homeUrl = "HomeUrl"
        case imageUrl = "ImageUrl"
    }
}

nonisolated struct BSOrgUnitType: Codable, Sendable, Hashable {
    let id: Int
    let code: String?
    let name: String?

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case code = "Code"
        case name = "Name"
    }
}

nonisolated struct BSAccess: Codable, Sendable, Hashable {
    let isActive: Bool?
    let startDate: String?
    let endDate: String?
    let canAccess: Bool?
    let classlListRoleName: String?
    let lastAccessed: String?

    enum CodingKeys: String, CodingKey {
        case isActive = "IsActive"
        case startDate = "StartDate"
        case endDate = "EndDate"
        case canAccess = "CanAccess"
        case classlListRoleName = "ClasslistRoleName"
        case lastAccessed = "LastAccessed"
    }
}

nonisolated struct BSCompletion: Codable, Sendable, Hashable {
    let completedDate: String?
    let completionDate: String?
    let expiryDate: String?

    enum CodingKeys: String, CodingKey {
        case completedDate = "CompletedDate"
        case completionDate = "CompletionDate"
        case expiryDate = "ExpiryDate"
    }
}

nonisolated struct BSMyEnrollmentsResponse: Codable, Sendable {
    let items: [BSMyEnrollment]?
    let pagingInfo: BSPagingInfo?

    enum CodingKeys: String, CodingKey {
        case items = "Items"
        case pagingInfo = "PagingInfo"
    }
}

nonisolated struct BSPagingInfo: Codable, Sendable {
    let bookmark: String?
    let hasMoreItems: Bool?

    enum CodingKeys: String, CodingKey {
        case bookmark = "Bookmark"
        case hasMoreItems = "HasMoreItems"
    }
}

nonisolated struct BSGradeObject: Identifiable, Codable, Sendable {
    let gradeObjectId: Int?
    let name: String?
    let gradeType: String?
    let categoryId: Int?
    let maxPoints: Double?
    let weight: Double?
    let description: BSRichText?

    var id: Int { gradeObjectId ?? 0 }

    enum CodingKeys: String, CodingKey {
        case gradeObjectId = "GradeObjectId"
        case name = "Name"
        case gradeType = "GradeType"
        case categoryId = "CategoryId"
        case maxPoints = "MaxPoints"
        case weight = "Weight"
        case description = "Description"
    }
}

nonisolated struct BSRichText: Codable, Sendable {
    let text: String?
    let html: String?

    enum CodingKeys: String, CodingKey {
        case text = "Text"
        case html = "Html"
    }
}

nonisolated struct BSGradeValue: Identifiable, Codable, Sendable {
    let gradeObjectIdentifier: Int?
    let gradeObjectName: String?
    let gradeObjectType: Int?
    let gradeObjectTypeName: String?
    let pointsNumerator: Double?
    let pointsDenominator: Double?
    let weightedNumerator: Double?
    let weightedDenominator: Double?
    let displayedGrade: String?

    var id: Int { gradeObjectIdentifier ?? 0 }

    var percentage: Double? {
        guard let num = pointsNumerator, let den = pointsDenominator, den > 0 else { return nil }
        return (num / den) * 100
    }

    enum CodingKeys: String, CodingKey {
        case gradeObjectIdentifier = "GradeObjectIdentifier"
        case gradeObjectName = "GradeObjectName"
        case gradeObjectType = "GradeObjectType"
        case gradeObjectTypeName = "GradeObjectTypeName"
        case pointsNumerator = "PointsNumerator"
        case pointsDenominator = "PointsDenominator"
        case weightedNumerator = "WeightedNumerator"
        case weightedDenominator = "WeightedDenominator"
        case displayedGrade = "DisplayedGrade"
    }
}

nonisolated struct BSGradeValuesResponse: Codable, Sendable {
    let objects: [BSGradeValue]?
    let next: String?

    enum CodingKeys: String, CodingKey {
        case objects = "Objects"
        case next = "Next"
    }
}

nonisolated struct BSDropboxFolder: Identifiable, Codable, Sendable {
    let id: Int
    let categoryId: Int?
    let name: String
    let instructions: BSRichText?
    let dueDate: String?
    let isHidden: Bool?

    var formattedDueDate: String? {
        guard let dueDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = iso.date(from: dueDate) ?? ISO8601DateFormatter().date(from: dueDate) else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var dueAsDate: Date? {
        guard let dueDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: dueDate) ?? ISO8601DateFormatter().date(from: dueDate)
    }

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case categoryId = "CategoryId"
        case name = "Name"
        case instructions = "Instructions"
        case dueDate = "DueDate"
        case isHidden = "IsHidden"
    }
}

nonisolated struct BSNewsItem: Identifiable, Codable, Sendable {
    let id: Int
    let title: String?
    let body: BSRichText?
    let startDate: String?
    let endDate: String?
    let isGlobal: Bool?
    let isPublished: Bool?
    let createdDate: String?

    var formattedDate: String? {
        guard let createdDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = iso.date(from: createdDate) ?? ISO8601DateFormatter().date(from: createdDate) else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case title = "Title"
        case body = "Body"
        case startDate = "StartDate"
        case endDate = "EndDate"
        case isGlobal = "IsGlobal"
        case isPublished = "IsPublished"
        case createdDate = "CreatedDate"
    }
}

nonisolated struct BSWhoAmIResponse: Codable, Sendable {
    let identifier: String
    let firstName: String?
    let lastName: String?
    let uniqueName: String?
    let profileIdentifier: String?

    var displayName: String {
        let parts = [firstName, lastName].compactMap { $0 }.filter { !$0.isEmpty }
        return parts.isEmpty ? (uniqueName ?? "User") : parts.joined(separator: " ")
    }

    enum CodingKeys: String, CodingKey {
        case identifier = "Identifier"
        case firstName = "FirstName"
        case lastName = "LastName"
        case uniqueName = "UniqueName"
        case profileIdentifier = "ProfileIdentifier"
    }
}

nonisolated struct BSTokenResponse: Codable, Sendable {
    let access_token: String
    let expires_in: Int
    let token_type: String
    let scope: String?
    let refresh_token: String?
}

nonisolated struct BSContentModule: Identifiable, Codable, Sendable {
    let id: Int
    let title: String?
    let shortTitle: String?
    let type: Int?
    let description: BSRichText?
    let modules: [BSContentModule]?
    let topics: [BSContentTopic]?
    let lastModifiedDate: String?

    var formattedLastModified: String? {
        guard let lastModifiedDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = iso.date(from: lastModifiedDate) ?? ISO8601DateFormatter().date(from: lastModifiedDate) else { return nil }
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter.localizedString(for: date, relativeTo: Date())
    }

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case title = "Title"
        case shortTitle = "ShortTitle"
        case type = "Type"
        case description = "Description"
        case modules = "Modules"
        case topics = "Topics"
        case lastModifiedDate = "LastModifiedDate"
    }
}

nonisolated struct BSContentTopic: Identifiable, Codable, Sendable {
    let id: Int
    let title: String?
    let topicType: Int?
    let url: String?
    let startDate: String?
    let endDate: String?
    let isHidden: Bool?
    let isLocked: Bool?
    let unread: Bool?
    let lastModifiedDate: String?

    var typeLabel: String {
        switch topicType {
        case 1: return "File"
        case 3: return "Link"
        case 5: return "Tool"
        default: return "Content"
        }
    }

    var typeIcon: String {
        switch topicType {
        case 1: return "doc.fill"
        case 3: return "link"
        case 5: return "wrench.fill"
        default: return "doc.text.fill"
        }
    }

    enum CodingKeys: String, CodingKey {
        case id = "Id"
        case title = "Title"
        case topicType = "TopicType"
        case url = "Url"
        case startDate = "StartDate"
        case endDate = "EndDate"
        case isHidden = "IsHidden"
        case isLocked = "IsLocked"
        case unread = "Unread"
        case lastModifiedDate = "LastModifiedDate"
    }
}

nonisolated struct BSDiscussionForum: Identifiable, Codable, Sendable {
    let forumId: Int
    let name: String?
    let description: BSRichText?
    let isHidden: Bool?
    let isLocked: Bool?
    let topics: [BSDiscussionTopic]?

    var id: Int { forumId }

    enum CodingKeys: String, CodingKey {
        case forumId = "ForumId"
        case name = "Name"
        case description = "Description"
        case isHidden = "IsHidden"
        case isLocked = "IsLocked"
        case topics = "Topics"
    }
}

nonisolated struct BSDiscussionTopic: Identifiable, Codable, Sendable {
    let topicId: Int
    let forumId: Int?
    let name: String?
    let description: BSRichText?
    let isHidden: Bool?
    let isLocked: Bool?
    let startDate: String?
    let endDate: String?

    var id: Int { topicId }

    enum CodingKeys: String, CodingKey {
        case topicId = "TopicId"
        case forumId = "ForumId"
        case name = "Name"
        case description = "Description"
        case isHidden = "IsHidden"
        case isLocked = "IsLocked"
        case startDate = "StartDate"
        case endDate = "EndDate"
    }
}

nonisolated struct BSCalendarEvent: Identifiable, Codable, Sendable {
    let calendarEventId: Int
    let title: String?
    let description: String?
    let startDateTime: String?
    let endDateTime: String?
    let orgUnitId: Int?
    let orgUnitName: String?

    var id: Int { calendarEventId }

    var startAsDate: Date? {
        guard let startDateTime else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: startDateTime) ?? ISO8601DateFormatter().date(from: startDateTime)
    }

    var endAsDate: Date? {
        guard let endDateTime else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: endDateTime) ?? ISO8601DateFormatter().date(from: endDateTime)
    }

    var formattedStart: String? {
        guard let date = startAsDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    enum CodingKeys: String, CodingKey {
        case calendarEventId = "CalendarEventId"
        case title = "Title"
        case description = "Description"
        case startDateTime = "StartDateTime"
        case endDateTime = "EndDateTime"
        case orgUnitId = "OrgUnitId"
        case orgUnitName = "OrgUnitName"
    }
}

struct BSWeekDay {
    let date: Date
    let assignments: [BSDropboxFolder]
    let courseNames: [String]

    var dayLabel: String {
        let cal = Calendar.current
        if cal.isDateInToday(date) { return "Today" }
        if cal.isDateInTomorrow(date) { return "Tmrw" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    var dayNumber: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    var isToday: Bool {
        Calendar.current.isDateInToday(date)
    }
}

struct BSWhatIfGrade: Identifiable {
    let id: UUID = UUID()
    let gradeObjectId: Int
    let originalNumerator: Double?
    let originalDenominator: Double?
    var whatIfNumerator: Double
    var whatIfDenominator: Double
    let name: String

    var percentage: Double {
        guard whatIfDenominator > 0 else { return 0 }
        return (whatIfNumerator / whatIfDenominator) * 100
    }

    var hasChanged: Bool {
        whatIfNumerator != (originalNumerator ?? 0) || whatIfDenominator != (originalDenominator ?? 0)
    }
}

struct BSGradeTrend: Identifiable {
    let id: Int
    let name: String
    let percentage: Double
    let index: Int
}

struct BSGradeChartItem: Identifiable {
    let index: Int
    let name: String
    let percentage: Double
    var id: Int { index }
}

nonisolated enum BSAssignmentStatus: Sendable {
    case upcoming
    case dueSoon
    case dueToday
    case overdue
    case submitted
    case noDate

    var label: String {
        switch self {
        case .upcoming: return "Upcoming"
        case .dueSoon: return "Due Soon"
        case .dueToday: return "Due Today"
        case .overdue: return "Overdue"
        case .submitted: return "Submitted"
        case .noDate: return "No Due Date"
        }
    }

    var color: String {
        switch self {
        case .upcoming: return "blue"
        case .dueSoon: return "orange"
        case .dueToday: return "red"
        case .overdue: return "red"
        case .submitted: return "green"
        case .noDate: return "gray"
        }
    }
}

nonisolated struct BSQuiz: Identifiable, Codable, Sendable {
    let quizId: Int
    let name: String?
    let isActive: Bool?
    let sortOrder: Int?
    let dueDate: String?
    let startDate: String?
    let endDate: String?
    let description: BSRichText?
    let hasAttemptLimit: Bool?
    let attemptLimit: Int?
    let timeLimitValue: Int?
    let timeLimitEnforced: Bool?

    var id: Int { quizId }

    var dueAsDate: Date? {
        guard let dueDate else { return nil }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: dueDate) ?? ISO8601DateFormatter().date(from: dueDate)
    }

    var formattedDueDate: String? {
        guard let date = dueAsDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var timeLimitLabel: String? {
        guard let mins = timeLimitValue, mins > 0 else { return nil }
        if mins >= 60 {
            let h = mins / 60
            let m = mins % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(mins)m"
    }

    enum CodingKeys: String, CodingKey {
        case quizId = "QuizId"
        case name = "Name"
        case isActive = "IsActive"
        case sortOrder = "SortOrder"
        case dueDate = "DueDate"
        case startDate = "StartDate"
        case endDate = "EndDate"
        case description = "Description"
        case hasAttemptLimit = "HasAttemptLimit"
        case attemptLimit = "AttemptsAllowed"
        case timeLimitValue = "TimeLimitValue"
        case timeLimitEnforced = "TimeLimitEnforced"
    }
}

nonisolated struct BSAPIVersion: Codable, Sendable {
    let productCode: String?
    let latestVersion: String?
    let supportedVersions: [String]?

    enum CodingKeys: String, CodingKey {
        case productCode = "ProductCode"
        case latestVersion = "LatestVersion"
        case supportedVersions = "SupportedVersions"
    }
}

nonisolated struct BSQuizListResponse: Codable, Sendable {
    let objects: [BSQuiz]?
    let next: String?

    enum CodingKeys: String, CodingKey {
        case objects = "Objects"
        case next = "Next"
    }
}

struct BSGradeGoal {
    var targetPercentage: Double
    var courseName: String
    var orgUnitId: Int
}

nonisolated enum BrightspaceError: Error, LocalizedError, Sendable {
    case notSignedIn
    case tokenExchangeFailed
    case tokenRefreshFailed
    case sessionExpired
    case apiFailed(String)
    case missingConfiguration
    case invalidInstitutionURL
    case oauthError(String)
    case networkError(String)
    case serverError(Int)

    nonisolated var errorDescription: String? {
        switch self {
        case .notSignedIn: return "Not signed in to Brightspace"
        case .tokenExchangeFailed: return "Failed to authenticate with Brightspace. Please try again."
        case .tokenRefreshFailed: return "Session expired. Please sign in again."
        case .sessionExpired: return "Your session has expired. Please sign in again."
        case .apiFailed(let msg): return msg.isEmpty ? "Failed to fetch data from Brightspace" : msg
        case .missingConfiguration: return "Brightspace is not configured. Enter your institution URL."
        case .invalidInstitutionURL: return "Invalid institution URL. Please check and try again."
        case .oauthError(let msg): return msg
        case .networkError(let msg): return "Network error: \(msg)"
        case .serverError(let code): return "Brightspace server error (HTTP \(code)). The server may be temporarily unavailable — please try again shortly."
        }
    }

    var isSessionError: Bool {
        switch self {
        case .sessionExpired, .notSignedIn: return true
        case .serverError: return false
        default: return false
        }
    }
}
