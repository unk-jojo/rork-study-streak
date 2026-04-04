import Foundation

nonisolated struct GCStudent: Identifiable, Codable, Sendable {
    let courseId: String
    let userId: String
    let profile: GCUserProfile?

    var id: String { userId }
}

nonisolated struct GCUserProfile: Codable, Sendable {
    let id: String
    let name: GCName?
    let emailAddress: String?
    let photoUrl: String?
}

nonisolated struct GCName: Codable, Sendable {
    let givenName: String?
    let familyName: String?
    let fullName: String?
}

nonisolated struct GCStudentsResponse: Codable, Sendable {
    let students: [GCStudent]?
    let nextPageToken: String?
}

nonisolated struct GCTeacher: Identifiable, Codable, Sendable {
    let courseId: String
    let userId: String
    let profile: GCUserProfile?

    var id: String { userId }
}

nonisolated struct GCTeachersResponse: Codable, Sendable {
    let teachers: [GCTeacher]?
    let nextPageToken: String?
}

nonisolated struct GCUserProfileResponse: Codable, Sendable {
    let id: String
    let name: GCName?
    let emailAddress: String?
    let photoUrl: String?
}

nonisolated enum UserRole: String, CaseIterable, Sendable {
    case student = "Student"
    case teacher = "Teacher"
}

nonisolated struct StudentPerformance: Identifiable, Sendable {
    let studentId: String
    let name: String
    let email: String?
    let photoUrl: String?
    let courseName: String
    let courseId: String
    let totalAssignments: Int
    let submittedCount: Int
    let gradedCount: Int
    let averageGrade: Double?
    let missingCount: Int
    let lateCount: Int

    var id: String { "\(studentId)-\(courseId)" }

    var completionRate: Double {
        guard totalAssignments > 0 else { return 1.0 }
        return Double(submittedCount) / Double(totalAssignments)
    }

    var isStruggling: Bool {
        let lowGrade = (averageGrade ?? 100) < 70
        let manyMissing = completionRate < 0.6
        let tooManyLate = totalAssignments > 0 && Double(lateCount) / Double(totalAssignments) > 0.4
        return lowGrade || manyMissing || tooManyLate
    }

    var atRisk: Bool {
        let veryLowGrade = (averageGrade ?? 100) < 50
        let mostMissing = completionRate < 0.4
        return veryLowGrade || mostMissing
    }

    var statusColor: String {
        if atRisk { return "red" }
        if isStruggling { return "orange" }
        return "green"
    }
}
