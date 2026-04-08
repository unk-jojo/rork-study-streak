import SwiftUI

struct ImportToScheduleView: View {
    let scheduleViewModel: ClassScheduleViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var brightspaceViewModel = BrightspaceViewModel()
    @State private var selectedSource: ImportSource = .googleClassroom
    @State private var selectedItems: [ScheduleImportItem] = []
    @State private var isImporting: Bool = false
    @State private var showSuccess: Bool = false
    @State private var importedCount: Int = 0
    @State private var detectedSchedules: [DetectedSchedule] = []
    @State private var isDetecting: Bool = false
    @State private var expandedItemId: String?

    private let detectionService = ScheduleDetectionService.shared

    enum ImportSource: String, CaseIterable {
        case googleClassroom = "Google Classroom"
        case brightspace = "Brightspace"

        var icon: String {
            switch self {
            case .googleClassroom: return "building.columns.fill"
            case .brightspace: return "graduationcap.fill"
            }
        }

        var color: Color {
            switch self {
            case .googleClassroom: return .blue
            case .brightspace: return .orange
            }
        }
    }

    private var isSourceSignedIn: Bool {
        switch selectedSource {
        case .googleClassroom: return classroomViewModel.isSignedIn
        case .brightspace: return brightspaceViewModel.isSignedIn
        }
    }

    private var isSourceLoading: Bool {
        switch selectedSource {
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
                    if !isSourceSignedIn {
                        notSignedInCard
                    } else if isSourceLoading || isDetecting {
                        loadingCard
                    } else if detectedSchedules.isEmpty {
                        emptyCourses
                    } else {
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
            .onChange(of: selectedSource) { _, _ in
                selectedItems.removeAll()
                expandedItemId = nil
                runDetection()
            }
            .onAppear {
                runDetection()
            }
        }
    }

    private var sourceSelector: some View {
        HStack(spacing: 0) {
            ForEach(ImportSource.allCases, id: \.rawValue) { source in
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        selectedSource = source
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: source.icon)
                            .font(.caption.weight(.semibold))
                        Text(source.rawValue)
                            .font(.caption.weight(.semibold))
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

    private var importButton: some View {
        let hasInvalidItems = selectedItems.contains { $0.days.isEmpty }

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
            .background(hasInvalidItems ? Color.gray.gradient : selectedSource.color.gradient)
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
