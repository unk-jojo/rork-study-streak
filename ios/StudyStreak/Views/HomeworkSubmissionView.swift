import SwiftUI
import UniformTypeIdentifiers

struct HomeworkSubmissionView: View {
    let courseId: String
    let courseWorkId: String
    let courseWorkTitle: String
    let courseName: String
    let submission: GCStudentSubmission?
    @Bindable var viewModel: GoogleClassroomViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var linkURL: String = ""
    @State private var linkTitle: String = ""
    @State private var showDocumentPicker: Bool = false
    @State private var showTurnInConfirm: Bool = false
    @State private var showReclaimConfirm: Bool = false
    @State private var appeared: Bool = false
    @State private var selectedFileURLs: [URL] = []

    private var isTurnedIn: Bool {
        submission?.state == "TURNED_IN"
    }

    private var isReturned: Bool {
        submission?.state == "RETURNED"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    assignmentHeader
                    submissionStatusCard
                    if !isTurnedIn {
                        attachLinkSection
                        attachFileSection
                    }
                    if let error = viewModel.submissionError {
                        errorBanner(error)
                    }
                    if viewModel.submissionSuccess {
                        successBanner
                    }
                    actionButtons
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Submit Homework")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Turn In Assignment?", isPresented: $showTurnInConfirm) {
                Button("Turn In", role: .none) {
                    turnIn()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will submit your work to your teacher. You can unsubmit later if needed.")
            }
            .alert("Unsubmit Assignment?", isPresented: $showReclaimConfirm) {
                Button("Unsubmit", role: .destructive) {
                    reclaim()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will reclaim your submission so you can make changes.")
            }
            .sheet(isPresented: $showDocumentPicker) {
                DocumentPickerView(selectedURLs: $selectedFileURLs)
            }
            .onChange(of: viewModel.submissionSuccess) { _, newValue in
                if newValue {
                    Task {
                        try? await Task.sleep(for: .seconds(2))
                        dismiss()
                    }
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.4).delay(0.05)) {
                    appeared = true
                }
            }
        }
    }

    private var assignmentHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color.blue.gradient)
                    .frame(width: 52, height: 52)
                Image(systemName: "doc.text.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(courseWorkTitle)
                    .font(.headline)
                    .lineLimit(2)
                Text(courseName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var submissionStatusCard: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: statusIcon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(statusColor)
                    .symbolEffect(.pulse, isActive: isTurnedIn)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(statusLabel)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(statusColor)
                Text(statusDescription)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if let grade = submission?.assignedGrade {
                VStack(spacing: 2) {
                    Text(String(format: "%.0f", grade))
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.green)
                    Text("pts")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.green.opacity(0.1))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
        .padding(14)
        .background(statusColor.opacity(0.06))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(statusColor.opacity(0.15), lineWidth: 1)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var statusIcon: String {
        if isTurnedIn { return "checkmark.circle.fill" }
        if isReturned { return "arrow.uturn.backward.circle.fill" }
        return "circle.dashed"
    }

    private var statusColor: Color {
        if isTurnedIn { return .green }
        if isReturned { return .blue }
        return .orange
    }

    private var statusLabel: String {
        submission?.stateLabel ?? "Not Started"
    }

    private var statusDescription: String {
        if isTurnedIn { return "Your work has been submitted to your teacher" }
        if isReturned { return "Your teacher has returned this assignment" }
        return "Attach your work and turn it in"
    }

    private var attachLinkSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "link.badge.plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.blue)
                Text("Add Link")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
            }

            VStack(spacing: 10) {
                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                    TextField("Paste URL (Google Docs, Drive, website...)", text: $linkURL)
                        .font(.subheadline)
                        .textContentType(.URL)
                        .keyboardType(.URL)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))

                HStack(spacing: 10) {
                    Image(systemName: "tag")
                        .font(.subheadline)
                        .foregroundStyle(.tertiary)
                    TextField("Title (optional)", text: $linkTitle)
                        .font(.subheadline)
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }

            if !linkURL.isEmpty && !isValidURL(linkURL) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                    Text("Please enter a valid URL starting with http:// or https://")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var attachFileSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "doc.badge.plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.purple)
                Text("Attach File")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
            }

            Button {
                showDocumentPicker = true
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.purple.opacity(0.1))
                            .frame(width: 40, height: 40)
                        Image(systemName: "folder.fill")
                            .font(.body)
                            .foregroundStyle(.purple)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Choose from Files")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("PDF, documents, images, and more")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }

            if !selectedFileURLs.isEmpty {
                VStack(spacing: 8) {
                    ForEach(selectedFileURLs, id: \.absoluteString) { url in
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.blue.opacity(0.08))
                                    .frame(width: 32, height: 32)
                                Image(systemName: fileIcon(for: url))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.blue)
                            }

                            Text(url.lastPathComponent)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)

                            Spacer()

                            Button {
                                withAnimation(.spring(duration: 0.25)) {
                                    selectedFileURLs.removeAll { $0 == url }
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(10)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12))
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.caption2)
                    Text("Files will be referenced as links. For full Google Drive integration, upload files to Drive first and paste the link above.")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
                .padding(.top, 2)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private func errorBanner(_ error: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline)
                .foregroundStyle(.red)
            Text(error)
                .font(.caption)
                .foregroundStyle(.red)
            Spacer()
        }
        .padding(14)
        .background(Color.red.opacity(0.06))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.red.opacity(0.15), lineWidth: 1)
        )
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var successBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: "checkmark.seal.fill")
                    .font(.body)
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: viewModel.submissionSuccess)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Submitted Successfully!")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.green)
                Text("Your homework has been turned in")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.green.opacity(0.06))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.green.opacity(0.15), lineWidth: 1)
        )
        .transition(.scale.combined(with: .opacity))
        .sensoryFeedback(.success, trigger: viewModel.submissionSuccess)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            if isTurnedIn {
                Button {
                    showReclaimConfirm = true
                } label: {
                    Label("Unsubmit", systemImage: "arrow.uturn.backward.circle.fill")
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color(.tertiarySystemFill))
                        .foregroundStyle(.primary)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .disabled(viewModel.isSubmitting)
            } else {
                if !linkURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && isValidURL(linkURL) {
                    Button {
                        guard let sub = submission else { return }
                        Task {
                            await viewModel.addAttachmentOnly(
                                courseId: courseId,
                                courseWorkId: courseWorkId,
                                submissionId: sub.id,
                                linkURL: linkURL.trimmingCharacters(in: .whitespacesAndNewlines),
                                linkTitle: linkTitle.isEmpty ? nil : linkTitle
                            )
                            if viewModel.submissionError == nil {
                                linkURL = ""
                                linkTitle = ""
                            }
                        }
                    } label: {
                        Group {
                            if viewModel.isSubmitting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Label("Add Attachment", systemImage: "paperclip")
                            }
                        }
                        .font(.body.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue)
                        .foregroundStyle(.white)
                        .clipShape(.rect(cornerRadius: 14))
                    }
                    .disabled(viewModel.isSubmitting)
                }

                Button {
                    showTurnInConfirm = true
                } label: {
                    Group {
                        if viewModel.isSubmitting {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Label("Turn In", systemImage: "paperplane.fill")
                        }
                    }
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(
                        LinearGradient(
                            colors: [.green, .green.opacity(0.85)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundStyle(.white)
                    .clipShape(.rect(cornerRadius: 14))
                }
                .disabled(viewModel.isSubmitting || submission == nil)
                .sensoryFeedback(.impact(flexibility: .rigid), trigger: viewModel.submissionSuccess)
            }

            if let link = submission?.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open in Google Classroom", systemImage: "safari")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private func turnIn() {
        guard let sub = submission else { return }
        let trimmedURL = linkURL.trimmingCharacters(in: .whitespacesAndNewlines)
        Task {
            if !trimmedURL.isEmpty && isValidURL(trimmedURL) {
                await viewModel.addAttachmentAndTurnIn(
                    courseId: courseId,
                    courseWorkId: courseWorkId,
                    submissionId: sub.id,
                    linkURL: trimmedURL,
                    linkTitle: linkTitle.isEmpty ? nil : linkTitle
                )
            } else {
                await viewModel.turnInOnly(
                    courseId: courseId,
                    courseWorkId: courseWorkId,
                    submissionId: sub.id
                )
            }
        }
    }

    private func reclaim() {
        guard let sub = submission else { return }
        Task {
            await viewModel.reclaimSubmission(
                courseId: courseId,
                courseWorkId: courseWorkId,
                submissionId: sub.id
            )
        }
    }

    private func isValidURL(_ string: String) -> Bool {
        guard let url = URL(string: string) else { return false }
        return url.scheme == "http" || url.scheme == "https"
    }

    private func fileIcon(for url: URL) -> String {
        let ext = url.pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.richtext.fill"
        case "doc", "docx": return "doc.text.fill"
        case "ppt", "pptx": return "rectangle.stack.fill"
        case "xls", "xlsx": return "tablecells.fill"
        case "jpg", "jpeg", "png", "heic": return "photo.fill"
        case "mp4", "mov": return "video.fill"
        default: return "doc.fill"
        }
    }
}

struct DocumentPickerView: UIViewControllerRepresentable {
    @Binding var selectedURLs: [URL]

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [
            .pdf, .plainText, .image, .spreadsheet, .presentation,
            UTType("com.microsoft.word.doc") ?? .data,
            UTType("org.openxmlformats.wordprocessingml.document") ?? .data
        ], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: DocumentPickerView

        init(_ parent: DocumentPickerView) {
            self.parent = parent
        }

        nonisolated func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            Task { @MainActor in
                parent.selectedURLs.append(contentsOf: urls)
            }
        }
    }
}
