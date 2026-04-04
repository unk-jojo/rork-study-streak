import SwiftUI
import UIKit
import Contacts

struct ContactsPickerView: View {
    @State private var contactsService = ContactsService.shared
    @State private var searchText: String = ""
    @State private var selectedContacts: Set<String> = []
    @Environment(\.dismiss) private var dismiss

    let onImport: ([DeviceContact]) -> Void

    private var displayedContacts: [DeviceContact] {
        contactsService.searchContacts(query: searchText)
    }

    private var groupedContacts: [(String, [DeviceContact])] {
        let grouped = Dictionary(grouping: displayedContacts) { contact in
            String(contact.fullName.prefix(1)).uppercased()
        }
        return grouped.sorted { $0.key < $1.key }
    }

    var body: some View {
        NavigationStack {
            Group {
                switch contactsService.authorizationStatus {
                case .authorized:
                    contactsList
                case .notDetermined:
                    requestAccessView
                case .denied, .restricted:
                    deniedAccessView
                @unknown default:
                    requestAccessView
                }
            }
            .navigationTitle("Import Contacts")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    if contactsService.authorizationStatus == .authorized && !selectedContacts.isEmpty {
                        Button("Add (\(selectedContacts.count))") {
                            let selected = contactsService.contacts.filter { selectedContacts.contains($0.id) }
                            onImport(selected)
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                }
            }
        }
    }

    private var contactsList: some View {
        Group {
            if contactsService.isLoading {
                VStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                    Text("Loading contacts...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if displayedContacts.isEmpty && !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
            } else if contactsService.contacts.isEmpty {
                ContentUnavailableView(
                    "No Contacts",
                    systemImage: "person.crop.circle.badge.xmark",
                    description: Text("Your contacts list is empty.")
                )
            } else {
                List {
                    if !selectedContacts.isEmpty {
                        Section {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                    ForEach(contactsService.contacts.filter({ selectedContacts.contains($0.id) })) { contact in
                                        selectedContactChip(contact)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                            .contentMargins(.horizontal, 0)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                        }
                    }

                    ForEach(groupedContacts, id: \.0) { letter, contacts in
                        Section(header: Text(letter)) {
                            ForEach(contacts) { contact in
                                ContactRow(
                                    contact: contact,
                                    isSelected: selectedContacts.contains(contact.id)
                                ) {
                                    toggleSelection(contact)
                                }
                            }
                        }
                    }
                }
                .searchable(text: $searchText, prompt: "Search contacts")
            }
        }
        .task {
            if contactsService.contacts.isEmpty {
                await contactsService.fetchContacts()
            }
        }
    }

    private func selectedContactChip(_ contact: DeviceContact) -> some View {
        VStack(spacing: 4) {
            ZStack {
                contactAvatar(contact, size: 40)

                Button {
                    toggleSelection(contact)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(.white, .gray)
                }
                .offset(x: 14, y: -14)
            }

            Text(contact.givenName.isEmpty ? contact.fullName : contact.givenName)
                .font(.caption2)
                .lineLimit(1)
                .frame(width: 52)
        }
    }

    private var requestAccessView: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.crop.circle.badge.questionmark")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .symbolEffect(.pulse)

            Text("Access Your Contacts")
                .font(.title3.bold())

            Text("Import friends from your contacts to study together. We only read names and phone numbers.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                Task {
                    let granted = await contactsService.requestAccess()
                    if granted {
                        await contactsService.fetchContacts()
                    }
                }
            } label: {
                Label("Allow Access", systemImage: "lock.open.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange)
                    .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var deniedAccessView: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.crop.circle.badge.exclamationmark")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Contacts Access Denied")
                .font(.title3.bold())

            Text("To import friends from your contacts, enable access in Settings.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Label("Open Settings", systemImage: "gear")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(.secondaryLabel))
                    .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func toggleSelection(_ contact: DeviceContact) {
        if selectedContacts.contains(contact.id) {
            selectedContacts.remove(contact.id)
        } else {
            selectedContacts.insert(contact.id)
        }
    }

    @ViewBuilder
    private func contactAvatar(_ contact: DeviceContact, size: CGFloat) -> some View {
        if let data = contact.thumbnailData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else {
            Text(contact.initials)
                .font(.system(size: size * 0.36, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: size, height: size)
                .background(
                    Circle()
                        .fill(avatarColor(for: contact.fullName))
                )
        }
    }

    private func avatarColor(for name: String) -> Color {
        let colors: [Color] = [.orange, .blue, .green, .purple, .pink, .mint, .teal, .indigo]
        let index = abs(name.hashValue) % colors.count
        return colors[index]
    }
}

private struct ContactRow: View {
    let contact: DeviceContact
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button {
            onTap()
        } label: {
            HStack(spacing: 14) {
                contactAvatar

                VStack(alignment: .leading, spacing: 3) {
                    Text(contact.fullName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)

                    if let phone = contact.phoneNumber {
                        Text(phone)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if let email = contact.email {
                        Text(email)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .orange : .secondary)
            }
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    @ViewBuilder
    private var contactAvatar: some View {
        if let data = contact.thumbnailData, let uiImage = UIImage(data: data) {
            Image(uiImage: uiImage)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 40, height: 40)
                .clipShape(Circle())
        } else {
            Text(contact.initials)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(
                    Circle()
                        .fill(avatarColor)
                )
        }
    }

    private var avatarColor: Color {
        let colors: [Color] = [.orange, .blue, .green, .purple, .pink, .mint, .teal, .indigo]
        let index = abs(contact.fullName.hashValue) % colors.count
        return colors[index]
    }
}
