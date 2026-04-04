import SwiftUI
import PhotosUI
import Vision

struct ScanToFlashcardsView: View {
    @State private var generator = FlashcardGeneratorService()
    @State private var flashcardVM = FlashcardViewModel()
    @State private var showCamera: Bool = false
    @State private var showPhotoPicker: Bool = false
    @State private var showManualEntry: Bool = false
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var scannedText: String = ""
    @State private var isRecognizing: Bool = false
    @State private var recognitionError: String?
    @State private var selectedDeckId: UUID?
    @State private var showNewDeck: Bool = false
    @State private var newDeckName: String = ""
    @State private var newDeckSubject: String = ""
    @State private var showSuccess: Bool = false
    @State private var addedCount: Int = 0
    @State private var subjectHint: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerCard
                    inputSection
                    if isRecognizing || generator.isGenerating {
                        processingSection
                    }
                    if !scannedText.isEmpty && !generator.isGenerating && generator.generatedCards.isEmpty {
                        scannedTextPreview
                    }
                    if !generator.generatedCards.isEmpty {
                        generatedCardsSection
                    }
                    if let error = recognitionError ?? generator.error {
                        errorBanner(error)
                    }
                    if generator.generatedCards.isEmpty && !generator.isGenerating && !isRecognizing && scannedText.isEmpty {
                        howItWorks
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Scan to Flashcards")
            .sheet(isPresented: $showCamera) {
                ScanCameraProxySheet()
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $selectedPhoto, matching: .images)
            .onChange(of: selectedPhoto) { _, newValue in
                guard let newValue else { return }
                Task { await processPickedPhoto(newValue) }
            }
            .sheet(isPresented: $showManualEntry) {
                ScanManualEntrySheet(text: $scannedText, subject: $subjectHint) {
                    Task { await generateFromText() }
                }
            }
            .sheet(isPresented: $showNewDeck) {
                QuickNewDeckSheet(name: $newDeckName, subject: $newDeckSubject) {
                    let deck = FlashcardDeck(name: newDeckName, subject: newDeckSubject)
                    flashcardVM.addDeck(deck)
                    selectedDeckId = deck.id
                    newDeckName = ""
                    newDeckSubject = ""
                }
            }
            .alert("Flashcards Added!", isPresented: $showSuccess) {
                Button("OK") { resetState() }
            } message: {
                Text("\(addedCount) flashcard\(addedCount == 1 ? "" : "s") added to your deck.")
            }
        }
    }

    // MARK: - Header

    private var headerCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(colors: [.orange, .pink], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 52, height: 52)
                Image(systemName: "doc.viewfinder.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Homework → Flashcards")
                    .font(.headline)
                Text("Scan or type your homework and AI will create study flashcards automatically.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [.orange.opacity(0.08), .pink.opacity(0.04), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: - Input

    private var inputSection: some View {
        HStack(spacing: 12) {
            ScanInputButton(icon: "camera.fill", title: "Camera", color: .blue) {
                showCamera = true
            }
            ScanInputButton(icon: "photo.on.rectangle", title: "Photos", color: .green) {
                showPhotoPicker = true
            }
            ScanInputButton(icon: "text.cursor", title: "Type It", color: .purple) {
                showManualEntry = true
            }
        }
    }

    // MARK: - Processing

    private var processingSection: some View {
        VStack(spacing: 14) {
            ProgressView()
                .controlSize(.large)
            Text(isRecognizing ? "Reading text from image..." : "AI is generating flashcards...")
                .font(.subheadline.bold())
                .foregroundStyle(.secondary)
            if generator.isGenerating {
                Text("This may take a few seconds")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Scanned Text Preview

    private var scannedTextPreview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "text.quote")
                    .foregroundStyle(.orange)
                Text("Scanned Text")
                    .font(.subheadline.bold())
                Spacer()
                Button("Generate Cards") {
                    Task { await generateFromText() }
                }
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.orange)
                .clipShape(Capsule())
            }

            Text(scannedText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(8)
                .frame(maxWidth: .infinity, alignment: .leading)

            if !subjectHint.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "tag.fill")
                        .font(.system(size: 10))
                    Text(subjectHint)
                        .font(.caption2.bold())
                }
                .foregroundStyle(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.blue.opacity(0.1))
                .clipShape(Capsule())
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Generated Cards

    private var generatedCardsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(.orange)
                Text("Generated Flashcards")
                    .font(.title3.bold())
                Spacer()
                let selected = generator.generatedCards.filter(\.isSelected).count
                Text("\(selected)/\(generator.generatedCards.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
            }

            deckPicker

            ForEach($generator.generatedCards) { $card in
                GeneratedCardRow(card: $card)
            }

            addToFlashcardsButton
        }
    }

    private var deckPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Add to Deck")
                .font(.caption.bold())
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                Menu {
                    ForEach(flashcardVM.decks) { deck in
                        Button {
                            selectedDeckId = deck.id
                        } label: {
                            Label(deck.name, systemImage: deck.iconName)
                        }
                    }
                    Divider()
                    Button {
                        showNewDeck = true
                    } label: {
                        Label("Create New Deck", systemImage: "plus.circle")
                    }
                } label: {
                    HStack {
                        if let deck = flashcardVM.decks.first(where: { $0.id == selectedDeckId }) {
                            Image(systemName: deck.iconName)
                                .foregroundStyle(Color.fromName(deck.colorName))
                            Text(deck.name)
                                .font(.subheadline)
                        } else {
                            Image(systemName: "rectangle.on.rectangle")
                                .foregroundStyle(.secondary)
                            Text("Select a deck")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                }

                if flashcardVM.decks.isEmpty {
                    Button {
                        showNewDeck = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.orange)
                    }
                }
            }
        }
    }

    private var addToFlashcardsButton: some View {
        Button {
            addCardsToSelectedDeck()
        } label: {
            let count = generator.generatedCards.filter(\.isSelected).count
            Label("Add \(count) Card\(count == 1 ? "" : "s") to Deck", systemImage: "plus.rectangle.on.rectangle")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    selectedDeckId != nil && count > 0
                    ? AnyShapeStyle(LinearGradient(colors: [.orange, .pink], startPoint: .leading, endPoint: .trailing))
                    : AnyShapeStyle(Color(.tertiarySystemFill))
                )
                .foregroundStyle(selectedDeckId != nil && count > 0 ? .white : .secondary)
                .clipShape(.rect(cornerRadius: 14))
        }
        .disabled(selectedDeckId == nil || generator.generatedCards.filter(\.isSelected).isEmpty)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: showSuccess)
    }

    // MARK: - Error

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
            Text(message)
                .font(.caption)
                .foregroundStyle(.red)
            Spacer()
            Button {
                recognitionError = nil
                generator.error = nil
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.red.opacity(0.5))
            }
        }
        .padding(12)
        .background(.red.opacity(0.08))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - How It Works

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How It Works")
                .font(.title3.bold())

            VStack(spacing: 8) {
                StepRow(step: "1", icon: "camera.fill", title: "Capture", desc: "Take a photo or type in your homework text")
                StepRow(step: "2", icon: "text.viewfinder", title: "Extract", desc: "Text is read from your image automatically")
                StepRow(step: "3", icon: "sparkles", title: "Generate", desc: "AI creates question & answer flashcards")
                StepRow(step: "4", icon: "rectangle.on.rectangle", title: "Study", desc: "Review, edit, and add cards to your deck")
            }
        }
    }

    // MARK: - Actions

    private func processPickedPhoto(_ item: PhotosPickerItem) async {
        guard let data = try? await item.loadTransferable(type: Data.self),
              let uiImage = UIImage(data: data),
              let cgImage = uiImage.cgImage else {
            recognitionError = "Could not load image"
            return
        }

        isRecognizing = true
        recognitionError = nil

        await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                Task { @MainActor in
                    if let error {
                        recognitionError = error.localizedDescription
                        isRecognizing = false
                        continuation.resume()
                        return
                    }

                    guard let observations = request.results as? [VNRecognizedTextObservation] else {
                        recognitionError = "Could not read text from image"
                        isRecognizing = false
                        continuation.resume()
                        return
                    }

                    let text = observations
                        .compactMap { $0.topCandidates(1).first?.string }
                        .joined(separator: "\n")

                    scannedText = text
                    isRecognizing = false
                    continuation.resume()
                }
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            Task.detached {
                do {
                    try handler.perform([request])
                } catch {
                    await MainActor.run {
                        recognitionError = error.localizedDescription
                        isRecognizing = false
                        continuation.resume()
                    }
                }
            }
        }

        if !scannedText.isEmpty {
            await generateFromText()
        }
    }

    private func generateFromText() async {
        guard !scannedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        await generator.generateFlashcards(from: scannedText, subject: subjectHint)
    }

    private func addCardsToSelectedDeck() {
        guard let deckId = selectedDeckId else { return }
        let selected = generator.generatedCards.filter(\.isSelected)
        for genCard in selected {
            let card = Flashcard(
                front: genCard.front,
                back: genCard.back
            )
            flashcardVM.addCard(to: deckId, card: card)
        }
        addedCount = selected.count
        showSuccess = true
    }

    private func resetState() {
        scannedText = ""
        generator.generatedCards = []
        generator.error = nil
        recognitionError = nil
        selectedPhoto = nil
        subjectHint = ""
    }
}

