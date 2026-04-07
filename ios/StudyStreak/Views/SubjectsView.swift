import SwiftUI

enum SubjectSortOption: String, CaseIterable {
    case name = "Name"
    case recentActivity = "Recent"
    case mostStudied = "Most Studied"
    case difficulty = "Difficulty"
    case favorite = "Favorites"

    var icon: String {
        switch self {
        case .name: return "textformat.abc"
        case .recentActivity: return "clock.arrow.circlepath"
        case .mostStudied: return "chart.bar.fill"
        case .difficulty: return "speedometer"
        case .favorite: return "heart.fill"
        }
    }
}

enum SubjectFilterOption: String, CaseIterable {
    case all = "All"
    case active = "Active"
    case favorites = "Favorites"
    case archived = "Archived"
}

struct SubjectsView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var brightspaceViewModel = BrightspaceViewModel()
    @State private var showAddSheet: Bool = false
    @State private var showImportSheet: Bool = false
    @State private var showBSImportSheet: Bool = false
    @State private var editingSubject: Subject?
    @State private var sortOption: SubjectSortOption = .name
    @State private var filterOption: SubjectFilterOption = .active
    @State private var searchText: String = ""
    @State private var showGridLayout: Bool = false

    private var filteredSubjects: [Subject] {
        var result: [Subject]
        switch filterOption {
        case .all: result = viewModel.subjects
        case .active: result = viewModel.activeSubjects
        case .favorites: result = viewModel.favoriteSubjects
        case .archived: result = viewModel.archivedSubjects
        }

        if !searchText.isEmpty {
            result = result.filter { $0.name.localizedStandardContains(searchText) }
        }

        switch sortOption {
        case .name:
            result.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .recentActivity:
            result.sort { a, b in
                let aLast = viewModel.lastStudiedDate(for: a) ?? .distantPast
                let bLast = viewModel.lastStudiedDate(for: b) ?? .distantPast
                return aLast > bLast
            }
        case .mostStudied:
            result.sort { viewModel.totalStudyHours(for: $0) > viewModel.totalStudyHours(for: $1) }
        case .difficulty:
            let order: [SubjectDifficulty] = [.advanced, .hard, .medium, .easy]
            result.sort { order.firstIndex(of: $0.difficulty)! < order.firstIndex(of: $1.difficulty)! }
        case .favorite:
            result.sort { ($0.isFavorite ? 0 : 1) < ($1.isFavorite ? 0 : 1) }
        }

        return result
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                if viewModel.subjects.isEmpty {
                    emptyState
                        .padding(.top, 100)
                } else {
                    VStack(spacing: 16) {
                        overviewCards

                        filterBar

                        if filteredSubjects.isEmpty {
                            noResultsState
                                .padding(.top, 40)
                        } else if showGridLayout {
                            gridContent
                        } else {
                            listContent
                        }
                    }
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Subjects")
            .searchable(text: $searchText, prompt: "Search subjects")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Button {
                            showAddSheet = true
                        } label: {
                            Label("New Subject", systemImage: "plus")
                        }
                        Button {
                            showImportSheet = true
                        } label: {
                            Label("Import from Classroom", systemImage: "graduationcap.fill")
                        }
                        Button {
                            showBSImportSheet = true
                        } label: {
                            Label("Import from Brightspace", systemImage: "building.columns.fill")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
                ToolbarItemGroup(placement: .secondaryAction) {
                    Button {
                        withAnimation(.snappy) { showGridLayout.toggle() }
                    } label: {
                        Label(showGridLayout ? "List" : "Grid", systemImage: showGridLayout ? "list.bullet" : "square.grid.2x2")
                    }

                    Menu {
                        ForEach(SubjectSortOption.allCases, id: \.self) { option in
                            Button {
                                withAnimation(.snappy) { sortOption = option }
                            } label: {
                                HStack {
                                    Label(option.rawValue, systemImage: option.icon)
                                    if sortOption == option {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down.circle")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddSubjectSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showImportSheet) {
                ImportClassroomCoursesView(viewModel: viewModel, classroomViewModel: classroomViewModel)
            }
            .sheet(isPresented: $showBSImportSheet) {
                ImportBrightspaceCoursesView(viewModel: viewModel, brightspaceViewModel: brightspaceViewModel)
            }
            .sheet(item: $editingSubject) { subject in
                EditSubjectSheet(viewModel: viewModel, subject: subject)
            }
            .navigationDestination(for: UUID.self) { subjectId in
                if let subject = viewModel.subject(for: subjectId) {
                    SubjectDetailView(subject: subject, viewModel: viewModel)
                }
            }
        }
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(SubjectFilterOption.allCases, id: \.self) { option in
                    let isSelected = filterOption == option
                    let count: Int = {
                        switch option {
                        case .all: return viewModel.subjects.count
                        case .active: return viewModel.activeSubjects.count
                        case .favorites: return viewModel.favoriteSubjects.count
                        case .archived: return viewModel.archivedSubjects.count
                        }
                    }()

                    Button {
                        withAnimation(.snappy) { filterOption = option }
                    } label: {
                        HStack(spacing: 4) {
                            Text(option.rawValue)
                                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                            Text("\(count)")
                                .font(.caption2.weight(.bold))
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(isSelected ? Color.orange.opacity(0.2) : Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                        }
                        .foregroundStyle(isSelected ? .orange : .secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(isSelected ? Color.orange.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }

    private var listContent: some View {
        LazyVStack(spacing: 12) {
            ForEach(filteredSubjects) { subject in
                NavigationLink(value: subject.id) {
                    SubjectCard(subject: subject, viewModel: viewModel, onToggleFavorite: {
                        withAnimation(.snappy) { viewModel.toggleFavorite(subject) }
                    })
                }
                .buttonStyle(.plain)
                .contextMenu {
                    subjectContextMenu(for: subject)
                }
            }
        }
    }

    private var gridContent: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ForEach(filteredSubjects) { subject in
                NavigationLink(value: subject.id) {
                    SubjectGridCard(subject: subject, viewModel: viewModel)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    subjectContextMenu(for: subject)
                }
            }
        }
    }

    @ViewBuilder
    private func subjectContextMenu(for subject: Subject) -> some View {
        Button {
            withAnimation(.snappy) { viewModel.toggleFavorite(subject) }
        } label: {
            Label(subject.isFavorite ? "Unfavorite" : "Favorite", systemImage: subject.isFavorite ? "heart.slash" : "heart")
        }
        Button {
            editingSubject = subject
        } label: {
            Label("Edit", systemImage: "pencil")
        }
        Button {
            withAnimation(.snappy) {
                viewModel.toggleArchiveSubject(subject)
            }
        } label: {
            Label(
                subject.isArchived ? "Unarchive" : "Archive",
                systemImage: subject.isArchived ? "tray.and.arrow.up" : "archivebox"
            )
        }
        Button(role: .destructive) {
            withAnimation(.snappy) {
                viewModel.deleteSubject(subject)
            }
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.1))
                    .frame(width: 100, height: 100)

                Image(systemName: "books.vertical.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse)
            }

            VStack(spacing: 8) {
                Text("No Subjects Yet")
                    .font(.title3.weight(.bold))

                Text("Add your first subject to start\ntracking your study progress")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showAddSheet = true
            } label: {
                Label("Add Subject", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .frame(maxWidth: .infinity)
    }

    private var noResultsState: some View {
        VStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .font(.title)
                .foregroundStyle(.tertiary)
            Text("No subjects found")
                .font(.subheadline.weight(.medium))
            Text("Try a different search or filter")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var overviewCards: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                OverviewStatCard(
                    icon: "books.vertical.fill",
                    value: "\(viewModel.activeSubjects.count)",
                    label: "Active",
                    color: .blue
                )
                OverviewStatCard(
                    icon: "clock.fill",
                    value: "\(Int(viewModel.todayTotalMinutes))",
                    label: "Min Today",
                    color: .orange
                )
                OverviewStatCard(
                    icon: "checkmark.seal.fill",
                    value: goalsMetCount,
                    label: "Goals Met",
                    color: .green
                )
                OverviewStatCard(
                    icon: "heart.fill",
                    value: "\(viewModel.favoriteSubjects.count)",
                    label: "Favorites",
                    color: .pink
                )
            }

            if let needsAttention = subjectNeedingAttention {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.yellow)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Needs Attention")
                            .font(.caption.weight(.semibold))
                        Text("\(needsAttention.name) hasn't been studied recently")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: needsAttention.iconName)
                        .font(.caption)
                        .foregroundStyle(Color.fromName(needsAttention.colorName))
                        .frame(width: 28, height: 28)
                        .background(Color.fromName(needsAttention.colorName).opacity(0.12))
                        .clipShape(.rect(cornerRadius: 7))
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }
        }
    }

    private var subjectNeedingAttention: Subject? {
        viewModel.activeSubjects
            .compactMap { subject -> (Subject, Int)? in
                guard let days = viewModel.daysSinceLastStudied(for: subject), days >= 3 else { return nil }
                return (subject, days)
            }
            .max(by: { $0.1 < $1.1 })?
            .0
    }

    private var goalsMetCount: String {
        let met = viewModel.activeSubjects.filter { viewModel.todayProgress(for: $0) >= 1.0 }.count
        return "\(met)/\(viewModel.activeSubjects.count)"
    }
}

private struct OverviewStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.subheadline, design: .rounded).bold())
                .monospacedDigit()
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct SubjectCard: View {
    let subject: Subject
    let viewModel: StudyViewModel
    let onToggleFavorite: () -> Void

    private var color: Color { Color.fromName(subject.colorName) }
    private var progress: Double { viewModel.todayProgress(for: subject) }
    private var todayMin: Int { Int(viewModel.todayMinutes(for: subject)) }
    private var weeklyHours: Double { viewModel.totalHoursThisWeek(for: subject) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.7)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 50, height: 50)

                    Image(systemName: subject.iconName)
                        .font(.title3)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(subject.name)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        if subject.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.pink)
                        }

                        if subject.isLinkedToClassroom {
                            Image(systemName: "graduationcap.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.green)
                        }

                        if subject.isLinkedToBrightspace {
                            Image(systemName: "building.columns.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.orange)
                        }

                        if subject.isArchived {
                            Text("Archived")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(.gray)
                                .clipShape(Capsule())
                        }
                    }

                    HStack(spacing: 6) {
                        HStack(spacing: 3) {
                            Image(systemName: subject.difficulty.icon)
                                .font(.system(size: 8))
                            Text(subject.difficulty.label)
                                .font(.caption2.weight(.medium))
                        }
                        .foregroundStyle(Color.fromName(subject.difficulty.color))

                        if !subject.teacherName.isEmpty {
                            Text("·")
                                .font(.caption2)
                                .foregroundStyle(.quaternary)
                            Text(subject.teacherName)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }

                    if !subject.tags.isEmpty {
                        HStack(spacing: 4) {
                            ForEach(subject.tags.prefix(3), id: \.self) { tag in
                                Text(tag)
                                    .font(.system(size: 9, weight: .medium))
                                    .foregroundStyle(color)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(color.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                Spacer()

                VStack(spacing: 6) {
                    progressBadge

                    if let days = viewModel.daysSinceLastStudied(for: subject), days > 0 {
                        Text(days == 1 ? "1d ago" : "\(days)d ago")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(16)

            progressBar
                .padding(.horizontal, 16)

            HStack(spacing: 0) {
                miniStat(value: "\(todayMin)", label: "Today", suffix: "min")
                miniDivider
                miniStat(value: String(format: "%.1f", weeklyHours), label: "Week", suffix: "hrs")
                miniDivider
                miniStat(value: "\(viewModel.streak(for: subject))", label: "Streak", suffix: "days")
                miniDivider
                miniStat(value: improvementLabel, label: "Trend", suffix: "")
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 8)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(subject.isArchived ? 0.7 : 1.0)
    }

    private var miniDivider: some View {
        Rectangle()
            .fill(Color(.separator))
            .frame(width: 0.5, height: 28)
    }

    private var progressBadge: some View {
        Group {
            if progress >= 1.0 {
                Image(systemName: "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: progress >= 1.0)
            } else {
                ZStack {
                    Circle()
                        .stroke(Color(.quaternarySystemFill), lineWidth: 3.5)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(color, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 40, height: 40)
            }
        }
    }

    private var progressBar: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(.quaternarySystemFill))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.8), color],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(geo.size.width * progress, 0))
                    .animation(.spring(duration: 0.5), value: progress)
            }
        }
        .frame(height: 5)
    }

    private func miniStat(value: String, label: String, suffix: String) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Text(value)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(.primary)
                if !suffix.isEmpty {
                    Text(suffix)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }

    private var improvementLabel: String {
        guard let pct = viewModel.improvementPercentage(for: subject) else { return "--" }
        let sign = pct >= 0 ? "+" : ""
        return "\(sign)\(Int(pct))%"
    }
}

private struct SubjectGridCard: View {
    let subject: Subject
    let viewModel: StudyViewModel

    private var color: Color { Color.fromName(subject.colorName) }
    private var progress: Double { viewModel.todayProgress(for: subject) }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 42, height: 42)

                    Image(systemName: subject.iconName)
                        .font(.body)
                        .foregroundStyle(.white)
                }

                Spacer()

                if subject.isLinkedToClassroom {
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.green)
                }

                if subject.isLinkedToBrightspace {
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.orange)
                }

                if subject.isFavorite {
                    Image(systemName: "heart.fill")
                        .font(.caption)
                        .foregroundStyle(.pink)
                }

                if progress >= 1.0 {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(subject.name)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 3) {
                    Image(systemName: subject.difficulty.icon)
                        .font(.system(size: 7))
                    Text(subject.difficulty.label)
                        .font(.system(size: 10, weight: .medium))
                }
                .foregroundStyle(Color.fromName(subject.difficulty.color))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.quaternarySystemFill))
                        Capsule()
                            .fill(color)
                            .frame(width: max(geo.size.width * progress, 0))
                    }
                }
                .frame(height: 4)

                HStack {
                    Text("\(Int(viewModel.todayMinutes(for: subject)))m today")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(color)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .opacity(subject.isArchived ? 0.7 : 1.0)
    }
}

