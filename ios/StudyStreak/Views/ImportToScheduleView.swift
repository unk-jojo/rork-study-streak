import SwiftUI
import PhotosUI

struct ImportToScheduleView: View {
    let scheduleViewModel: ClassScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var brightspaceViewModel = BrightspaceViewModel()
    @State private var selectedSource: ImportSource = .photo
    @State private var selectedItems: [ScheduleImportItem] = []
    @State private var isImporting: Bool = false
    @State private var showSuccess: Bool = false
    @State private var importedCount: Int = 0
    @State private var detectedSchedules: [DetectedSchedule] = []
    @State private var isDetecting: Bool = false
    @State private var expandedItemId: String?

    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var capturedImage: UIImage?
    @State private var parsedEntries: [ParsedScheduleEntry] = []
    @State private var isParsingPhoto: Bool = false
    @State private var photoError: String?
    @State private var photoParseStep: PhotoParseStep = .pick

    private let detectionService = ScheduleDetectionService.shared
    private let photoParser = SchedulePhotoParserService.shared

    enum PhotoParseStep {
        case pick
        case parsing
        case results
    }

    enum ImportSource: String, CaseIterable {
        case photo = "Photo"
        case googleClassroom = "Classroom"
        case brightspace = "Brightspace"

        var icon: String {
            switch self {
            case .photo: return "camera.fill"
            case .googleClassroom: return "building.columns.fill"
            case .brightspace: return "graduationcap.fill"
            }
        }

        var color: Color {
            switch self {
            case .photo: return .purple
            case .googleClassroom: return .blue
            case .brightspace: return .orange
            }
        }
    }

    private var isSourceSignedIn: Bool {
        switch selectedSource {
        case .photo: return true
        case .googleClassroom: return classroomViewModel.isSignedIn
        case .brightspace: return brightspaceViewModel.isSignedIn
        }
    }

    private var isSourceLoading: Bool {
        switch selectedSource {
        case .photo: return false
        case .googleClassroom: return classroomViewModel.isLoading || classroomViewModel.isSyncing
        case .brightspace: return brightspaceViewModel.isLoading || brightspaceViewModel.isSyncing
        }
    }

    private var existingClassNames: Set<String> {
        Set(scheduleViewModel.classes.map { $0.name.lowercased() })
    }

    private var availableSchedules: [DetectedSchedule] {
        detectedSchedules.filter { !existingClassNames.contains($0.courseName.lowercased()) }
    }

