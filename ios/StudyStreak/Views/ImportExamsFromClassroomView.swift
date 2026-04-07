import SwiftUI

struct ImportExamsFromClassroomView: View {
    let examViewModel: ExamCountdownViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var selectedWorkIds: Set<String> = []
    @State private var isImporting: Bool = false
    @State private var showSuccess: Bool = false
    @State private var importedCount: Int = 0
    @State private var filterType: WorkFilter = .all

    enum WorkFilter: String, CaseIterable {
        case all = "All"
        case quizzes = "Quizzes"
        case upcoming = "Upcoming"

        var icon: String {
            switch self {
            case .all: return "list.bullet"
            case .quizzes: return "questionmark.circle"
            case .upcoming: return "calendar"
            }
        }
    }

    private var importableItems: [(course: GCCourse, work: GCCourseWork)] {
        var items: [(course: GCCourse, work: GCCourseWork)] = []
        for course in classroomViewModel.courses {
            guard let work = classroomViewModel.courseWork[course.id] else { continue }
            for item in work {
                let dominated = examViewModel.isAlreadyImported(workTitle: item.title)
                if dominated { continue }

                switch filterType {
                case .all:
                    items.append((course: course, work: item))
                case .quizzes:
                    let lower = item.title.lowercased()
                    let isExamLike = lower.contains("quiz") || lower.contains("test") || lower.contains("exam") || lower.contains("midterm") || lower.contains("final")
                    if isExamLike {
                        items.append((course: course, work: item))
                    }
                case .upcoming:
                    if let due = item.dueAsDate, due > Date() {
                        items.append((course: course, work: item))
                    }
                }
            }
        }
        return items.sorted { ($0.work.dueAsDate ?? .distantFuture) < ($1.work.dueAsDate ?? .distantFuture) }
    }