struct AddSubjectSheet: View {
    let viewModel: StudyViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var selectedIcon: String = Subject.availableIcons[0]
    @State private var selectedColor: String = Subject.availableColors[0]
    @State private var dailyGoal: Double = 30
    @State private var difficulty: SubjectDifficulty = .medium
    @State private var notes: String = ""
    @State private var weeklyGoalDays: Double = 5
    @State private var teacherName: String = ""
    @State private var roomNumber: String = ""
    @State private var selectedTags: Set<String> = []
    @State private var targetGrade: String = ""
    @State private var showMoreOptions: Bool = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    previewCard
                }
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))

                Section {
                    TextField("Subject Name", text: $name)
                        .font(.body)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Daily Goal")
                                .font(.subheadline)
                            Spacer()
                            Text("\(Int(dailyGoal)) min")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.fromName(selectedColor))
                        }
                        Slider(value: $dailyGoal, in: 5...180, step: 5)
                            .tint(Color.fromName(selectedColor))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Weekly Goal")
                                .font(.subheadline)
                            Spacer()
                            Text("\(Int(weeklyGoalDays)) days/week")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.fromName(selectedColor))
                        }
                        Slider(value: $weeklyGoalDays, in: 1...7, step: 1)
                            .tint(Color.fromName(selectedColor))
                    }
                }

                Section("Difficulty") {
                    HStack(spacing: 8) {
                        ForEach(SubjectDifficulty.allCases, id: \.self) { level in
                            let isSelected = difficulty == level
                            Button {
                                difficulty = level
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: level.icon)
                                        .font(.body)
                                    Text(level.label)
                                        .font(.caption2.weight(.medium))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(isSelected ? Color.fromName(level.color).opacity(0.15) : Color(.tertiarySystemFill))
                                .foregroundStyle(isSelected ? Color.fromName(level.color) : .secondary)
                                .clipShape(.rect(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? Color.fromName(level.color) : .clear, lineWidth: 1.5)
                                )
                            }
                        }
                    }
                }

                Section("Tags") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], spacing: 8) {
                        ForEach(Subject.suggestedTags, id: \.self) { tag in
                            let isSelected = selectedTags.contains(tag)
                            Button {
                                if isSelected {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(isSelected ? .semibold : .regular))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity)
                                    .background(isSelected ? Color.fromName(selectedColor).opacity(0.15) : Color(.tertiarySystemFill))
                                    .foregroundStyle(isSelected ? Color.fromName(selectedColor) : .secondary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                Section {
                    Button {
                        withAnimation(.snappy) { showMoreOptions.toggle() }
                    } label: {
                        HStack {
                            Label("More Details", systemImage: "ellipsis.circle")
                                .font(.subheadline)
                            Spacer()
                            Image(systemName: "chevron.down")
                                .font(.caption2.weight(.semibold))
                                .rotationEffect(.degrees(showMoreOptions ? 180 : 0))
                                .foregroundStyle(.secondary)
                        }
                    }

                    if showMoreOptions {
                        TextField("Teacher Name", text: $teacherName)
                        TextField("Room Number", text: $roomNumber)
                        Picker("Target Grade", selection: $targetGrade) {
                            Text("None").tag("")
                            ForEach(Subject.gradeOptions.dropFirst(), id: \.self) { grade in
                                Text(grade).tag(grade)
                            }
                        }
                        TextField("Notes", text: $notes, axis: .vertical)
                            .lineLimit(3...6)
                    }
                }

                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 12)], spacing: 12) {
                        ForEach(Subject.availableIcons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .foregroundStyle(selectedIcon == icon ? .white : .primary)
                                    .frame(width: 44, height: 44)
                                    .background(selectedIcon == icon ? Color.fromName(selectedColor) : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                        }
                    }
                }

                Section("Color") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 12)], spacing: 12) {
                        ForEach(Subject.availableColors, id: \.self) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(Color.fromName(color))
                                    .frame(width: 36, height: 36)
                                    .overlay {
                                        if selectedColor == color {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                        }
                    }
                }
            }
            .navigationTitle("New Subject")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let subject = Subject(
                            name: name,
                            iconName: selectedIcon,
                            colorName: selectedColor,
                            dailyGoalMinutes: Int(dailyGoal),
                            difficulty: difficulty,
                            notes: notes,
                            weeklyGoalDays: Int(weeklyGoalDays),
                            teacherName: teacherName,
                            roomNumber: roomNumber,
                            tags: Array(selectedTags),
                            targetGrade: targetGrade
                        )
                        viewModel.addSubject(subject)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }

    private var previewCard: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(
                        LinearGradient(
                            colors: [Color.fromName(selectedColor), Color.fromName(selectedColor).opacity(0.7)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)

                Image(systemName: selectedIcon)
                    .font(.title2)
                    .foregroundStyle(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(name.isEmpty ? "Subject Name" : name)
                    .font(.headline)
                    .foregroundStyle(name.isEmpty ? .tertiary : .primary)

                HStack(spacing: 6) {
                    Text("Goal: \(Int(dailyGoal)) min/day")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 3) {
                        Image(systemName: difficulty.icon)
                            .font(.system(size: 8))
                        Text(difficulty.label)
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(Color.fromName(difficulty.color))
                }

                if !selectedTags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(Array(selectedTags).prefix(3), id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(Color.fromName(selectedColor))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.fromName(selectedColor).opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            Spacer()
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

struct EditSubjectSheet: View {
    let viewModel: StudyViewModel
    let subject: Subject
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var selectedIcon: String
    @State private var selectedColor: String
    @State private var dailyGoal: Double
    @State private var difficulty: SubjectDifficulty
    @State private var notes: String
    @State private var weeklyGoalDays: Double
    @State private var teacherName: String
    @State private var roomNumber: String
    @State private var selectedTags: Set<String>
    @State private var targetGrade: String
    @State private var isFavorite: Bool

    init(viewModel: StudyViewModel, subject: Subject) {
        self.viewModel = viewModel
        self.subject = subject
        _name = State(initialValue: subject.name)
        _selectedIcon = State(initialValue: subject.iconName)
        _selectedColor = State(initialValue: subject.colorName)
        _dailyGoal = State(initialValue: Double(subject.dailyGoalMinutes))
        _difficulty = State(initialValue: subject.difficulty)
        _notes = State(initialValue: subject.notes)
        _weeklyGoalDays = State(initialValue: Double(subject.weeklyGoalDays))
        _teacherName = State(initialValue: subject.teacherName)
        _roomNumber = State(initialValue: subject.roomNumber)
        _selectedTags = State(initialValue: Set(subject.tags))
        _targetGrade = State(initialValue: subject.targetGrade)
        _isFavorite = State(initialValue: subject.isFavorite)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(
                                    LinearGradient(
                                        colors: [Color.fromName(selectedColor), Color.fromName(selectedColor).opacity(0.7)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 56, height: 56)

                            Image(systemName: selectedIcon)
                                .font(.title2)
                                .foregroundStyle(.white)
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(name.isEmpty ? "Subject Name" : name)
                                .font(.headline)
                                .foregroundStyle(name.isEmpty ? .tertiary : .primary)
                            HStack(spacing: 6) {
                                Text("Goal: \(Int(dailyGoal)) min/day")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                HStack(spacing: 3) {
                                    Image(systemName: difficulty.icon)
                                        .font(.system(size: 8))
                                    Text(difficulty.label)
                                        .font(.caption2.weight(.medium))
                                }
                                .foregroundStyle(Color.fromName(difficulty.color))
                            }
                        }
                        Spacer()

                        Button {
                            isFavorite.toggle()
                        } label: {
                            Image(systemName: isFavorite ? "heart.fill" : "heart")
                                .font(.title3)
                                .foregroundStyle(isFavorite ? .pink : .secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    TextField("Subject Name", text: $name)

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Daily Goal")
                                .font(.subheadline)
                            Spacer()
                            Text("\(Int(dailyGoal)) min")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.fromName(selectedColor))
                        }
                        Slider(value: $dailyGoal, in: 5...180, step: 5)
                            .tint(Color.fromName(selectedColor))
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("Weekly Goal")
                                .font(.subheadline)
                            Spacer()
                            Text("\(Int(weeklyGoalDays)) days/week")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.fromName(selectedColor))
                        }
                        Slider(value: $weeklyGoalDays, in: 1...7, step: 1)
                            .tint(Color.fromName(selectedColor))
                    }
                }

                Section("Difficulty") {
                    HStack(spacing: 8) {
                        ForEach(SubjectDifficulty.allCases, id: \.self) { level in
                            let isSelected = difficulty == level
                            Button {
                                difficulty = level
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: level.icon)
                                        .font(.body)
                                    Text(level.label)
                                        .font(.caption2.weight(.medium))
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 10)
                                .background(isSelected ? Color.fromName(level.color).opacity(0.15) : Color(.tertiarySystemFill))
                                .foregroundStyle(isSelected ? Color.fromName(level.color) : .secondary)
                                .clipShape(.rect(cornerRadius: 10))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(isSelected ? Color.fromName(level.color) : .clear, lineWidth: 1.5)
                                )
                            }
                        }
                    }
                }

                Section("Tags") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], spacing: 8) {
                        ForEach(Subject.suggestedTags, id: \.self) { tag in
                            let isSelected = selectedTags.contains(tag)
                            Button {
                                if isSelected {
                                    selectedTags.remove(tag)
                                } else {
                                    selectedTags.insert(tag)
                                }
                            } label: {
                                Text(tag)
                                    .font(.caption.weight(isSelected ? .semibold : .regular))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity)
                                    .background(isSelected ? Color.fromName(selectedColor).opacity(0.15) : Color(.tertiarySystemFill))
                                    .foregroundStyle(isSelected ? Color.fromName(selectedColor) : .secondary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }

                Section("Details") {
                    TextField("Teacher Name", text: $teacherName)
                    TextField("Room Number", text: $roomNumber)
                    Picker("Target Grade", selection: $targetGrade) {
                        Text("None").tag("")
                        ForEach(Subject.gradeOptions.dropFirst(), id: \.self) { grade in
                            Text(grade).tag(grade)
                        }
                    }
                }

                Section("Notes") {
                    TextField("Study notes, resources, etc.", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48), spacing: 12)], spacing: 12) {
                        ForEach(Subject.availableIcons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .foregroundStyle(selectedIcon == icon ? .white : .primary)
                                    .frame(width: 44, height: 44)
                                    .background(selectedIcon == icon ? Color.fromName(selectedColor) : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                        }
                    }
                }

                Section("Color") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 12)], spacing: 12) {
                        ForEach(Subject.availableColors, id: \.self) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(Color.fromName(color))
                                    .frame(width: 36, height: 36)
                                    .overlay {
                                        if selectedColor == color {
                                            Image(systemName: "checkmark")
                                                .font(.caption.bold())
                                                .foregroundStyle(.white)
                                        }
                                    }
                            }
                        }
                    }
                }

                if subject.isLinkedToClassroom {
                    Section("Google Classroom") {
                        HStack(spacing: 10) {
                            Image(systemName: "graduationcap.fill")
                                .font(.subheadline)
                                .foregroundStyle(.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Linked Course")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.green)
                                Text(subject.googleClassroomCourseName ?? "Unknown")
                                    .font(.subheadline)
                            }
                            Spacer()
                        }

                        Button(role: .destructive) {
                            viewModel.unlinkSubjectFromClassroom(subject)
                        } label: {
                            Label("Unlink from Classroom", systemImage: "link.badge.plus")
                                .font(.subheadline)
                        }
                    }
                }

                if subject.isLinkedToBrightspace {
                    Section("Brightspace") {
                        HStack(spacing: 10) {
                            Image(systemName: "building.columns.fill")
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Linked Course")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.orange)
                                Text(subject.brightspaceCourseName ?? "Unknown")
                                    .font(.subheadline)
                            }
                            Spacer()
                        }

                        Button(role: .destructive) {
                            viewModel.unlinkSubjectFromBrightspace(subject)
                        } label: {
                            Label("Unlink from Brightspace", systemImage: "link.badge.plus")
                                .font(.subheadline)
                        }
                    }
                }

                Section {
                    Button {
                        viewModel.toggleArchiveSubject(subject)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label(
                                subject.isArchived ? "Unarchive Subject" : "Archive Subject",
                                systemImage: subject.isArchived ? "tray.and.arrow.up" : "archivebox"
                            )
                            .font(.subheadline.weight(.medium))
                            Spacer()
                        }
                    }

                    Button(role: .destructive) {
                        viewModel.deleteSubject(subject)
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Delete Subject", systemImage: "trash")
                                .font(.subheadline.weight(.medium))
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Edit Subject")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = subject
                        updated.name = name
                        updated.iconName = selectedIcon
                        updated.colorName = selectedColor
                        updated.dailyGoalMinutes = Int(dailyGoal)
                        updated.difficulty = difficulty
                        updated.notes = notes
                        updated.weeklyGoalDays = Int(weeklyGoalDays)
                        updated.teacherName = teacherName
                        updated.roomNumber = roomNumber
                        updated.tags = Array(selectedTags)
                        updated.targetGrade = targetGrade
                        updated.isFavorite = isFavorite
                        viewModel.updateSubject(updated)
                        dismiss()
                    }
                    .disabled(name.isEmpty)
                    .fontWeight(.semibold)
                }
            }
        }
    }
}
