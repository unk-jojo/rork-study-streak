import SwiftUI
import UniformTypeIdentifiers

struct BrightspaceSubmissionView: View {
    let orgUnitId: Int
    let folderId: Int
    let folderName: String
    let courseName: String
    let dueDate: String?
    let instructions: String?
    @Bindable var viewModel: BrightspaceViewModel

    @Environment(\.dismiss) private var dismiss
    @State private var comment: String = ""
    @State private var selectedFileURLs: [URL] = []
    @State private var showDocumentPicker: Bool = false
    @State private var showSubmitConfirm: Bool = false
    @State private var appeared: Bool = false
    @State private var loadedSubmissions: Bool = false

    private var existingSubmissions: [BSDropboxSubmission] {
        viewModel.submissionsForFolder(orgUnitId: orgUnitId, folderId: folderId)
    }

    private var hasExistingSubmissions: Bool {
        !existingSubmissions.isEmpty
    }

    private var canSubmit: Bool {
        !selectedFileURLs.isEmpty && !viewModel.isSubmitting
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    assignmentHeader
                    if hasExistingSubmissions {
                        previousSubmissionsCard
                    }
                    attachFileSection
                    commentSection
                    if let error = viewModel.submissionError {
                        errorBanner(error)
                    }
                    if viewModel.submissionSuccess {
                        successBanner
                    }
                    submitButton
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
            .alert("Submit Homework?", isPresented: $showSubmitConfirm) {
                Button("Submit", role: .none) {
                    submitFiles()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will upload \(selectedFileURLs.count) file\(selectedFileURLs.count == 1 ? "" : "s") to \"\(folderName)\". You can submit again to add more files.")
            }
            .sheet(isPresented: $showDocumentPicker) {
                BSDocumentPickerView(selectedURLs: $selectedFileURLs)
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
                viewModel.resetSubmissionState()
                withAnimation(.easeOut(duration: 0.4).delay(0.05)) {
                    appeared = true
                }
                if !loadedSubmissions {
                    loadedSubmissions = true
                    Task {
                        await viewModel.loadMySubmissions(orgUnitId: orgUnitId, folderId: folderId)
                    }
                }
            }
        }
    }

    private var assignmentHeader: some View {
        VStack(spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.orange.gradient)
                        .frame(width: 52, height: 52)
                    Image(systemName: "tray.and.arrow.up.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(folderName)
                        .font(.headline)
                        .lineLimit(2)
                    Text(courseName)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            if let dueDate, !dueDate.isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text("Due: \(dueDate)")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                }
            }

            if let instructions, !instructions.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 5) {
                        Image(systemName: "info.circle.fill")
                            .font(.caption2)
                            .foregroundStyle(.blue)
                        Text("Instructions")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    Text(instructions)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(6)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.blue.opacity(0.04))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    @ViewBuilder
    private var previousSubmissionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.green)
                Text("Previous Submissions")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
                Spacer()
                Text("\(existingSubmissions.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Capsule())
            }

            ForEach(existingSubmissions) { submission in
                VStack(alignment: .leading, spacing: 6) {
                    if let date = submission.formattedSubmissionDate {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                            Text(date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    if let files = submission.files, !files.isEmpty {
                        ForEach(files) { file in
                            HStack(spacing: 8) {
                                Image(systemName: fileIconFor(file.fileName ?? ""))
                                    .font(.caption)
                                    .foregroundStyle(.blue)
                                    .frame(width: 20)
                                Text(file.fileName ?? "File")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                if !file.formattedSize.isEmpty {
                                    Text(file.formattedSize)
                                        .font(.system(size: 10))
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                    if let comment = submission.comment?.text, !comment.isEmpty {
                        Text(comment)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 10))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.green.opacity(0.15), lineWidth: 1)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var attachFileSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "doc.badge.plus")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.orange)
                Text("Attach Files")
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
                            .fill(Color.orange.opacity(0.1))
                            .frame(width: 44, height: 44)
                        Image(systemName: "folder.fill.badge.plus")
                            .font(.body)
                            .foregroundStyle(.orange)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Choose from Files")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Text("PDF, documents, images, code files, and more")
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
                                    .fill(Color.orange.opacity(0.08))
                                    .frame(width: 34, height: 34)
                                Image(systemName: fileIconFor(url.lastPathComponent))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(url.lastPathComponent)
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                if let size = fileSizeString(url) {
                                    Text(size)
                                        .font(.system(size: 10))
                                        .foregroundStyle(.tertiary)
                                }
                            }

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
                        .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
                    }
                }

                HStack(spacing: 6) {
                    Image(systemName: "info.circle")
                        .font(.caption2)
                    Text("\(selectedFileURLs.count) file\(selectedFileURLs.count == 1 ? "" : "s") ready to upload")
                        .font(.caption)
                }
                .foregroundStyle(.orange)
                .padding(.top, 2)
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle")
                        .font(.caption2)
                    Text("Select at least one file to submit")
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

    private var commentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "text.bubble.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.blue)
                Text("Comment (Optional)")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
            }

            TextField("Add a note to your submission...", text: $comment, axis: .vertical)
                .font(.subheadline)
                .lineLimit(1...5)
                .padding(12)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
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
                Text("Your homework has been uploaded to Brightspace")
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

    private var submitButton: some View {
        VStack(spacing: 10) {
            Button {
                showSubmitConfirm = true
            } label: {
                Group {
                    if viewModel.isSubmitting {
                        HStack(spacing: 10) {
                            ProgressView()
                                .tint(.white)
                            Text("Uploading...")
                                .font(.body.weight(.semibold))
                        }
                    } else {
                        Label("Submit Homework", systemImage: "paperplane.fill")
                            .font(.body.weight(.semibold))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    canSubmit ?
                    AnyShapeStyle(LinearGradient(
                        colors: [.orange, .orange.opacity(0.85)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )) :
                    AnyShapeStyle(Color(.tertiarySystemFill))
                )
                .foregroundStyle(canSubmit ? .white : .secondary)
                .clipShape(.rect(cornerRadius: 14))
            }
            .disabled(!canSubmit)
            .sensoryFeedback(.impact(flexibility: .rigid), trigger: viewModel.submissionSuccess)

            if hasExistingSubmissions {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.clockwise")
                        .font(.caption2)
                    Text("Submitting again will add to your existing submissions")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private func submitFiles() {
        Task {
            await viewModel.submitToDropbox(
                orgUnitId: orgUnitId,
                folderId: folderId,
                comment: comment,
                fileURLs: selectedFileURLs
            )
        }
    }

    private func fileIconFor(_ filename: String) -> String {
        let ext = (filename as NSString).pathExtension.lowercased()
        switch ext {
        case "pdf": return "doc.richtext.fill"
        case "doc", "docx": return "doc.text.fill"
        case "ppt", "pptx": return "rectangle.stack.fill"
        case "xls", "xlsx": return "tablecells.fill"
        case "jpg", "jpeg", "png", "heic", "gif": return "photo.fill"
        case "mp4", "mov": return "video.fill"
        case "zip": return "doc.zipper"
        case "py", "java", "js", "c", "cpp", "h", "swift": return "chevron.left.forwardslash.chevron.right"
        case "txt", "csv": return "doc.plaintext.fill"
        default: return "doc.fill"
        }
    }

    private func fileSizeString(_ url: URL) -> String? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? Int, size > 0 else { return nil }
        if size < 1024 { return "\(size) B" }
        if size < 1024 * 1024 { return "\(size / 1024) KB" }
        return String(format: "%.1f MB", Double(size) / (1024.0 * 1024.0))
    }
}

struct BSDocumentPickerView: UIViewControllerRepresentable {
    @Binding var selectedURLs: [URL]

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [
            .pdf, .plainText, .image, .spreadsheet, .presentation,
            UTType("com.microsoft.word.doc") ?? .data,
            UTType("org.openxmlformats.wordprocessingml.document") ?? .data,
            .zip, .commaSeparatedText, .sourceCode, .html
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
        let parent: BSDocumentPickerView

        init(_ parent: BSDocumentPickerView) {
            self.parent = parent
        }

        nonisolated func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            Task { @MainActor in
                withAnimation(.spring(duration: 0.3)) {
                    parent.selectedURLs.append(contentsOf: urls)
                }
            }
        }
    }
}