    private var alreadyImportedItems: [(course: GCCourse, work: GCCourseWork)] {
        var items: [(course: GCCourse, work: GCCourseWork)] = []
        for course in classroomViewModel.courses {
            guard let work = classroomViewModel.courseWork[course.id] else { continue }
            for item in work {
                if examViewModel.isAlreadyImported(workTitle: item.title) {
                    items.append((course: course, work: item))
                }
            }
        }
        return items
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if !classroomViewModel.isSignedIn {
                        notSignedInCard
                    } else if classroomViewModel.isLoading || classroomViewModel.isSyncing {
                        loadingCard
                    } else {
                        filterBar
                        
                        if importableItems.isEmpty && alreadyImportedItems.isEmpty {
                            emptyState
                        } else {
                            if !importableItems.isEmpty {
                                availableSection
                            }
                            if !alreadyImportedItems.isEmpty {
                                alreadyImportedSection
                            }
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Import from Classroom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .safeAreaInset(edge: .bottom) {
                if !selectedWorkIds.isEmpty {
                    importButton
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
        }
    }

    private var notSignedInCard: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.08))
                    .frame(width: 120, height: 120)
                Image(systemName: "building.columns.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.blue.opacity(0.6))
            }
            Text("Not Connected")
                .font(.title3.bold())
            Text("Sign in to Google Classroom from the Classroom tab first, then come back to import exams and quizzes.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
        .padding(.horizontal, 20)
    }

    private var loadingCard: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Loading coursework...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private var filterBar: some View {
        HStack(spacing: 0) {
            ForEach(WorkFilter.allCases, id: \.rawValue) { filter in
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        filterType = filter
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: filter.icon)
                            .font(.caption2.weight(.semibold))
                        Text(filter.rawValue)
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(filterType == filter ? Color.blue.opacity(0.15) : .clear)
                    .clipShape(.rect(cornerRadius: 9))
                }
                .buttonStyle(.plain)
                .padding(2)
            }
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 11))
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Items Found")
                .font(.headline)
            Text("No matching coursework found in your Google Classroom courses.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 50)
    }

    private var availableSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Available to Import")
                    .font(.title3.bold())
                Spacer()
                if importableItems.count > 1 {
                    Button {
                        withAnimation(.snappy) {
                            if selectedWorkIds.count == importableItems.count {
                                selectedWorkIds.removeAll()
                            } else {
                                selectedWorkIds = Set(importableItems.map { $0.work.id })
                            }
                        }
                    } label: {
                        Text(selectedWorkIds.count == importableItems.count ? "Deselect All" : "Select All")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.blue)
                    }
                }
            }

            ForEach(importableItems, id: \.work.id) { item in
                let isSelected = selectedWorkIds.contains(item.work.id)
                Button {
                    withAnimation(.snappy) {
                        if isSelected {
                            selectedWorkIds.remove(item.work.id)
                        } else {
                            selectedWorkIds.insert(item.work.id)
                        }
                    }
                } label: {
                    workItemRow(course: item.course, work: item.work, isSelected: isSelected)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: isSelected)
            }
        }
    }

    private var alreadyImportedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Already Imported")
                .font(.title3.bold())
                .foregroundStyle(.secondary)

            ForEach(alreadyImportedItems, id: \.work.id) { item in
                HStack(spacing: 12) {
                    workTypeIcon(for: item.work)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.work.title)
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

    private func workItemRow(course: GCCourse, work: GCCourseWork, isSelected: Bool) -> some View {
        HStack(spacing: 12) {
            workTypeIcon(for: work)

            VStack(alignment: .leading, spacing: 4) {
                Text(work.title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    Text(course.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    if let dueStr = work.formattedDueDate {
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.system(size: 9))
                            Text(dueStr)
                        }
                        .font(.caption)
                        .foregroundStyle(dueDateColor(for: work))
                    }
                }

                if let workType = work.workType {
                    Text(workTypeLabel(workType))
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.blue)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            Spacer()

            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundStyle(isSelected ? .blue : Color(.tertiaryLabel))
                .contentTransition(.symbolEffect(.replace))
        }
        .padding(14)
        .background(isSelected ? Color.blue.opacity(0.04) : Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isSelected ? Color.blue.opacity(0.2) : .clear, lineWidth: 1)
        )
    }

    private func workTypeIcon(for work: GCCourseWork) -> some View {
        let lower = work.title.lowercased()
        let icon: String
        let color: Color
        if lower.contains("quiz") {
            icon = "questionmark.circle.fill"
            color = .purple
        } else if lower.contains("test") || lower.contains("exam") {
            icon = "pencil.and.list.clipboard"
            color = .orange
        } else if lower.contains("midterm") {
            icon = "doc.text.fill"
            color = .red
        } else if lower.contains("final") {
            icon = "graduationcap.fill"
            color = .indigo
        } else if lower.contains("project") {
            icon = "folder.fill"
            color = .teal
        } else {
            icon = "doc.fill"
            color = .blue
        }

        return Image(systemName: icon)
            .font(.title3)
            .foregroundStyle(color)
            .frame(width: 40, height: 40)
            .background(color.opacity(0.1))
            .clipShape(.rect(cornerRadius: 10))
    }

    private func dueDateColor(for work: GCCourseWork) -> Color {
        guard let due = work.dueAsDate else { return .secondary }
        if due < Date() { return .red }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: due).day ?? 0
        if days <= 3 { return .orange }
        if days <= 7 { return .blue }
        return .secondary
    }

    private func workTypeLabel(_ workType: String) -> String {
        switch workType {
        case "ASSIGNMENT": return "Assignment"
        case "SHORT_ANSWER_QUESTION": return "Short Answer"
        case "MULTIPLE_CHOICE_QUESTION": return "Multiple Choice"
        default: return workType
        }
    }

    private var importButton: some View {
        Button {
            performImport()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "calendar.badge.plus")
                    .font(.body.weight(.semibold))
                Text("Import \(selectedWorkIds.count) as Exam\(selectedWorkIds.count == 1 ? "" : "s")")
                    .font(.body.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.blue.gradient)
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

    private func performImport() {
        isImporting = true
        var count = 0

        for item in importableItems where selectedWorkIds.contains(item.work.id) {
            examViewModel.importFromClassroom(work: item.work, courseName: item.course.name)
            count += 1
        }

        importedCount = count
        isImporting = false
        selectedWorkIds.removeAll()

        withAnimation(.spring(duration: 0.4)) {
            showSuccess = true
        }

        Task {
            try? await Task.sleep(for: .seconds(1.5))
            dismiss()
        }
    }
}
