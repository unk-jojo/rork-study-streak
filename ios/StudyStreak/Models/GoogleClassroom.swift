import Foundation

nonisolated struct GCCourse: Identifiable, Codable, Sendable, Hashable {
    let id: String
    let name: String
    let section: String?
    let descriptionHeading: String?
    let description: String?
    let room: String?
    let courseState: String?
    let alternateLink: String?
    let ownerId: String?
    let enrollmentCode: String?
    let guardiansEnabled: Bool?
    let creationTime: String?
    let updateTime: String?

    var isActive: Bool {
        courseState == "ACTIVE"
    }
}

nonisolated struct GCCourseWork: Identifiable, Codable, Sendable, Hashable {
    let id: String
    let courseId: String
    let title: String
    let description: String?
    let state: String?
    let alternateLink: String?
    let dueDate: GCDate?
    let dueTime: GCTimeOfDay?
    let workType: String?
    let maxPoints: Double?
    let creationTime: String?
    let updateTime: String?
    let materials: [GCMaterialItem]?
    let topicId: String?

    var isPublished: Bool {
        state == "PUBLISHED"
    }

    var formattedDueDate: String? {
        guard let dueDate else { return nil }
        guard let year = dueDate.year, let month = dueDate.month, let day = dueDate.day else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        if let dueTime, let hours = dueTime.hours {
            components.hour = hours
            components.minute = dueTime.minutes ?? 0
        }
        guard let date = Calendar.current.date(from: components) else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = dueTime?.hours != nil ? .short : .none
        return formatter.string(from: date)
    }

    var dueAsDate: Date? {
        guard let dueDate else { return nil }
        guard let year = dueDate.year, let month = dueDate.month, let day = dueDate.day else { return nil }
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        if let dueTime, let hours = dueTime.hours {
            components.hour = hours
            components.minute = dueTime.minutes ?? 0
        }
        return Calendar.current.date(from: components)
    }
}

nonisolated struct GCDate: Codable, Sendable, Hashable {
    let year: Int?
    let month: Int?
    let day: Int?
}

nonisolated struct GCTimeOfDay: Codable, Sendable, Hashable {
    let hours: Int?
    let minutes: Int?
    let seconds: Int?
    let nanos: Int?
}

nonisolated struct GCCoursesResponse: Codable, Sendable {
    let courses: [GCCourse]?
    let nextPageToken: String?
}

nonisolated struct GCCourseWorkResponse: Codable, Sendable {
    let courseWork: [GCCourseWork]?
    let nextPageToken: String?
}

nonisolated struct GCTopic: Identifiable, Codable, Sendable, Hashable {
    let courseId: String
    let topicId: String
    let name: String
    let updateTime: String?

    var id: String { topicId }
}

nonisolated struct GCTopicsResponse: Codable, Sendable {
    let topic: [GCTopic]?
    let nextPageToken: String?
}

nonisolated struct GCCourseMaterial: Identifiable, Codable, Sendable, Hashable {
    let courseId: String?
    let title: String?
    let description: String?
    let alternateLink: String?
    let creationTime: String?
    let topicId: String?
    let state: String?
    let materials: [GCMaterialItem]?

    private let _stableId: String = UUID().uuidString

    var id: String { alternateLink ?? (title ?? _stableId) }

    enum CodingKeys: String, CodingKey {
        case courseId, title, description, alternateLink, creationTime, topicId, state, materials
    }
}

nonisolated struct GCMaterialItem: Codable, Sendable, Hashable {
    let driveFile: GCDriveFile?
    let youtubeVideo: GCYouTubeVideo?
    let link: GCLink?
    let form: GCForm?
}

nonisolated struct GCDriveFile: Codable, Sendable, Hashable {
    let driveFile: GCDriveFileDetail?
}

nonisolated struct GCDriveFileDetail: Codable, Sendable, Hashable {
    let id: String?
    let title: String?
    let alternateLink: String?
    let thumbnailUrl: String?
}

nonisolated struct GCYouTubeVideo: Codable, Sendable, Hashable {
    let id: String?
    let title: String?
    let alternateLink: String?
    let thumbnailUrl: String?
}

nonisolated struct GCLink: Codable, Sendable, Hashable {
    let url: String?
    let title: String?
    let thumbnailUrl: String?
}

nonisolated struct GCForm: Codable, Sendable, Hashable {
    let formUrl: String?
    let responseUrl: String?
    let title: String?
    let thumbnailUrl: String?
}

nonisolated struct GCCourseMaterialsResponse: Codable, Sendable {
    let courseWorkMaterial: [GCCourseMaterial]?
    let nextPageToken: String?
}

nonisolated struct GCTokenResponse: Codable, Sendable {
    let access_token: String
    let expires_in: Int
    let token_type: String
    let scope: String?
    let refresh_token: String?
}

nonisolated struct GCActivityItem: Identifiable, Sendable {
    let id: String
    let type: ActivityType
    let title: String
    let subtitle: String?
    let courseName: String
    let courseId: String
    let date: Date?
    let icon: String
    let color: String
    let alternateLink: String?

    nonisolated enum ActivityType: Sendable {
        case assignment
        case announcement
        case material
        case gradeReturned
    }
}
