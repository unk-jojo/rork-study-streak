import Foundation

nonisolated struct DeviceContact: Identifiable, Sendable {
    let id: String
    let fullName: String
    let givenName: String
    let phoneNumber: String?
    let email: String?
    let thumbnailData: Data?

    init(identifier: String, fullName: String, givenName: String, phoneNumber: String?, email: String?, thumbnailData: Data?) {
        self.id = identifier
        self.fullName = fullName
        self.givenName = givenName
        self.phoneNumber = phoneNumber
        self.email = email
        self.thumbnailData = thumbnailData
    }

    var initials: String {
        let parts = fullName.components(separatedBy: " ")
        let first = parts.first?.prefix(1) ?? ""
        let last = parts.count > 1 ? parts.last?.prefix(1) ?? "" : ""
        return "\(first)\(last)".uppercased()
    }
}
