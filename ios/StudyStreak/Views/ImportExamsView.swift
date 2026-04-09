import SwiftUI

struct ImportExamsView: View {
    let examViewModel: ExamCountdownViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedSource: ImportSource = .googleClassroom
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var brightspaceViewModel = BrightspaceViewModel()
    @State private var selectedIds: Set<String> = []
    @State private var isImporting: Bool = false
    @State private var showSuccess: Bool = false
    @State private var importedCount: Int = 0
    @State private var filterType: WorkFilter = .all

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

    enum WorkFilter: String, CaseIterable {
        case all = "All"
        case exams = "Exams/Quizzes"
        case upcoming = "Upcoming"

        var icon: String {
            switch self {
            case .all: return "list.bullet"
            case .exams: return "questionmark.circle"
            case .upcoming: return "calendar"
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                sourceSelector
                    .padding(.horizontal)
                    .padding(.top, 8)

                ScrollView {
                    VStack(spacing: 16) {
                        filterBar
                            .padding(.top, 12)

                        switch selectedSource {
                        case .googleClassroom:
                            googleClassroomContent
                        case .brightspace:
                            brightspaceContent
                        }
                    }
                    .padding(.horizontal)
                    .padding(.bottom, 100)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Import Exams")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !selectedIds.isEmpty {
                    importButton
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
            .onChange(of: selectedSource) { _, _ in
                selectedIds.removeAll()
                filterType = .all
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
                    HStack(spacing: 6) {
                        Image(systemName: source.icon)
                            .font(.caption.weight(.semibold))
                        Text(source.rawValue)
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selectedSource == source ? source.color.opacity(0.15) : .clear)
                    .foregroundStyle(selectedSource == source ? source.color : .secondary)
                    .clipShape(.rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .padding(2)
            }
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - Filter Bar

    private var filterBar: some View {
        HStack(spacing: 0) {
            ForEach(WorkFilter.allCases, id: \.rawValue) { filter in
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        filterType = filter
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: filter.icon)
                            .font(.caption2.weight(.semibold))
                        Text(filter.rawValue)
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(filterType == filter ? Color.accentColor.opacity(0.12) : .clear)
                    .foregroundStyle(filterType == filter ? .primary : .secondary)
                    .clipShape(.rect(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .padding(2)
            }
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 10))
    }

    // MARK: - Google Classroom Content

    @ViewBuilder
    private var googleClassroomContent: some View {
        if !classroomViewModel.isSignedIn {
            notConnectedCard(
                title: "Google Classroom",
                message: "Sign in to Google Classroom from the Classroom tab first, then come back to import exams.",
                icon: "building.columns.fill",
                color: .blue
            )
        } else if classroomViewModel.isLoading || classroomViewModel.isSyncing {
            loadingCard
        } else {
            let items = gcImportableItems
            let imported = gcAlreadyImportedItems

            if items.isEmpty && imported.isEmpty {
                emptyState(source: "Google Classroom")
            } else {
                if !items.isEmpty {
                    importableSection(title: "Available to Import", count: items.count) {
                        ForEach(items, id: \.id) { item in
                            let isSelected = selectedIds.contains(item.id)
                            Button {
                                withAnimation(.snappy) {
                                    if isSelected { selectedIds.remove(item.id) }
                                    else { selectedIds.insert(item.id) }
                                }
                            } label: {
                                importItemRow(
                                    title: item.title,
                                    subtitle: item.courseName,
                                    dueDate: item.dueDate,
                                    icon: item.icon,
                                    iconColor: item.iconColor,
                                    isSelected: isSelected
                                )
                            }
                            .buttonStyle(.plain)
                            .sensoryFeedback(.selection, trigger: isSelected)
                        }
                    }
                }

                if !imported.isEmpty {
                    alreadyImportedSection(items: imported)
                }
            }
        }
    }

    // MARK: - Brightspace Content

    @ViewBuilder
    private var brightspaceContent: some View {
        if !brightspaceViewModel.isSignedIn {
            notConnectedCard(
                title: "Brightspace",
                message: "Sign in to Brightspace from the Brightspace section first, then come back to import exams.",
                icon: "graduationcap.fill",
                color: .orange
            )
        } else if brightspaceViewModel.isLoading || brightspaceViewModel.isSyncing {
            loadingCard
        } else {
            let items = bsImportableItems
            let imported = bsAlreadyImportedItems

            if items.isEmpty && imported.isEmpty {
                emptyState(source: "Brightspace")
            } else {
                if !items.isEmpty {
                    importableSection(title: "Available to Import", count: items.count) {
                        ForEach(items, id: \.id) { item in
                            let isSelected = selectedIds.contains(item.id)
                            Button {
                                withAnimation(.snappy) {
                                    if isSelected { selectedIds.remove(item.id) }
                                    else { selectedIds.insert(item.id) }
                                }
                            } label: {
                                importItemRow(
                                    title: item.title,
                                    subtitle: item.courseName,
                                    dueDate: item.dueDate,
                                    icon: item.icon,
                                    iconColor: item.iconColor,
                                    isSelected: isSelected
                                )
                            }
                            .buttonStyle(.plain)
                            .sensoryFeedback(.selection, trigger: isSelected)
                        }
                    }
                }

                if !imported.isEmpty {
                    alreadyImportedSection(items: imported)
                }
            }
        }
    }

    // MARK: - Shared UI Components

    private func notConnectedCard(title: String, message: String, icon: String, color: Color) -> some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.08))
                    .frame(width: 120, height: 120)
                Circle()
                    .fill(color.opacity(0.04))
                    .frame(width: 88, height: 88)
                Image(systemName: icon)
                    .font(.system(size: 40))
                    .foregroundStyle(color.opacity(0.6))
            }
            VStack(spacing: 8) {
                Text("\(title) Not Connected")
                    .font(.title3.bold())
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
        .padding(.horizontal, 20)
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Loading courses...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private func emptyState(source: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Items Found")
                .font(.headline)
            Text("No matching items found in your \(source) courses.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private func importableSection<Content: View>(title: String, count: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(title)
                    .font(.title3.bold())
                Spacer()
                if count > 1 {
                    Button {
                        withAnimation(.snappy) {
                            let allIds: Set<String>
                            switch selectedSource {
                            case .googleClassroom:
                                allIds = Set(gcImportableItems.map(\.id))
                            case .brightspace:
                                allIds = Set(bsImportableItems.map(\.id))
                            }
                            if selectedIds == allIds {
                                selectedIds.removeAll()
                            } else {
                                selectedIds = allIds
                            }
                        }
                    } label: {
                        let allSelected: Bool = {
                            switch selectedSource {
                            case .googleClassroom:
                                return selectedIds.count == gcImportableItems.count && !gcImportableItems.isEmpty
                            case .brightspace:
                                return selectedIds.count == bsImportableItems.count && !bsImportableItems.isEmpty
                            }
                        }()
                        Text(allSelected ? "Deselect All" : "Select All")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(selectedSource.color)
                    }
                }
            }
            content()
        }
    }

    private func importItemRow(title: String, subtitle: String, dueDate: Date?, icon: String, iconColor: Color, isSelected: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(iconColor)
                .frame(width: 40, height: 40)
                .background(iconColor.opacity(0.1))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if let due = dueDate {
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.system(size: 9))
                            Text(due.formatted(.dateTime.month(.abbreviated).day()))
                        }
                        .font(.caption)
                        .foregroundStyle(dueDateColor(due))
                    }
                }
            }

            Spacer()

            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isSelected ? selectedSource.color : Color(.tertiaryLabel))
                .contentTransition(.symbolEffect(.replace))
        }
        .padding(14)
        .background(isSelected ? selectedSource.color.opacity(0.04) : Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isSelected ? selectedSource.color.opacity(0.2) : .clear, lineWidth: 1)
        )
    }

    private func alreadyImportedSection(items: [ImportItem]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Already Imported")
                .font(.title3.bold())
                .foregroundStyle(.secondary)

            ForEach(items, id: \.id) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.title3)
                        .foregroundStyle(item.iconColor)
                        .frame(width: 40, height: 40)
                        .background(item.iconColor.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 10))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.title)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 10))
                            Text("In exam list")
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

    // MARK: - Import Button

    private var importButton: some View {
        Button {
            performImport()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "calendar.badge.plus")
                    .font(.body.weight(.semibold))
                Text("Import \(selectedIds.count) as Exam\(selectedIds.count == 1 ? "" : "s")")
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(selectedSource.color.gradient)
            .foregroundStyle(.white)
            .clipShape(.rect(cornerRadius: 14))
        }
        .disabled(isImporting)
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
            Text("\(importedCount) Exam\(importedCount == 1 ? "" : "s") Imported")
                .font(.title3.weight(.bold))
            Text("Added to your exam countdown")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Data Models

    struct ImportItem: Identifiable {
        let id: String
        let title: String
        let courseName: String
        let dueDate: Date?
        let icon: String
        let iconColor: Color
    }

    // MARK: - Google Classroom Data

    private var gcImportableItems: [ImportItem] {
        var items: [ImportItem] = []
        for course in classroomViewModel.courses {
            guard let work = classroomViewModel.courseWork[course.id] else { continue }
            for item in work {
                guard !examViewModel.isAlreadyImported(workTitle: item.title) else { continue }
                guard matchesFilter(title: item.title, dueDate: item.dueAsDate) else { continue }
                let (icon, color) = examIcon(for: item.title)
                items.append(ImportItem(
                    id: "gc-\(item.id)",
                    title: item.title,
                    courseName: course.name,
                    dueDate: item.dueAsDate,
                    icon: icon,
                    iconColor: color
                ))
            }
        }
        return items.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
    }

    private var gcAlreadyImportedItems: [ImportItem] {
        var items: [ImportItem] = []
        for course in classroomViewModel.courses {
            guard let work = classroomViewModel.courseWork[course.id] else { continue }
            for item in work {
                guard examViewModel.isAlreadyImported(workTitle: item.title) else { continue }
                let (icon, color) = examIcon(for: item.title)
                items.append(ImportItem(
                    id: "gc-\(item.id)",
                    title: item.title,
                    courseName: course.name,
                    dueDate: item.dueAsDate,
                    icon: icon,
                    iconColor: color
                ))
            }
        }
        return items
    }

    // MARK: - Brightspace Data

    private var bsImportableItems: [ImportItem] {
        var items: [ImportItem] = []
        let now = Date()

        for enrollment in brightspaceViewModel.activeCourses {
            let orgId = enrollment.orgUnit.id
            let courseName = enrollment.orgUnit.name

            let quizzes = brightspaceViewModel.quizzesForCourse(orgId)
            for quiz in quizzes {
                let title = quiz.name ?? "Quiz"
                guard !examViewModel.isAlreadyImported(workTitle: title) else { continue }
                guard matchesFilter(title: title, dueDate: quiz.dueAsDate) else { continue }
                let (icon, color) = examIcon(for: title)
                items.append(ImportItem(
                    id: "bs-quiz-\(quiz.id)",
                    title: title,
                    courseName: courseName,
                    dueDate: quiz.dueAsDate,
                    icon: icon,
                    iconColor: color
                ))
            }

            let folders = brightspaceViewModel.assignmentsForCourse(orgId)
            for folder in folders {
                let title = folder.name
                guard !examViewModel.isAlreadyImported(workTitle: title) else { continue }
                guard matchesFilter(title: title, dueDate: folder.dueAsDate) else { continue }
                let (icon, color) = examIcon(for: title)
                items.append(ImportItem(
                    id: "bs-folder-\(folder.id)",
                    title: title,
                    courseName: courseName,
                    dueDate: folder.dueAsDate,
                    icon: icon,
                    iconColor: color
                ))
            }

            let events = brightspaceViewModel.eventsForCourse(orgId)
            for event in events {
                let title = event.title ?? "Event"
                guard !examViewModel.isAlreadyImported(workTitle: title) else { continue }
                guard matchesFilter(title: title, dueDate: event.startAsDate) else { continue }
                guard event.startAsDate ?? .distantPast > now else { continue }
                let (icon, color) = examIcon(for: title)
                items.append(ImportItem(
                    id: "bs-event-\(event.id)",
                    title: title,
                    courseName: courseName,
                    dueDate: event.startAsDate,
                    icon: icon,
                    iconColor: color
                ))
            }
        }

        return items.sorted { ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
    }

    private var bsAlreadyImportedItems: [ImportItem] {
        var items: [ImportItem] = []

        for enrollment in brightspaceViewModel.activeCourses {
            let orgId = enrollment.orgUnit.id
            let courseName = enrollment.orgUnit.name

            for quiz in brightspaceViewModel.quizzesForCourse(orgId) {
                let title = quiz.name ?? "Quiz"
                guard examViewModel.isAlreadyImported(workTitle: title) else { continue }
                let (icon, color) = examIcon(for: title)
                items.append(ImportItem(id: "bs-quiz-\(quiz.id)", title: title, courseName: courseName, dueDate: quiz.dueAsDate, icon: icon, iconColor: color))
            }

            for folder in brightspaceViewModel.assignmentsForCourse(orgId) {
                guard examViewModel.isAlreadyImported(workTitle: folder.name) else { continue }
                let (icon, color) = examIcon(for: folder.name)
                items.append(ImportItem(id: "bs-folder-\(folder.id)", title: folder.name, courseName: courseName, dueDate: folder.dueAsDate, icon: icon, iconColor: color))
            }
        }

        return items
    }

    // MARK: - Helpers

    private func matchesFilter(title: String, dueDate: Date?) -> Bool {
        switch filterType {
        case .all:
            return true
        case .exams:
            let lower = title.lowercased()
            return lower.contains("quiz") || lower.contains("test") || lower.contains("exam") ||
                   lower.contains("midterm") || lower.contains("final")
        case .upcoming:
            guard let due = dueDate else { return false }
            return due > Date()
        }
    }

    private func examIcon(for title: String) -> (String, Color) {
        let lower = title.lowercased()
        if lower.contains("quiz") { return ("questionmark.circle.fill", .purple) }
        if lower.contains("test") || lower.contains("exam") { return ("pencil.and.list.clipboard", .orange) }
        if lower.contains("midterm") { return ("doc.text.fill", .red) }
        if lower.contains("final") { return ("graduationcap.fill", .indigo) }
        if lower.contains("project") { return ("folder.fill", .teal) }
        if lower.contains("lab") { return ("flask.fill", .green) }
        if lower.contains("present") { return ("person.wave.2.fill", .pink) }
        return ("doc.fill", .blue)
    }

    private func dueDateColor(_ date: Date) -> Color {
        if date < Date() { return .red }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: date).day ?? 0
        if days <= 3 { return .orange }
        if days <= 7 { return .blue }
        return .secondary
    }

    // MARK: - Import

    private func performImport() {
        isImporting = true
        var count = 0

        switch selectedSource {
        case .googleClassroom:
            for item in gcImportableItems where selectedIds.contains(item.id) {
                for course in classroomViewModel.courses {
                    guard let work = classroomViewModel.courseWork[course.id] else { continue }
                    for w in work where "gc-\(w.id)" == item.id {
                        examViewModel.importFromClassroom(work: w, courseName: course.name)
                        count += 1
                    }
                }
            }

        case .brightspace:
            for item in bsImportableItems where selectedIds.contains(item.id) {
                for enrollment in brightspaceViewModel.activeCourses {
                    let orgId = enrollment.orgUnit.id
                    let courseName = enrollment.orgUnit.name

                    if item.id.hasPrefix("bs-quiz-") {
                        let quizIdStr = String(item.id.dropFirst(8))
                        if let quizId = Int(quizIdStr),
                           let quiz = brightspaceViewModel.quizzesForCourse(orgId).first(where: { $0.id == quizId }) {
                            examViewModel.importFromBrightspaceQuiz(quiz, courseName: courseName)
                            count += 1
                        }
                    } else if item.id.hasPrefix("bs-folder-") {
                        let folderIdStr = String(item.id.dropFirst(10))
                        if let folderId = Int(folderIdStr),
                           let folder = brightspaceViewModel.assignmentsForCourse(orgId).first(where: { $0.id == folderId }) {
                            examViewModel.importFromBrightspaceDropbox(folder, courseName: courseName)
                            count += 1
                        }
                    } else if item.id.hasPrefix("bs-event-") {
                        let eventIdStr = String(item.id.dropFirst(9))
                        if let eventId = Int(eventIdStr),
                           let event = brightspaceViewModel.eventsForCourse(orgId).first(where: { $0.id == eventId }) {
                            examViewModel.importFromBrightspaceEvent(event, courseName: courseName)
                            count += 1
                        }
                    }
                }
            }
        }

        importedCount = count
        isImporting = false
        selectedIds.removeAll()

        withAnimation(.spring(duration: 0.4)) {
            showSuccess = true
        }

        Task {
            try? await Task.sleep(for: .seconds(1.5))
            dismiss()
        }
    }
}