// MARK: - Subviews

private struct ScanInputButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(color)
                    .frame(width: 50, height: 50)
                    .background(color.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 14))

                Text(title)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct GeneratedCardRow: View {
    @Binding var card: FlashcardGeneratorService.GeneratedCard

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button {
                card.isSelected.toggle()
            } label: {
                Image(systemName: card.isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(card.isSelected ? .orange : .secondary)
            }
            .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 6) {
                    Text("Q")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(.orange)
                        .clipShape(Circle())
                    Text(card.front)
                        .font(.subheadline.weight(.medium))
                }

                HStack(spacing: 6) {
                    Text("A")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(width: 20, height: 20)
                        .background(.blue)
                        .clipShape(Circle())
                    Text(card.back)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .opacity(card.isSelected ? 1 : 0.5)
    }
}

private struct StepRow: View {
    let step: String
    let icon: String
    let title: String
    let desc: String

    var body: some View {
        HStack(spacing: 14) {
            Text(step)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(.orange)
                .clipShape(Circle())

            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(.orange)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct ScanCameraProxySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "camera.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(.secondary)
                Text("Camera Preview")
                    .font(.title2)
                    .fontWeight(.semibold)
                Text("Install this app on your device\nvia the Rork App to use the camera.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

private struct ScanManualEntrySheet: View {
    @Binding var text: String
    @Binding var subject: String
    let onProcess: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Paste or type your homework, notes, or study material. AI will create flashcards from it.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("Subject (Optional)") {
                    TextField("e.g. Biology, History, Math", text: $subject)
                }

                Section("Study Material") {
                    TextEditor(text: $text)
                        .frame(minHeight: 200)
                }
            }
            .navigationTitle("Enter Material")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Generate") {
                        onProcess()
                        dismiss()
                    }
                    .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.large])
    }
}

private struct QuickNewDeckSheet: View {
    @Binding var name: String
    @Binding var subject: String
    let onCreate: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("New Deck") {
                    TextField("Deck Name", text: $name)
                    TextField("Subject", text: $subject)
                }
            }
            .navigationTitle("Create Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        onCreate()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}
