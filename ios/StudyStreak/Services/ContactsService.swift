import Foundation
import Contacts

@Observable
class ContactsService {
    static let shared = ContactsService()

    var authorizationStatus: CNAuthorizationStatus = .notDetermined
    var contacts: [DeviceContact] = []
    var isLoading: Bool = false
    var errorMessage: String?

    private init() {
        updateAuthorizationStatus()
    }

    func updateAuthorizationStatus() {
        authorizationStatus = CNContactStore.authorizationStatus(for: .contacts)
    }

    func requestAccess() async -> Bool {
        let store = CNContactStore()
        do {
            let granted = try await store.requestAccess(for: .contacts)
            updateAuthorizationStatus()
            return granted
        } catch {
            updateAuthorizationStatus()
            return false
        }
    }

    nonisolated func performFetch() throws -> [DeviceContact] {
        let store = CNContactStore()
        let keysToFetch: [CNKeyDescriptor] = [
            CNContactGivenNameKey as CNKeyDescriptor,
            CNContactFamilyNameKey as CNKeyDescriptor,
            CNContactPhoneNumbersKey as CNKeyDescriptor,
            CNContactEmailAddressesKey as CNKeyDescriptor,
            CNContactImageDataAvailableKey as CNKeyDescriptor,
            CNContactThumbnailImageDataKey as CNKeyDescriptor
        ]

        let request = CNContactFetchRequest(keysToFetch: keysToFetch)
        request.sortOrder = .givenName

        var results: [DeviceContact] = []

        try store.enumerateContacts(with: request) { contact, _ in
            let fullName = [contact.givenName, contact.familyName]
                .filter { !$0.isEmpty }
                .joined(separator: " ")

            guard !fullName.isEmpty else { return }

            let deviceContact = DeviceContact(
                identifier: contact.identifier,
                fullName: fullName,
                givenName: contact.givenName,
                phoneNumber: contact.phoneNumbers.first?.value.stringValue,
                email: contact.emailAddresses.first?.value as String?,
                thumbnailData: contact.thumbnailImageData
            )
            results.append(deviceContact)
        }

        return results
    }

    func fetchContacts() async {
        guard authorizationStatus == .authorized else { return }

        isLoading = true
        errorMessage = nil

        do {
            let fetched = try performFetch()
            contacts = fetched
        } catch {
            errorMessage = "Unable to load contacts."
        }

        isLoading = false
    }

    func searchContacts(query: String) -> [DeviceContact] {
        guard !query.isEmpty else { return contacts }
        return contacts.filter { $0.fullName.localizedStandardContains(query) }
    }
}