    private var alreadyAddedSchedules: [DetectedSchedule] {
        detectedSchedules.filter { existingClassNames.contains($0.courseName.lowercased()) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    sourceSelector

                    if selectedSource == .photo {
                        photoImportContent
                    } else if !isSourceSignedIn {
                        notSignedInCard
                    } else if isSourceLoading || isDetecting {
                        loadingCard
                    } else if detectedSchedules.isEmpty {
                        emptyCourses
                    } else {
                        platformDetectedContent
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Import Schedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !selectedItems.isEmpty {
                    importButton
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
            .onChange(of: selectedSource) { _, newSource in
                selectedItems.removeAll()
                expandedItemId = nil
                if newSource == .photo {
                    photoParseStep = .pick
                    parsedEntries = []
                    capturedImage = nil
                    photoError = nil
                } else {
                    runDetection()
                }
            }
            .onChange(of: selectedPhotoItem) { _, newItem in
                guard let newItem else { return }
                loadAndParsePhoto(from: newItem)
            }
            .onAppear {
                if selectedSource != .photo {
                    runDetection()
                }
            }
        }
    }

    // MARK: - Source Selector

    private var sourceSelector: some View {
        HStack(spacing: 0) {
            ForEach(ImportSource.allCases, id: \.rawValue) { source in
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        selectedSource = source
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: source.icon)
                            .font(.system(size: 10, weight: .semibold))
                        Text(source.rawValue)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selectedSource == source ? source.color.opacity(0.15) : .clear)
                    .clipShape(.rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .padding(2)
            }
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - Photo Import Content

    @ViewBuilder
    private var photoImportContent: some View {
        switch photoParseStep {
        case .pick:
            photoPickerSection
        case .parsing:
            photoParsingCard
        case .results:
            photoResultsContent
        }
    }

    private var photoPickerSection: some View {
        VStack(spacing: 20) {
            VStack(spacing: 12) {
                Image(systemName: "doc.text.viewfinder")
                    .font(.system(size: 52))
                    .foregroundStyle(.purple.gradient)
                    .symbolEffect(.pulse)

                Text("Scan Your Schedule")
                    .font(.title3.bold())

                Text("Take a photo or choose an image of your class schedule, and AI will automatically extract your classes.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }
            .padding(.top, 20)

            VStack(spacing: 12) {
                PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                    HStack(spacing: 10) {
                        Image(systemName: "photo.on.rectangle.angled")
                            .font(.body.weight(.semibold))
                        Text("Choose from Library")
                            .font(.body.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.purple.gradient)
                    .foregroundStyle(.white)
                    .clipShape(.rect(cornerRadius: 14))
                }

                #if !targetEnvironment(simulator)
                Button {
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "camera.fill")
                            .font(.body.weight(.semibold))
                        Text("Take a Photo")
                            .font(.body.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .foregroundStyle(.purple)
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.purple.opacity(0.3), lineWidth: 1)
                    }
                }
                #endif
            }

            if let error = photoError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.red)
                    Text(error)
                        .font(.subheadline)
                        .foregroundStyle(.red)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.red.opacity(0.08))
                .clipShape(.rect(cornerRadius: 12))
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Tips for best results")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                photoTip(icon: "light.max", text: "Use good lighting with no glare")
                photoTip(icon: "crop", text: "Crop to just the schedule area")
                photoTip(icon: "textformat.size", text: "Make sure text is readable")
                photoTip(icon: "rectangle.landscape.rotate", text: "Keep the image straight, not tilted")
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))

            Spacer().frame(height: 20)
        }
    }

    private func photoTip(icon: String, text: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.purple)
                .frame(width: 20)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var photoParsingCard: some View {
        VStack(spacing: 20) {
            if let image = capturedImage {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxHeight: 200)
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.purple.opacity(0.2), lineWidth: 1)
                    }
            }

            VStack(spacing: 12) {
                ProgressView()
                    .controlSize(.large)
                    .tint(.purple)
                Text("Analyzing your schedule...")
                    .font(.subheadline.weight(.medium))
                Text("AI is extracting class names, times, and locations")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 16)
        }
    }

    @ViewBuilder
    private var photoResultsContent: some View {
        if parsedEntries.isEmpty {
            VStack(spacing: 16) {
                if let image = capturedImage {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxHeight: 150)
                        .clipShape(.rect(cornerRadius: 14))
                        .opacity(0.6)
                }

                Image(systemName: "doc.questionmark.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Classes Detected")
                    .font(.headline)
                Text("We couldn't find any class schedule in this image. Try a different photo with clearer text.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    withAnimation(.snappy) {
                        photoParseStep = .pick
                        capturedImage = nil
                        selectedPhotoItem = nil
                        photoError = nil
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.counterclockwise")
                        Text("Try Another Photo")
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        } else {
            VStack(spacing: 16) {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                        .font(.title3)
                        .foregroundStyle(.purple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(parsedEntries.count) class\(parsedEntries.count == 1 ? "" : "es") found")
                            .font(.subheadline.weight(.semibold))
                        Text("From your schedule photo")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        withAnimation(.snappy) {
                            photoParseStep = .pick
                            capturedImage = nil
                            selectedPhotoItem = nil
                            parsedEntries = []
                            selectedItems = []
                            expandedItemId = nil
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption2)
                            Text("Rescan")
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(.purple)
                    }
                }
                .padding(14)
                .background(Color.purple.opacity(0.08))
                .clipShape(.rect(cornerRadius: 14))

                if !selectedItems.isEmpty {
                    photoSelectedSummary
                }

                photoDetectedClassesList
            }
        }
    }

    private var photoSelectedSummary: some View {
        HStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.title3)
                .foregroundStyle(.green)

            Text("\(selectedItems.count) class\(selectedItems.count == 1 ? "" : "es") selected")
                .font(.subheadline.weight(.semibold))

            Spacer()

            Button {
                withAnimation(.snappy) {
                    selectedItems.removeAll()
                    expandedItemId = nil
                }
            } label: {
                Text("Clear")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.green.opacity(0.08))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var photoDetectedClassesList: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Detected Classes")
                .font(.title3.bold())

            ForEach(parsedEntries) { entry in
                let entryId = entry.id.uuidString
                let isSelected = selectedItems.contains { $0.courseId == entryId }
                let isExpanded = expandedItemId == entryId
                let isAlreadyAdded = existingClassNames.contains(entry.name.lowercased())

                VStack(spacing: 0) {
                    Button {
                        guard !isAlreadyAdded else { return }
                        withAnimation(.snappy) {
                            if isSelected {
                                selectedItems.removeAll { $0.courseId == entryId }
                                if expandedItemId == entryId { expandedItemId = nil }
                            } else {
                                let colors = ["blue", "purple", "green", "orange", "teal", "indigo", "pink", "mint"]
                                let colorIndex = (scheduleViewModel.classes.count + selectedItems.count) % colors.count
                                selectedItems.append(ScheduleImportItem(
                                    courseId: entryId,
                                    name: entry.name,
                                    teacher: entry.teacher,
                                    location: entry.location,
                                    colorName: colors[colorIndex],
                                    days: Set(entry.days),
                                    startTime: entry.startTime,
                                    endTime: entry.endTime
                                ))
                                expandedItemId = entryId
                            }
                        }
                    } label: {
                        photoEntryRow(entry: entry, isSelected: isSelected, isAlreadyAdded: isAlreadyAdded)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: isSelected)

                    if isSelected && isExpanded {
                        if let index = selectedItems.firstIndex(where: { $0.courseId == entryId }) {
                            ScheduleConfigCard(
                                item: $selectedItems[index],
                                confidence: entry.days.isEmpty ? .low : .high,
                                onRemove: {
                                    withAnimation(.snappy) {
                                        selectedItems.removeAll { $0.courseId == entryId }
                                        expandedItemId = nil
                                    }
                                },
                                onCollapse: {
                                    withAnimation(.snappy) { expandedItemId = nil }
                                }
                            )
                            .transition(.asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .opacity
                            ))
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
                .opacity(isAlreadyAdded ? 0.6 : 1)
            }
        }
    }

    private func photoEntryRow(entry: ParsedScheduleEntry, isSelected: Bool, isAlreadyAdded: Bool) -> some View {
        HStack(spacing: 12) {
            let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
            let hash = abs(entry.id.hashValue)
            let color = courseColors[hash % courseColors.count]

            RoundedRectangle(cornerRadius: 10)
                .fill(color.gradient)
                .frame(width: 40, height: 40)
                .overlay {
                    Text(String(entry.name.prefix(2)).uppercased())
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(entry.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    if !entry.teacher.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "person.fill")
                                .font(.system(size: 9))
                            Text(entry.teacher)
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }

                    if isAlreadyAdded {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 9))
                            Text("In schedule")
                                .font(.caption)
                        }
                        .foregroundStyle(.green)
                    } else {
                        HStack(spacing: 3) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 8))
                            Text("AI detected")
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(.purple)
                    }
                }

                if !entry.days.isEmpty {
                    let dayStr = entry.days.sorted().map(\.shortName).joined(separator: ", ")
                    let formatter = DateFormatter()
                    let _ = formatter.dateFormat = "h:mm a"
                    let timeStr = "\(formatter.string(from: entry.startTime)) - \(formatter.string(from: entry.endTime))"

                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 9))
                        Text("\(dayStr) · \(timeStr)")
                            .font(.caption2)
                    }
                    .foregroundStyle(.purple)
                }
            }

            Spacer()

            if isAlreadyAdded {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.green)
            } else if isSelected {
                Button {
                    withAnimation(.snappy) {
                        if expandedItemId == entry.id.uuidString {
                            expandedItemId = nil
                        } else {
                            expandedItemId = entry.id.uuidString
                        }
                    }
                } label: {
                    Image(systemName: expandedItemId == entry.id.uuidString ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.purple)
                }
            } else {
                Image(systemName: "plus.circle")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
    }

    // MARK: - Platform Detected Content

    private var platformDetectedContent: some View {
        VStack(spacing: 20) {
            if !selectedItems.isEmpty {
                selectedSummaryBanner
            }
            if !availableSchedules.isEmpty {
                availableCoursesSection
            }
            if !alreadyAddedSchedules.isEmpty {
                alreadyAddedSection
            }
        }
    }

    // MARK: - Not Signed In

    private var notSignedInCard: some View {
        VStack(spacing: 16) {
            Image(systemName: selectedSource.icon)
                .font(.system(size: 44))
                .foregroundStyle(selectedSource.color.opacity(0.6))
            Text("Not Connected")
                .font(.headline)
            Text("Sign in to \(selectedSource.rawValue) first from the More tab to import your class schedule.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .padding(.horizontal, 20)
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text(isDetecting ? "Detecting schedule..." : "Loading courses...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            if isDetecting {
                Text("Analyzing calendar events & course data")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var emptyCourses: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Courses Found")
                .font(.headline)
            Text("You don't have any active courses in \(selectedSource.rawValue).")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var selectedSummaryBanner: some View {
        let autoDetected = selectedItems.filter { item in
            detectedSchedules.first(where: { $0.id == item.courseId })?.confidence == .high
        }.count

        return HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(selectedSource.color)

            VStack(alignment: .leading, spacing: 2) {
                Text("\(selectedItems.count) class\(selectedItems.count == 1 ? "" : "es") selected")
                    .font(.subheadline.weight(.semibold))
                if autoDetected > 0 {
                    Text("\(autoDetected) with auto-detected times")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Button {
                withAnimation(.snappy) {
                    selectedItems.removeAll()
                    expandedItemId = nil
                }
            } label: {
                Text("Clear")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(selectedSource.color.opacity(0.08))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var availableCoursesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Available Courses")
                    .font(.title3.bold())
                Spacer()
                if availableSchedules.contains(where: { $0.confidence != .low }) {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                        Text("Smart Detect")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(selectedSource.color)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(selectedSource.color.opacity(0.1))
                    .clipShape(Capsule())
                }
            }

            ForEach(availableSchedules, id: \.id) { schedule in
                let isSelected = selectedItems.contains { $0.courseId == schedule.id }
                let isExpanded = expandedItemId == schedule.id

                VStack(spacing: 0) {
                    Button {
                        withAnimation(.snappy) {
                            if isSelected {
                                selectedItems.removeAll { $0.courseId == schedule.id }
                                if expandedItemId == schedule.id {
                                    expandedItemId = nil
                                }
                            } else {
                                let colors = ["blue", "purple", "green", "orange", "teal", "indigo", "pink", "mint"]
                                let colorIndex = (scheduleViewModel.classes.count + selectedItems.count) % colors.count
                                selectedItems.append(ScheduleImportItem(
                                    courseId: schedule.id,
                                    name: schedule.courseName,
                                    teacher: schedule.teacher,
                                    location: schedule.location,
                                    colorName: colors[colorIndex],
                                    days: Set(schedule.days),
                                    startTime: schedule.startTime,
                                    endTime: schedule.endTime
                                ))
                                expandedItemId = schedule.id
                            }
                        }
                    } label: {
                        courseRow(schedule: schedule, isSelected: isSelected)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: isSelected)

                    if isSelected && isExpanded {
                        if let index = selectedItems.firstIndex(where: { $0.courseId == schedule.id }) {
                            ScheduleConfigCard(
                                item: $selectedItems[index],
                                confidence: schedule.confidence,
                                onRemove: {
                                    withAnimation(.snappy) {
                                        selectedItems.removeAll { $0.courseId == schedule.id }
                                        expandedItemId = nil
                                    }
                                },
                                onCollapse: {
                                    withAnimation(.snappy) {
                                        expandedItemId = nil
                                    }
                                }
                            )
                            .transition(.asymmetric(
                                insertion: .move(edge: .top).combined(with: .opacity),
                                removal: .opacity
                            ))
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }
        }
    }

    private func courseRow(schedule: DetectedSchedule, isSelected: Bool) -> some View {
        HStack(spacing: 12) {
            courseIcon(name: schedule.courseName, id: schedule.id)

            VStack(alignment: .leading, spacing: 4) {
                Text(schedule.courseName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    if !schedule.courseCode.isEmpty {
                        Text(schedule.courseCode)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    confidenceBadge(schedule.confidence)
                }

                if schedule.confidence != .low && !schedule.days.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 9))
                        Text(schedulePreview(schedule))
                            .font(.caption2)
                    }
                    .foregroundStyle(selectedSource.color)
                }
            }

            Spacer()

            if isSelected {
                Button {
                    withAnimation(.snappy) {
                        if expandedItemId == schedule.id {
                            expandedItemId = nil
                        } else {
                            expandedItemId = schedule.id
                        }
                    }
                } label: {
                    Image(systemName: expandedItemId == schedule.id ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                        .font(.title3)
                        .foregroundStyle(selectedSource.color)
                }
            } else {
                Image(systemName: "plus.circle")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
    }

    private func confidenceBadge(_ confidence: DetectedSchedule.DetectionConfidence) -> some View {
        HStack(spacing: 3) {
            switch confidence {
            case .high:
                Image(systemName: "sparkles")
                    .font(.system(size: 8))
                Text("Auto-detected")
                    .font(.system(size: 10, weight: .medium))
            case .medium:
                Image(systemName: "wand.and.stars")
                    .font(.system(size: 8))
                Text("Partial match")
                    .font(.system(size: 10, weight: .medium))
            case .low:
                Image(systemName: "hand.tap.fill")
                    .font(.system(size: 8))
                Text("Set manually")
                    .font(.system(size: 10, weight: .medium))
            }
        }
        .foregroundStyle(confidence == .high ? .green : confidence == .medium ? .orange : .secondary)
    }

    private func schedulePreview(_ schedule: DetectedSchedule) -> String {
        let dayStr = schedule.days.sorted().map(\.shortName).joined(separator: ", ")
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        let timeStr = "\(formatter.string(from: schedule.startTime)) - \(formatter.string(from: schedule.endTime))"
        return "\(dayStr) · \(timeStr)"
    }

    private var alreadyAddedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Already in Schedule")
                .font(.title3.bold())
                .foregroundStyle(.secondary)

            ForEach(alreadyAddedSchedules, id: \.id) { schedule in
                HStack(spacing: 12) {
                    courseIcon(name: schedule.courseName, id: schedule.id)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(schedule.courseName)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10))
                            Text("In schedule")
                                .font(.caption)
                        }
                        .foregroundStyle(.green)
                    }

                    Spacer()
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
                .opacity(0.6)
            }
        }
    }

    private func courseIcon(name: String, id: String) -> some View {
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        let hash = abs(id.hashValue)
        let color = courseColors[hash % courseColors.count]

        return RoundedRectangle(cornerRadius: 10)
            .fill(color.gradient)
            .frame(width: 40, height: 40)
            .overlay {
                Text(String(name.prefix(2)).uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
    }

    // MARK: - Import Button

    private var importButton: some View {
        let hasInvalidItems = selectedItems.contains { $0.days.isEmpty }
        let activeColor = selectedSource.color

        return Button {
            performImport()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "calendar.badge.plus")
                    .font(.body.weight(.semibold))
                Text("Add \(selectedItems.count) Class\(selectedItems.count == 1 ? "" : "es") to Schedule")
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(hasInvalidItems ? Color.gray.gradient : activeColor.gradient)
            .foregroundStyle(.white)
            .clipShape(.rect(cornerRadius: 14))
        }
        .disabled(isImporting || hasInvalidItems)
        .padding(.horizontal)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
    }

    private var successOverlay: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)
                .symbolEffect(.bounce, value: showSuccess)
            Text("\(importedCount) Class\(importedCount == 1 ? "" : "es") Added")
                .font(.title3.weight(.bold))
            Text("Added to your schedule")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Actions

    private func loadAndParsePhoto(from item: PhotosPickerItem) {
        photoError = nil
        photoParseStep = .parsing

        Task {
            do {
                guard let data = try await item.loadTransferable(type: Data.self),
                      let image = UIImage(data: data) else {
                    photoError = "Could not load the selected image."
                    photoParseStep = .pick
                    return
                }

                capturedImage = image

                let maxDimension: CGFloat = 1500
                let resized = resizeImage(image, maxDimension: maxDimension)

                let entries = try await photoParser.parseScheduleFromImage(resized)
                parsedEntries = entries
                photoParseStep = .results

                if !entries.isEmpty {
                    let colors = ["blue", "purple", "green", "orange", "teal", "indigo", "pink", "mint"]
                    for (index, entry) in entries.enumerated() {
                        let entryId = entry.id.uuidString
                        guard !existingClassNames.contains(entry.name.lowercased()) else { continue }
                        let colorIndex = (scheduleViewModel.classes.count + index) % colors.count
                        selectedItems.append(ScheduleImportItem(
                            courseId: entryId,
                            name: entry.name,
                            teacher: entry.teacher,
                            location: entry.location,
                            colorName: colors[colorIndex],
                            days: Set(entry.days),
                            startTime: entry.startTime,
                            endTime: entry.endTime
                        ))
                    }
                }
            } catch {
                photoError = error.localizedDescription
                photoParseStep = .pick
            }
        }
    }

    private func resizeImage(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let size = image.size
        guard max(size.width, size.height) > maxDimension else { return image }
        let scale = maxDimension / max(size.width, size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: newSize))
        }
    }

    private func runDetection() {
        guard isSourceSignedIn else { return }

        isDetecting = true
        detectedSchedules = []

        Task {
            switch selectedSource {
            case .brightspace:
                if brightspaceViewModel.enrollments.isEmpty {
                    await brightspaceViewModel.loadInitialData()
                }
                let schedules = detectionService.detectFromBrightspaceEvents(
                    enrollments: brightspaceViewModel.activeCourses,
                    calendarEvents: brightspaceViewModel.calendarEvents
                )
                detectedSchedules = schedules

            case .googleClassroom:
                if classroomViewModel.courses.isEmpty {
                    await classroomViewModel.loadInitialData()
                }
                let schedules = detectionService.detectFromGoogleClassroom(
                    courses: classroomViewModel.courses,
                    teachers: classroomViewModel.teachers
                )
                detectedSchedules = schedules

            case .photo:
                break
            }

            isDetecting = false
        }
    }

    private func performImport() {
        isImporting = true
        var count = 0

        for item in selectedItems where !item.days.isEmpty {
            let classPeriod = ClassPeriod(
                name: item.name,
                location: item.location,
                teacher: item.teacher,
                colorName: item.colorName,
                iconName: "book.fill",
                days: Array(item.days).sorted(),
                startTime: item.startTime,
                endTime: item.endTime
            )
            scheduleViewModel.addClass(classPeriod)
            count += 1
        }

        importedCount = count
        isImporting = false

        withAnimation(.spring(duration: 0.4)) {
            showSuccess = true
        }

        Task {
            try? await Task.sleep(for: .seconds(1.5))
            dismiss()
        }
    }
}

struct ScheduleImportItem: Identifiable {
    let id: UUID = UUID()
    let courseId: String
    var name: String
    var teacher: String
    var location: String
    var colorName: String
    var days: Set<Weekday>
    var startTime: Date
    var endTime: Date
}

struct ImportableCourse {
    let id: String
    let name: String
    let subtitle: String
    let teacher: String
    let location: String
    let source: ImportToScheduleView.ImportSource
}

private struct ScheduleConfigCard: View {
    @Binding var item: ScheduleImportItem
    let confidence: DetectedSchedule.DetectionConfidence
    let onRemove: () -> Void
    let onCollapse: () -> Void

    private let colors = ["blue", "purple", "green", "orange", "teal", "indigo", "pink", "mint", "red", "cyan"]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Divider()
                .padding(.horizontal, 8)

            if confidence == .high {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.caption)
                        .foregroundStyle(.green)
                    Text("Schedule auto-detected from calendar events")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
                .padding(.horizontal, 16)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Days")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 6) {
                    ForEach(Weekday.allCases) { day in
                        Button {
                            if item.days.contains(day) {
                                item.days.remove(day)
                            } else {
                                item.days.insert(day)
                            }
                        } label: {
                            Text(day.initial)
                                .font(.caption2.weight(.bold))
                                .frame(width: 30, height: 30)
                                .background(item.days.contains(day) ? Color.fromName(item.colorName) : Color(.tertiarySystemFill))
                                .foregroundStyle(item.days.contains(day) ? .white : .primary)
                                .clipShape(Circle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Start")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    DatePicker("", selection: $item.startTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("End")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    DatePicker("", selection: $item.endTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }

                Spacer()
            }
            .padding(.horizontal, 16)

            HStack(spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "mappin")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Location", text: $item.location)
                        .font(.subheadline)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 8))

                HStack(spacing: 8) {
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Teacher", text: $item.teacher)
                        .font(.subheadline)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 8))
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(colors, id: \.self) { color in
                        Button {
                            item.colorName = color
                        } label: {
                            Circle()
                                .fill(Color.fromName(color))
                                .frame(width: 24, height: 24)
                                .overlay {
                                    if item.colorName == color {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(.white)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
            }

            if item.days.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                    Text("Select at least one day")
                        .font(.caption)
                }
                .foregroundStyle(.red)
                .padding(.horizontal, 16)
            }

            HStack {
                Spacer()
                Button {
                    onCollapse()
                } label: {
                    Text("Done")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.fromName(item.colorName))
                }
                .padding(.trailing, 16)
            }
        }
        .padding(.bottom, 14)
    }
}
