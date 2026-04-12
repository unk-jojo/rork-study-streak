import SwiftUI
import Charts

struct BSCourseDetailView: View {
    let enrollment: BSMyEnrollment
    let viewModel: BrightspaceViewModel

    @State private var selectedSection: CourseSection = .overview
    @State private var animateGrades: Bool = false
    @State private var submissionTarget: (orgUnitId: Int, folder: BSDropboxFolder, courseName: String)?
    @State private var showSubmissionSheet: Bool = false
    @State private var showGradeGoalSheet: Bool = false
    @State private var gradeGoalInput: Double = 80
    @State private var showNoteEditor: Bool = false
    @State private var noteText: String = ""
    @State private var searchText: String = ""
    @State private var hasLoadedData: Bool = false
    @State private var isRefreshing: Bool = false
    @State private var assignmentSortOption: BSAssignmentSort = .dueDate

    nonisolated enum BSAssignmentSort: String, CaseIterable, Sendable {
        case dueDate = "Due Date"
        case name = "Name"
        case status = "Status"
    }

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var orgId: Int { enrollment.orgUnit.id }

    nonisolated enum CourseSection: String, CaseIterable, Sendable {
        case overview = "Overview"
        case grades = "Grades"
        case assignments = "Assignments"
        case quizzes = "Quizzes"
        case content = "Content"
        case discussions = "Discussions"
        case calendar = "Calendar"
        case news = "News"
    }

    private var showsSearch: Bool {
        selectedSection == .assignments || selectedSection == .grades || selectedSection == .content || selectedSection == .news
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                courseHeader
                sectionPicker
                    .padding(.horizontal)
                    .padding(.top, 12)

                if showsSearch {
                    bsSearchBar
                        .padding(.horizontal)
                        .padding(.top, 10)
                }

                sectionContent
                    .padding(.horizontal)
                    .padding(.top, showsSearch ? 10 : 16)
                    .padding(.bottom, 32)
            }
        }
        .refreshable {
            await refreshCourseData()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(enrollment.orgUnit.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        viewModel.togglePinned(orgId)
                    } label: {
                        Label(viewModel.isPinned(orgId) ? "Unpin Course" : "Pin Course", systemImage: viewModel.isPinned(orgId) ? "pin.slash" : "pin.fill")
                    }
                    Button {
                        if let goal = viewModel.gradeGoal(for: orgId) {
                            gradeGoalInput = goal
                        }
                        showGradeGoalSheet = true
                    } label: {
                        Label(viewModel.gradeGoal(for: orgId) != nil ? "Edit Grade Goal" : "Set Grade Goal", systemImage: "target")
                    }
                    Button {
                        showNoteEditor = true
                    } label: {
                        Label(viewModel.courseNote(for: orgId).isEmpty ? "Add Note" : "Edit Note", systemImage: "note.text")
                    }
                    Button {
                        viewModel.toggleNotificationsPersistent(for: orgId)
                    } label: {
                        Label(
                            viewModel.isNotificationsEnabled(for: orgId) ? "Mute Notifications" : "Enable Notifications",
                            systemImage: viewModel.isNotificationsEnabled(for: orgId) ? "bell.slash" : "bell.fill"
                        )
                    }
                    Divider()
                    if let baseURL = BrightspaceService.shared.institutionBaseURL,
                       let url = URL(string: "\(baseURL)/d2l/home/\(orgId)") {
                        Link(destination: url) {
                            Label("Open in Browser", systemImage: "safari")
                        }
                    }
                    if let baseURL = BrightspaceService.shared.institutionBaseURL,
                       let url = URL(string: "\(baseURL)/d2l/lms/classlist/classlist.d2l?ou=\(orgId)") {
                        Link(destination: url) {
                            Label("View Classlist", systemImage: "person.3.fill")
                        }
                    }
                    if let baseURL = BrightspaceService.shared.institutionBaseURL,
                       let url = URL(string: "\(baseURL)/d2l/lms/email/compose.d2l?ou=\(orgId)") {
                        Link(destination: url) {
                            Label("Email Instructor", systemImage: "envelope.fill")
                        }
                    }
                    Divider()
                    Button {
                        Task {
                            await viewModel.loadGrades(for: orgId)
                            await viewModel.loadDropboxFolders(for: orgId)
                            await viewModel.loadNews(for: orgId)
                            await viewModel.loadContentModules(for: orgId)
                            await viewModel.loadCalendarEvents(for: orgId)
                            await viewModel.loadQuizzes(for: orgId)
                        }
                    } label: {
                        Label("Refresh Course", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6).delay(0.2)) { animateGrades = true }
            noteText = viewModel.courseNote(for: orgId)
            if !hasLoadedData {
                hasLoadedData = true
                Task { await loadCourseDataIfNeeded() }
            }
        }
        .onChange(of: selectedSection) { _, _ in
            searchText = ""
        }
        .sheet(isPresented: $showSubmissionSheet) {
            if let target = submissionTarget {
                BrightspaceSubmissionView(
                    orgUnitId: target.orgUnitId,
                    folderId: target.folder.id,
                    folderName: target.folder.name,
                    courseName: target.courseName,
                    dueDate: target.folder.formattedDueDate,
                    instructions: target.folder.instructions?.text,
                    viewModel: viewModel
                )
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
            }
        }
        .sheet(isPresented: $showNoteEditor) {
            BSCourseNoteSheet(
                courseName: enrollment.orgUnit.name,
                noteText: $noteText,
                onSave: {
                    viewModel.setCourseNote(noteText, for: orgId)
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $showGradeGoalSheet) {
            BSGradeGoalSheet(
                courseName: enrollment.orgUnit.name,
                currentGrade: viewModel.courseGradeAverage(for: orgId),
                goalValue: $gradeGoalInput,
                hasExistingGoal: viewModel.gradeGoal(for: orgId) != nil,
                onSave: {
                    viewModel.setGradeGoal(gradeGoalInput, for: orgId)
                },
                onRemove: {
                    viewModel.removeGradeGoal(for: orgId)
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    private var bsSearchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            TextField(searchPlaceholder, text: $searchText)
                .font(.subheadline)
                .textInputAutocapitalization(.never)
            if !searchText.isEmpty {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { searchText = "" }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var searchPlaceholder: String {
        switch selectedSection {
        case .assignments: return "Search assignments..."
        case .grades: return "Search grades..."
        case .content: return "Search modules..."
        case .news: return "Search announcements..."
        default: return "Search..."
        }
    }

    private func refreshCourseData() async {
        isRefreshing = true
        defer { isRefreshing = false }
        await withTaskGroup(of: Void.self) { group in
            group.addTask { await viewModel.loadGrades(for: orgId) }
            group.addTask { await viewModel.loadDropboxFolders(for: orgId) }
            group.addTask { await viewModel.loadNews(for: orgId) }
            group.addTask { await viewModel.loadContentModules(for: orgId) }
            group.addTask { await viewModel.loadCalendarEvents(for: orgId) }
            group.addTask { await viewModel.loadQuizzes(for: orgId) }
            group.addTask { await viewModel.loadDiscussionForums(for: orgId) }
        }
    }

    private func loadCourseDataIfNeeded() async {
        let hasGrades = !viewModel.gradesForCourse(orgId).isEmpty
        let hasFolders = !viewModel.assignmentsForCourse(orgId).isEmpty
        let hasContent = !viewModel.contentForCourse(orgId).isEmpty
        if !hasGrades && !hasFolders && !hasContent {
            await refreshCourseData()
        }
    }

    private var courseHeader: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(
                    colors: [courseColor, courseColor.opacity(0.5)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Circle()
                    .fill(.white.opacity(0.05))
                    .frame(width: 200, height: 200)
                    .offset(x: 100, y: -60)

                Circle()
                    .fill(.white.opacity(0.03))
                    .frame(width: 150, height: 150)
                    .offset(x: -80, y: 40)

                VStack(spacing: 0) {
                    Spacer()
                    HStack(alignment: .bottom) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                if let code = enrollment.orgUnit.code, !code.isEmpty {
                                    Text(code)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white.opacity(0.9))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(.ultraThinMaterial.opacity(0.6))
                                        .clipShape(Capsule())
                                }
                                if let role = enrollment.access?.classlListRoleName, !role.isEmpty {
                                    HStack(spacing: 3) {
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 8))
                                        Text(role)
                                            .font(.caption2.weight(.medium))
                                    }
                                    .foregroundStyle(.white.opacity(0.8))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(.ultraThinMaterial.opacity(0.4))
                                    .clipShape(Capsule())
                                }
                                if isRefreshing {
                                    ProgressView()
                                        .tint(.white)
                                        .scaleEffect(0.7)
                                }
                            }
                        }

                        Spacer()

                        quickStatsRow
                    }
                    .padding(16)
                }
            }
            .frame(height: 120)

            courseQuickActions
        }
    }

    private var courseQuickActions: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/home/\(orgId)") {
                    Link(destination: url) {
                        courseQuickActionItem(icon: "safari", label: "Open Course")
                    }
                }
                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/grades/my_grades/main.d2l?ou=\(orgId)") {
                    Link(destination: url) {
                        courseQuickActionItem(icon: "chart.bar.fill", label: "Grades")
                    }
                }
                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/dropbox/user/folders_list.d2l?ou=\(orgId)") {
                    Link(destination: url) {
                        courseQuickActionItem(icon: "tray.and.arrow.up.fill", label: "Dropbox")
                    }
                }
                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/classlist/classlist.d2l?ou=\(orgId)") {
                    Link(destination: url) {
                        courseQuickActionItem(icon: "person.3.fill", label: "Classlist")
                    }
                }
                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/email/compose.d2l?ou=\(orgId)") {
                    Link(destination: url) {
                        courseQuickActionItem(icon: "envelope.fill", label: "Email")
                    }
                }
            }
            .padding(.vertical, 10)
        }
        .contentMargins(.horizontal, 12)
        .background(Color(.secondarySystemGroupedBackground))
    }

    private func courseQuickActionItem(icon: String, label: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(courseColor)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(width: 70)
    }

    private var quickStatsRow: some View {
        HStack(spacing: 8) {
            if let avg = viewModel.courseGradeAverage(for: orgId) {
                miniPill(icon: "chart.bar.fill", text: "\(Int(avg))%", color: .white)
            }
            let upcomingCount = viewModel.upcomingAssignmentsForCourse(orgId).count
            if upcomingCount > 0 {
                miniPill(icon: "clock.fill", text: "\(upcomingCount) due", color: .white)
            }
            let newsCount = viewModel.newsForCourse(orgId).count
            if newsCount > 0 {
                miniPill(icon: "megaphone.fill", text: "\(newsCount)", color: .white)
            }
        }
    }

    private func miniPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(text)
                .font(.system(size: 11, weight: .bold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    private var sectionPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(CourseSection.allCases, id: \.self) { section in
                    let isSelected = selectedSection == section
                    let badge = badgeCount(for: section)
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { selectedSection = section }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: sectionIcon(section))
                                .font(.system(size: 10, weight: .semibold))
                            Text(section.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                            if badge > 0 {
                                Text("\(badge)")
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(isSelected ? courseColor : .white)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(isSelected ? .white : courseColor)
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(isSelected ? .white : .secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(isSelected ? courseColor : Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
        .sensoryFeedback(.selection, trigger: selectedSection)
    }

    private func badgeCount(for section: CourseSection) -> Int {
        switch section {
        case .assignments:
            return viewModel.upcomingAssignmentsForCourse(orgId).count
        case .grades:
            return viewModel.gradesForCourse(orgId).filter { $0.pointsNumerator != nil }.count
        case .quizzes:
            let now = Date()
            return viewModel.quizzesForCourse(orgId).filter { ($0.dueAsDate ?? .distantPast) > now }.count
        default:
            return 0
        }
    }

    private func sectionIcon(_ section: CourseSection) -> String {
        switch section {
        case .overview: return "square.grid.2x2.fill"
        case .grades: return "chart.bar.fill"
        case .assignments: return "doc.text.fill"
        case .quizzes: return "questionmark.circle.fill"
        case .content: return "folder.fill"
        case .discussions: return "bubble.left.and.bubble.right.fill"
        case .calendar: return "calendar"
        case .news: return "megaphone.fill"
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch selectedSection {
        case .overview:
            overviewSection
        case .grades:
            gradesSection
        case .assignments:
            assignmentsSection
        case .quizzes:
            quizzesSection
        case .content:
            contentSection
        case .discussions:
            discussionsSection
        case .calendar:
            calendarSection
        case .news:
            newsSection
        }
    }

    // MARK: - Overview

    private var overviewSection: some View {
        VStack(spacing: 14) {
            if !viewModel.courseNote(for: orgId).isEmpty {
                courseNoteCard
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                overviewStatCard(
                    icon: "chart.bar.fill",
                    title: "Average",
                    value: viewModel.courseGradeAverage(for: orgId).map { "\(Int($0))%" } ?? "—",
                    color: gradeColor(viewModel.courseGradeAverage(for: orgId))
                )
                overviewStatCard(
                    icon: "doc.text.fill",
                    title: "Assignments",
                    value: "\(viewModel.assignmentsForCourse(orgId).count)",
                    color: .blue
                )
                overviewStatCard(
                    icon: "clock.badge.exclamationmark",
                    title: "Upcoming",
                    value: "\(viewModel.upcomingAssignmentsForCourse(orgId).count)",
                    color: .orange
                )
                overviewStatCard(
                    icon: "checkmark.circle.fill",
                    title: "Graded",
                    value: "\(viewModel.gradesForCourse(orgId).filter { $0.pointsNumerator != nil }.count)",
                    color: .green
                )
                overviewStatCard(
                    icon: "folder.fill",
                    title: "Modules",
                    value: "\(viewModel.contentForCourse(orgId).count)",
                    color: .purple
                )
                overviewStatCard(
                    icon: "megaphone.fill",
                    title: "News",
                    value: "\(viewModel.newsForCourse(orgId).count)",
                    color: .teal
                )
                overviewStatCard(
                    icon: "questionmark.circle.fill",
                    title: "Quizzes",
                    value: "\(viewModel.quizzesForCourse(orgId).count)",
                    color: .pink
                )
                overviewStatCard(
                    icon: "bubble.left.and.bubble.right.fill",
                    title: "Forums",
                    value: "\(viewModel.forumsForCourse(orgId).count)",
                    color: .cyan
                )
            }

            if let goal = viewModel.gradeGoal(for: orgId) {
                gradeGoalProgressCard(goal: goal)
            }

            if !viewModel.isNotificationsEnabled(for: orgId) {
                HStack(spacing: 8) {
                    Image(systemName: "bell.slash.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Notifications muted for this course")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        viewModel.toggleNotificationsPersistent(for: orgId)
                    } label: {
                        Text("Unmute")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(courseColor)
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }

            let courseQuizzes = viewModel.quizzesForCourse(orgId).filter { ($0.dueAsDate ?? .distantPast) > Date() }
            if !courseQuizzes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "questionmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.pink)
                        Text("Upcoming Quizzes")
                            .font(.subheadline.bold())
                        Spacer()
                        Text("\(courseQuizzes.count)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.pink)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.pink.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    ForEach(courseQuizzes.prefix(3)) { quiz in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.pink.opacity(0.6))
                                .frame(width: 3, height: 40)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(quiz.name ?? "Quiz")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                HStack(spacing: 8) {
                                    if let due = quiz.formattedDueDate {
                                        Label(due, systemImage: "calendar")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.pink)
                                    }
                                    if let time = quiz.timeLimitLabel {
                                        Label(time, systemImage: "timer")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            Spacer()
                        }
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }

            let upcoming = viewModel.upcomingAssignmentsForCourse(orgId)
            if !upcoming.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "flame.fill")
                            .font(.caption)
                            .foregroundStyle(.orange)
                        Text("Next Due")
                            .font(.subheadline.bold())
                        Spacer()
                        Text("\(upcoming.count) remaining")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }

                    ForEach(upcoming.prefix(3)) { folder in
                        courseAssignmentRow(folder)
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }

            if let avg = viewModel.courseGradeAverage(for: orgId) {
                let grades = viewModel.gradesForCourse(orgId).filter { $0.pointsNumerator != nil }
                if grades.count >= 2 {
                    gradeDistributionCard(grades: grades, avg: avg)
                }
            }

            let upcomingEvents = viewModel.eventsForCourse(orgId)
                .filter { ($0.startAsDate ?? .distantPast) >= Date() }
                .sorted { ($0.startAsDate ?? .distantFuture) < ($1.startAsDate ?? .distantFuture) }
            if !upcomingEvents.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "calendar")
                            .font(.caption)
                            .foregroundStyle(.purple)
                        Text("Upcoming Events")
                            .font(.subheadline.bold())
                        Spacer()
                    }

                    ForEach(upcomingEvents.prefix(3)) { event in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.purple.opacity(0.6))
                                .frame(width: 3, height: 36)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(event.title ?? "Event")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                if let time = event.formattedStart {
                                    Text(time)
                                        .font(.system(size: 10))
                                        .foregroundStyle(.purple)
                                }
                            }
                            Spacer()
                        }
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }

            let recentNews = viewModel.newsForCourse(orgId)
                .sorted { lhsDate(for: $0) > lhsDate(for: $1) }
            if let latest = recentNews.first {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "megaphone.fill")
                            .font(.caption)
                            .foregroundStyle(courseColor)
                        Text("Latest Announcement")
                            .font(.subheadline.bold())
                        Spacer()
                        if let date = latest.formattedDate {
                            Text(date)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    if let title = latest.title {
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .lineLimit(2)
                    }
                    if let body = latest.body?.text, !body.isEmpty {
                        Text(body)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                    }
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))
            }
        }
    }

    // MARK: - Grade Distribution

    private func gradeDistributionCard(grades: [BSGradeValue], avg: Double) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "chart.dots.scatter")
                    .font(.caption)
                    .foregroundStyle(courseColor)
                Text("Grade Distribution")
                    .font(.subheadline.bold())
                Spacer()
            }

            let percentages = grades.compactMap(\.percentage)
            let high = percentages.max() ?? 0
            let low = percentages.min() ?? 0

            HStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("\(Int(high))%")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(.green)
                    Text("Highest")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("\(Int(avg))%")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(courseColor)
                    Text("Average")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("\(Int(low))%")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(.red)
                    Text("Lowest")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("\(grades.count)")
                        .font(.title3.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                    Text("Items")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }

            let gradeItems = grades.enumerated().compactMap { idx, g -> BSGradeChartItem? in
                guard let pct = g.percentage else { return nil }
                return BSGradeChartItem(index: idx, name: g.gradeObjectName ?? "Item \(idx+1)", percentage: pct)
            }
            if gradeItems.count >= 2 {
                Chart(gradeItems) { item in
                    BarMark(
                        x: .value("Item", item.name),
                        y: .value("Grade", animateGrades ? item.percentage : 0)
                    )
                    .foregroundStyle(item.percentage >= 80 ? Color.green.gradient : item.percentage >= 60 ? Color.orange.gradient : Color.red.gradient)
                    .clipShape(.rect(cornerRadius: 3))

                    RuleMark(y: .value("Average", avg))
                        .foregroundStyle(courseColor.opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                        .annotation(position: .top, alignment: .trailing) {
                            Text("\(Int(avg))% avg")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(courseColor)
                        }
                }
                .chartYScale(domain: 0...100)
                .chartXAxis(.hidden)
                .chartYAxis {
                    AxisMarks(values: [0, 25, 50, 75, 100]) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                        AxisValueLabel {
                            if let v = value.as(Int.self) {
                                Text("\(v)")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                }
                .frame(height: 120)
                .animation(.spring(duration: 0.8, bounce: 0.2), value: animateGrades)
            } else {
                HStack(spacing: 3) {
                    ForEach(Array(percentages.sorted().enumerated()), id: \.offset) { _, pct in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(pct >= 80 ? Color.green : pct >= 60 ? Color.orange : Color.red)
                            .frame(maxWidth: .infinity, maxHeight: max(CGFloat(pct) / 100 * 40, 4))
                    }
                }
                .frame(height: 40, alignment: .bottom)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var courseNoteCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "note.text")
                    .font(.caption)
                    .foregroundStyle(courseColor)
                Text("My Note")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    showNoteEditor = true
                } label: {
                    Image(systemName: "pencil.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            Text(viewModel.courseNote(for: orgId))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(4)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(courseColor.opacity(0.15), lineWidth: 1)
                )
        )
    }

    private func lhsDate(for item: BSNewsItem) -> Date {
        guard let createdDate = item.createdDate else { return .distantPast }
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return iso.date(from: createdDate) ?? ISO8601DateFormatter().date(from: createdDate) ?? .distantPast
    }

    private func gradeColor(_ avg: Double?) -> Color {
        guard let avg else { return .secondary }
        if avg >= 80 { return .green }
        if avg >= 60 { return .orange }
        return .red
    }

    private func overviewStatCard(icon: String, title: String, value: String, color: Color) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            HStack {
                Text(value)
                    .font(.title2.bold().monospacedDigit())
                    .foregroundStyle(color == .secondary ? .primary : color)
                Spacer()
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Grades

    @ViewBuilder
    private var gradesSection: some View {
        let allGrades = viewModel.gradesForCourse(orgId).filter { $0.pointsNumerator != nil }
        let grades = searchText.isEmpty ? allGrades : allGrades.filter { ($0.gradeObjectName ?? "").localizedStandardContains(searchText) }

        if allGrades.isEmpty {
            BSDetailEmptyState(icon: "chart.bar", title: "No Grades Yet", subtitle: "Grades will appear here once posted.")
        } else {
            VStack(spacing: 10) {
                if let avg = viewModel.courseGradeAverage(for: orgId) {
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 8)
                            Circle()
                                .trim(from: 0, to: avg / 100)
                                .stroke(gradeColor(avg), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            VStack(spacing: 0) {
                                Text("\(Int(avg))%")
                                    .font(.title3.bold().monospacedDigit())
                                Text("avg")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 80, height: 80)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Course Average")
                                .font(.headline)
                            Text("\(allGrades.count) graded items")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            let highest = allGrades.compactMap(\.percentage).max()
                            let lowest = allGrades.compactMap(\.percentage).min()
                            if let high = highest, let low = lowest {
                                HStack(spacing: 12) {
                                    Label("\(Int(high))%", systemImage: "arrow.up")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.green)
                                    Label("\(Int(low))%", systemImage: "arrow.down")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.red)
                                }
                            }
                        }
                        Spacer()
                    }
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }

                let trendData = viewModel.cumulativeGradeTrend(for: orgId)
                if trendData.count >= 2 {
                    gradeTrendChart(trendData)
                }

                whatIfCalculatorSection

                if grades.isEmpty && !searchText.isEmpty {
                    BSDetailEmptyState(icon: "magnifyingglass", title: "No Results", subtitle: "No grades match '\(searchText)'.")
                }

                ForEach(grades) { grade in
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(grade.gradeObjectName ?? "Grade Item")
                                .font(.subheadline.weight(.medium))
                                .lineLimit(2)
                            if let displayed = grade.displayedGrade, !displayed.isEmpty {
                                Text(displayed)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        if let num = grade.pointsNumerator, let den = grade.pointsDenominator {
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(Int(num))/\(Int(den))")
                                    .font(.subheadline.weight(.semibold).monospacedDigit())
                                if let pct = grade.percentage {
                                    Text("\(Int(pct))%")
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(gradeColor(pct))
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                }
            }
        }
    }

    // MARK: - Grade Trend Chart

    private func gradeTrendChart(_ trendData: [BSGradeTrend]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "chart.xyaxis.line")
                    .font(.caption)
                    .foregroundStyle(courseColor)
                Text("Cumulative Grade Trend")
                    .font(.subheadline.bold())
                Spacer()
                if let last = trendData.last {
                    Text("\(Int(last.percentage))%")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(gradeColor(last.percentage))
                }
            }

            Chart(trendData) { point in
                LineMark(
                    x: .value("Item", point.index),
                    y: .value("Grade", animateGrades ? point.percentage : (trendData.first?.percentage ?? 50))
                )
                .foregroundStyle(courseColor)
                .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .interpolationMethod(.catmullRom)

                AreaMark(
                    x: .value("Item", point.index),
                    y: .value("Grade", animateGrades ? point.percentage : (trendData.first?.percentage ?? 50))
                )
                .foregroundStyle(
                    LinearGradient(
                        colors: [courseColor.opacity(0.2), courseColor.opacity(0.02)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .interpolationMethod(.catmullRom)

                PointMark(
                    x: .value("Item", point.index),
                    y: .value("Grade", animateGrades ? point.percentage : (trendData.first?.percentage ?? 50))
                )
                .foregroundStyle(courseColor)
                .symbolSize(20)
            }
            .chartYScale(domain: max(0, (trendData.map(\.percentage).min() ?? 0) - 10)...min(100, (trendData.map(\.percentage).max() ?? 100) + 10))
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2]))
                    AxisValueLabel()
                        .font(.system(size: 8))
                }
            }
            .frame(height: 120)
            .animation(.spring(duration: 0.8, bounce: 0.2), value: animateGrades)

            HStack {
                if let first = trendData.first {
                    Text(first.name)
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
                Spacer()
                if let last = trendData.last {
                    Text(last.name)
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - What-If Calculator

    @ViewBuilder
    private var whatIfCalculatorSection: some View {
        let isOpen = viewModel.showWhatIfCalculator[orgId] == true

        VStack(spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    viewModel.showWhatIfCalculator[orgId] = !isOpen
                    if !isOpen && viewModel.whatIfGrades[orgId] == nil {
                        viewModel.initializeWhatIfGrades(for: orgId)
                    }
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.body)
                        .foregroundStyle(courseColor)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("What-If Calculator")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("Simulate grade changes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if isOpen, let whatIfAvg = viewModel.whatIfAverage(for: orgId) {
                        Text("\(Int(whatIfAvg))%")
                            .font(.subheadline.bold().monospacedDigit())
                            .foregroundStyle(gradeColor(whatIfAvg))
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isOpen ? 90 : 0))
                }
                .padding(14)
            }

            if isOpen, let grades = viewModel.whatIfGrades[orgId] {
                VStack(spacing: 0) {
                    Divider().padding(.horizontal, 14)

                    if let currentAvg = viewModel.courseGradeAverage(for: orgId),
                       let whatIfAvg = viewModel.whatIfAverage(for: orgId) {
                        HStack(spacing: 16) {
                            VStack(spacing: 2) {
                                Text("\(Int(currentAvg))%")
                                    .font(.title3.bold().monospacedDigit())
                                    .foregroundStyle(.secondary)
                                Text("Current")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)

                            Image(systemName: "arrow.right")
                                .font(.caption.bold())
                                .foregroundStyle(.tertiary)

                            VStack(spacing: 2) {
                                Text("\(Int(whatIfAvg))%")
                                    .font(.title3.bold().monospacedDigit())
                                    .foregroundStyle(gradeColor(whatIfAvg))
                                Text("What-If")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)

                            let diff = whatIfAvg - currentAvg
                            VStack(spacing: 2) {
                                HStack(spacing: 2) {
                                    Image(systemName: diff >= 0 ? "arrow.up" : "arrow.down")
                                        .font(.system(size: 9, weight: .bold))
                                    Text("\(abs(Int(diff)))%")
                                        .font(.title3.bold().monospacedDigit())
                                }
                                .foregroundStyle(diff >= 0 ? .green : .red)
                                Text("Change")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                    }

                    ForEach(Array(grades.enumerated()), id: \.element.id) { index, grade in
                        VStack(spacing: 6) {
                            HStack {
                                Text(grade.name)
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                Text("\(Int(grade.whatIfNumerator))/\(Int(grade.whatIfDenominator))")
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                Text("\(Int(grade.percentage))%")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(gradeColor(grade.percentage))
                                    .frame(width: 36, alignment: .trailing)
                            }

                            Slider(
                                value: Binding(
                                    get: { grade.whatIfNumerator },
                                    set: { newVal in
                                        viewModel.whatIfGrades[orgId]?[index].whatIfNumerator = newVal
                                    }
                                ),
                                in: 0...grade.whatIfDenominator,
                                step: 1
                            )
                            .tint(courseColor)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                    }

                    Button {
                        viewModel.resetWhatIfGrades(for: orgId)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.caption)
                            Text("Reset")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(courseColor)
                    }
                    .padding(12)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Grade Goal Progress

    private func gradeGoalProgressCard(goal: Double) -> some View {
        let current = viewModel.courseGradeAverage(for: orgId)
        let isOnTrack = (current ?? 0) >= goal

        return VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "target")
                    .font(.caption)
                    .foregroundStyle(isOnTrack ? .green : .orange)
                Text("Grade Goal")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    gradeGoalInput = goal
                    showGradeGoalSheet = true
                } label: {
                    Image(systemName: "pencil.circle.fill")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text(current.map { "\(Int($0))%" } ?? "—")
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(isOnTrack ? .green : .orange)
                    Text("Current")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemGroupedBackground), lineWidth: 4)
                    Circle()
                        .trim(from: 0, to: min((current ?? 0) / goal, 1.0))
                        .stroke(isOnTrack ? Color.green : Color.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    Image(systemName: isOnTrack ? "checkmark" : "arrow.up")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(isOnTrack ? .green : .orange)
                }
                .frame(width: 44, height: 44)

                VStack(spacing: 4) {
                    Text("\(Int(goal))%")
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(courseColor)
                    Text("Target")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }

            if let current, !isOnTrack {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 10, weight: .bold))
                    Text("Need \(Int(goal - current))% more to reach your goal")
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(.orange)
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(Color.orange.opacity(0.08))
                .clipShape(.rect(cornerRadius: 10))
            } else if isOnTrack {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 10, weight: .bold))
                    Text("You're on track! Keep it up.")
                        .font(.caption.weight(.medium))
                }
                .foregroundStyle(.green)
                .padding(10)
                .frame(maxWidth: .infinity)
                .background(Color.green.opacity(0.08))
                .clipShape(.rect(cornerRadius: 10))
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder((isOnTrack ? Color.green : Color.orange).opacity(0.2), lineWidth: 1)
                )
        )
    }

    // MARK: - Quizzes

    @ViewBuilder
    private var quizzesSection: some View {
        let allQuizzes = viewModel.quizzesForCourse(orgId)
        let now = Date()
        let upcoming = allQuizzes.filter { ($0.dueAsDate ?? .distantFuture) > now }
            .sorted { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
        let past = allQuizzes.filter { guard let d = $0.dueAsDate else { return false }; return d <= now }
        let noDue = allQuizzes.filter { $0.dueDate == nil }

        if allQuizzes.isEmpty {
            BSDetailEmptyState(icon: "questionmark.circle", title: "No Quizzes", subtitle: "Quizzes will appear here when available.")
        } else {
            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    VStack(spacing: 4) {
                        Text("\(allQuizzes.count)")
                            .font(.title2.bold().monospacedDigit())
                        Text("Total")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        Text("\(upcoming.count)")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.pink)
                        Text("Upcoming")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 4) {
                        Text("\(past.count)")
                            .font(.title2.bold().monospacedDigit())
                            .foregroundStyle(.secondary)
                        Text("Completed")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))

                if !upcoming.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Upcoming (\(upcoming.count))", systemImage: "clock.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.pink)

                        ForEach(upcoming) { quiz in
                            quizRow(quiz)
                        }
                    }
                }

                if !noDue.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("No Due Date (\(noDue.count))", systemImage: "questionmark.circle")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)

                        ForEach(noDue) { quiz in
                            quizRow(quiz, isPast: true)
                        }
                    }
                }

                if !past.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Past (\(past.count))", systemImage: "checkmark.circle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)

                        ForEach(past) { quiz in
                            quizRow(quiz, isPast: true)
                        }
                    }
                }
            }
        }
    }

    private func quizRow(_ quiz: BSQuiz, isPast: Bool = false) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isPast ? Color.secondary.opacity(0.1) : Color.pink.opacity(0.1))
                        .frame(width: 40, height: 40)
                    Image(systemName: "questionmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(isPast ? Color.secondary : Color.pink)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(quiz.name ?? "Quiz")
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                        .foregroundStyle(isPast ? .secondary : .primary)

                    HStack(spacing: 8) {
                        if let due = quiz.formattedDueDate {
                            Label(due, systemImage: "calendar")
                                .font(.caption)
                                .foregroundStyle(isPast ? Color.secondary : Color.pink)
                        }
                        if let time = quiz.timeLimitLabel {
                            Label(time, systemImage: "timer")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let attempts = quiz.attemptLimit, quiz.hasAttemptLimit == true {
                            Label("\(attempts) attempt\(attempts == 1 ? "" : "s")", systemImage: "arrow.counterclockwise")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    if let desc = quiz.description?.text, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                if !isPast, let due = quiz.dueAsDate {
                    let remaining = due.timeIntervalSince(Date())
                    let hours = Int(remaining / 3600)
                    if hours <= 24 {
                        Text(hours < 1 ? "<1h" : "\(hours)h")
                            .font(.system(size: 9, weight: .heavy).monospacedDigit())
                            .foregroundStyle(.pink)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.pink.opacity(0.08))
                            .clipShape(Capsule())
                    } else if hours <= 72 {
                        Text("\(hours / 24)d")
                            .font(.system(size: 9, weight: .heavy).monospacedDigit())
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.orange.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(12)

            if let baseURL = BrightspaceService.shared.institutionBaseURL,
               let url = URL(string: "\(baseURL)/d2l/lms/quizzing/user/quiz_summary.d2l?qi=\(quiz.quizId)&ou=\(orgId)") {
                Divider().padding(.horizontal, 12)
                Link(destination: url) {
                    HStack(spacing: 6) {
                        Image(systemName: "safari")
                            .font(.caption.weight(.semibold))
                        Text("Open Quiz in Brightspace")
                            .font(.caption.weight(.semibold))
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.tertiary)
                    }
                    .foregroundStyle(.pink)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - Assignments

    @ViewBuilder
    private var assignmentsSection: some View {
        let all = viewModel.assignmentsForCourse(orgId)
        let filtered = searchText.isEmpty ? all : all.filter { $0.name.localizedStandardContains(searchText) || ($0.instructions?.text ?? "").localizedStandardContains(searchText) }

        var sorted: [BSDropboxFolder] {
            switch assignmentSortOption {
            case .dueDate:
                return filtered.sorted { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
            case .name:
                return filtered.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            case .status:
                return filtered.sorted {
                    let c0 = viewModel.isAssignmentCompleted($0.id)
                    let c1 = viewModel.isAssignmentCompleted($1.id)
                    if c0 != c1 { return !c0 }
                    return ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture)
                }
            }
        }

        let upcoming = sorted.filter { ($0.dueAsDate ?? .distantFuture) > Date() }
        let past = sorted.filter { guard let d = $0.dueAsDate else { return true }; return d <= Date() }

        if all.isEmpty {
            BSDetailEmptyState(icon: "doc.text", title: "No Assignments", subtitle: "Dropbox assignments will appear here.")
        } else if filtered.isEmpty {
            BSDetailEmptyState(icon: "magnifyingglass", title: "No Results", subtitle: "No assignments match '\(searchText)'.")
        } else {
            VStack(spacing: 14) {
                HStack {
                    Text("\(filtered.count) assignment\(filtered.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    Spacer()
                    Menu {
                        ForEach(BSAssignmentSort.allCases, id: \.self) { option in
                            Button {
                                withAnimation(.snappy(duration: 0.2)) { assignmentSortOption = option }
                            } label: {
                                Label(option.rawValue, systemImage: assignmentSortOption == option ? "checkmark" : "")
                            }
                        }
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.up.arrow.down")
                                .font(.system(size: 9, weight: .semibold))
                            Text(assignmentSortOption.rawValue)
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(.secondary)
                    }
                }

                if assignmentSortOption != .dueDate {
                    ForEach(sorted) { folder in
                        let isPast = (folder.dueAsDate ?? .distantFuture) <= Date()
                        courseAssignmentRow(folder, isPast: isPast)
                    }
                } else {
                    if !upcoming.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Upcoming (\(upcoming.count))", systemImage: "clock.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.orange)

                            ForEach(upcoming) { folder in
                                courseAssignmentRow(folder)
                            }
                        }
                    }

                    if !past.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Past (\(past.count))", systemImage: "checkmark.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)

                            ForEach(past) { folder in
                                courseAssignmentRow(folder, isPast: true)
                            }
                        }
                    }
                }
            }
        }
    }

    private func courseAssignmentRow(_ folder: BSDropboxFolder, isPast: Bool = false) -> some View {
        let isCompleted = viewModel.isAssignmentCompleted(folder.id)
        return VStack(spacing: 0) {
            HStack(spacing: 12) {
                let urgency = assignmentUrgency(folder)

                Button {
                    if isCompleted {
                        viewModel.unmarkAssignmentCompleted(folder.id)
                    } else {
                        viewModel.markAssignmentCompleted(folder.id)
                    }
                } label: {
                    Image(systemName: isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isCompleted ? .green : Color(.tertiaryLabel))
                }
                .sensoryFeedback(.impact(weight: .light), trigger: isCompleted)

                VStack(alignment: .leading, spacing: 4) {
                    Text(folder.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                        .foregroundStyle(isCompleted || isPast ? .secondary : .primary)
                        .strikethrough(isCompleted, color: .secondary)
                    if let due = folder.formattedDueDate {
                        Label(due, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(isPast ? Color.secondary : urgencyColor(urgency))
                    }
                    if let instructions = folder.instructions?.text, !instructions.isEmpty {
                        Text(instructions)
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                if !isPast {
                    let urgency = assignmentUrgency(folder)
                    if urgency == .overdue {
                        Text("OVERDUE")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.red.opacity(0.08))
                            .clipShape(Capsule())
                    } else if urgency == .urgent {
                        if let due = folder.dueAsDate {
                            let hours = Int(due.timeIntervalSince(Date()) / 3600)
                            Text(hours < 1 ? "<1h" : "\(hours)h")
                                .font(.system(size: 9, weight: .heavy).monospacedDigit())
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color.orange.opacity(0.08))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
            .padding(12)

            Divider().padding(.horizontal, 12)

            HStack(spacing: 0) {
                if !isPast {
                    Button {
                        submissionTarget = (orgUnitId: orgId, folder: folder, courseName: enrollment.orgUnit.name)
                        showSubmissionSheet = true
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.up.doc.fill")
                                .font(.caption.weight(.semibold))
                            Text("Submit")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(courseColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }

                    Divider().frame(height: 20)
                }

                if let baseURL = BrightspaceService.shared.institutionBaseURL,
                   let url = URL(string: "\(baseURL)/d2l/lms/dropbox/user/folder_submit_files.d2l?db=\(folder.id)&grpid=0&isprv=0&bp=0&ou=\(orgId)") {
                    Link(destination: url) {
                        HStack(spacing: 6) {
                            Image(systemName: "safari")
                                .font(.caption.weight(.semibold))
                            Text("View in Brightspace")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private func assignmentUrgency(_ folder: BSDropboxFolder) -> BSAssignmentUrgency {
        guard let due = folder.dueAsDate else { return .normal }
        let hours = Calendar.current.dateComponents([.hour], from: Date(), to: due).hour ?? 0
        if due < Date() { return .overdue }
        if hours <= 24 { return .urgent }
        if hours <= 72 { return .soon }
        return .normal
    }

    private func urgencyColor(_ urgency: BSAssignmentUrgency) -> Color {
        switch urgency {
        case .overdue: return .red
        case .urgent: return .orange
        case .soon: return .yellow
        case .normal: return .blue.opacity(0.5)
        }
    }

    // MARK: - Content

    @ViewBuilder
    private var contentSection: some View {
        let allModules = viewModel.contentForCourse(orgId)
        let modules = searchText.isEmpty ? allModules : allModules.filter {
            ($0.title ?? "").localizedStandardContains(searchText) ||
            ($0.topics ?? []).contains { ($0.title ?? "").localizedStandardContains(searchText) }
        }

        if allModules.isEmpty {
            BSDetailEmptyState(icon: "folder", title: "No Content", subtitle: "Course content modules will appear here.")
        } else if modules.isEmpty {
            BSDetailEmptyState(icon: "magnifyingglass", title: "No Results", subtitle: "No modules match '\(searchText)'.")
        } else {
            VStack(spacing: 10) {
                Text("\(modules.count) module\(modules.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(modules) { module in
                    BSContentModuleCard(module: module, courseColor: courseColor, orgUnitId: orgId)
                }
            }
        }
    }

    // MARK: - Discussions

    @ViewBuilder
    private var discussionsSection: some View {
        let forums = viewModel.forumsForCourse(orgId)

        if forums.isEmpty {
            BSDetailEmptyState(icon: "bubble.left.and.bubble.right", title: "No Discussions", subtitle: "Discussion forums will appear here.")
        } else {
            VStack(spacing: 10) {
                ForEach(forums) { forum in
                    BSDiscussionForumCard(forum: forum, courseColor: courseColor, orgUnitId: orgId)
                }
            }
        }
    }

    // MARK: - Calendar

    @ViewBuilder
    private var calendarSection: some View {
        let events = viewModel.eventsForCourse(orgId)
            .sorted { ($0.startAsDate ?? .distantFuture) < ($1.startAsDate ?? .distantFuture) }
        let upcoming = events.filter { ($0.startAsDate ?? .distantPast) >= Date() }
        let past = events.filter { ($0.startAsDate ?? .distantFuture) < Date() }

        if events.isEmpty {
            BSDetailEmptyState(icon: "calendar", title: "No Events", subtitle: "Calendar events will appear here.")
        } else {
            VStack(spacing: 14) {
                if !upcoming.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Upcoming (\(upcoming.count))", systemImage: "calendar")
                            .font(.subheadline.bold())
                            .foregroundStyle(.purple)

                        ForEach(upcoming) { event in
                            courseCalendarRow(event)
                        }
                    }
                }

                if !past.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Past (\(past.count))", systemImage: "clock.arrow.circlepath")
                            .font(.subheadline.bold())
                            .foregroundStyle(.secondary)

                        ForEach(past.prefix(10)) { event in
                            courseCalendarRow(event, isPast: true)
                        }
                    }
                }
            }
        }
    }

    private func courseCalendarRow(_ event: BSCalendarEvent, isPast: Bool = false) -> some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 3)
                .fill(isPast ? Color.secondary.opacity(0.3) : Color.purple.opacity(0.6))
                .frame(width: 4, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(event.title ?? "Event")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                    .foregroundStyle(isPast ? .secondary : .primary)
                if let time = event.formattedStart {
                    Label(time, systemImage: "clock")
                        .font(.caption)
                        .foregroundStyle(isPast ? Color.secondary : Color.purple)
                }
                if let desc = event.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer()
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - News

    @ViewBuilder
    private var newsSection: some View {
        let allNews = viewModel.newsForCourse(orgId)
            .sorted { lhsDate(for: $0) > lhsDate(for: $1) }
        let news = searchText.isEmpty ? allNews : allNews.filter {
            ($0.title ?? "").localizedStandardContains(searchText) ||
            ($0.body?.text ?? "").localizedStandardContains(searchText)
        }

        if allNews.isEmpty {
            BSDetailEmptyState(icon: "megaphone", title: "No Announcements", subtitle: "Course news will appear here.")
        } else if news.isEmpty {
            BSDetailEmptyState(icon: "magnifyingglass", title: "No Results", subtitle: "No announcements match '\(searchText)'.")
        } else {
            VStack(spacing: 10) {
                ForEach(news) { item in
                    BSCourseNewsCard(news: item, courseColor: courseColor)
                }
            }
        }
    }
}

// MARK: - Supporting Views

private struct BSContentModuleCard: View {
    let module: BSContentModule
    let courseColor: Color
    var orgUnitId: Int = 0
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "folder.fill")
                        .font(.body)
                        .foregroundStyle(courseColor)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(module.title ?? "Module")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        let topicCount = module.topics?.count ?? 0
                        let submoduleCount = module.modules?.count ?? 0
                        if topicCount > 0 || submoduleCount > 0 {
                            Text("\(topicCount) items\(submoduleCount > 0 ? " · \(submoduleCount) sub-modules" : "")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let modified = module.formattedLastModified {
                            Text("Updated \(modified)")
                                .font(.system(size: 10))
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(14)
            }

            if isExpanded {
                if let topics = module.topics, !topics.isEmpty {
                    VStack(spacing: 0) {
                        ForEach(topics) { topic in
                            if let topicURL = topic.url,
                               let baseURL = BrightspaceService.shared.institutionBaseURL {
                                let fullURL = topicURL.hasPrefix("http") ? topicURL : "\(baseURL)\(topicURL)"
                                if let url = URL(string: fullURL) {
                                    Link(destination: url) {
                                        contentTopicRow(topic: topic)
                                    }
                                } else {
                                    contentTopicRow(topic: topic)
                                }
                            } else if orgUnitId > 0,
                                      let baseURL = BrightspaceService.shared.institutionBaseURL,
                                      let url = URL(string: "\(baseURL)/d2l/le/content/\(orgUnitId)/viewContent/\(topic.id)/View") {
                                Link(destination: url) {
                                    contentTopicRow(topic: topic)
                                }
                            } else {
                                contentTopicRow(topic: topic)
                            }

                            if topic.id != topics.last?.id {
                                Divider().padding(.leading, 48)
                            }
                        }
                    }
                    .padding(.bottom, 10)
                }

                if let submodules = module.modules, !submodules.isEmpty {
                    VStack(spacing: 4) {
                        ForEach(submodules) { sub in
                            HStack(spacing: 10) {
                                Image(systemName: "folder")
                                    .font(.caption)
                                    .foregroundStyle(courseColor.opacity(0.5))
                                    .frame(width: 24)
                                Text(sub.title ?? "Sub-module")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(1)
                                Spacer()
                                Text("\(sub.topics?.count ?? 0)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                        }
                    }
                    .padding(.bottom, 10)
                }
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func contentTopicRow(topic: BSContentTopic) -> some View {
        HStack(spacing: 10) {
            Image(systemName: topic.typeIcon)
                .font(.caption)
                .foregroundStyle(courseColor.opacity(0.7))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(topic.title ?? "Topic")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                Text(topic.typeLabel)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            if topic.unread == true {
                Circle()
                    .fill(courseColor)
                    .frame(width: 6, height: 6)
            }

            Image(systemName: "arrow.up.right")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.quaternary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}

private struct BSDiscussionForumCard: View {
    let forum: BSDiscussionForum
    let courseColor: Color
    var orgUnitId: Int = 0
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.body)
                        .foregroundStyle(courseColor)
                        .frame(width: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(forum.name ?? "Forum")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        if let topicCount = forum.topics?.count, topicCount > 0 {
                            Text("\(topicCount) topic\(topicCount == 1 ? "" : "s")")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    if forum.isLocked == true {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                }
                .padding(14)
            }

            if isExpanded, let topics = forum.topics, !topics.isEmpty {
                VStack(spacing: 0) {
                    ForEach(topics) { topic in
                        if orgUnitId > 0,
                           let baseURL = BrightspaceService.shared.institutionBaseURL,
                           let url = URL(string: "\(baseURL)/d2l/le/\(orgUnitId)/discussions/topics/\(topic.topicId)/View") {
                            Link(destination: url) {
                                discussionTopicRow(topic: topic)
                            }
                        } else {
                            discussionTopicRow(topic: topic)
                        }

                        if topic.id != topics.last?.id {
                            Divider().padding(.leading, 48)
                        }
                    }
                }
                .padding(.bottom, 10)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func discussionTopicRow(topic: BSDiscussionTopic) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "text.bubble")
                .font(.caption)
                .foregroundStyle(courseColor.opacity(0.6))
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 1) {
                Text(topic.name ?? "Topic")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                if let desc = topic.description?.text, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                        .lineLimit(2)
                }
            }

            Spacer()

            if topic.isLocked == true {
                Image(systemName: "lock.fill")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }

            Image(systemName: "arrow.up.right")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.quaternary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}

private struct BSCourseNewsCard: View {
    let news: BSNewsItem
    let courseColor: Color
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                    .foregroundStyle(courseColor)

                if let date = news.formattedDate {
                    Text(date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if news.isGlobal == true {
                    Text("PINNED")
                        .font(.system(size: 8, weight: .heavy))
                        .foregroundStyle(courseColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(courseColor.opacity(0.1))
                        .clipShape(Capsule())
                }
            }

            if let title = news.title, !title.isEmpty {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(isExpanded ? nil : 2)
            }

            if let body = news.body?.text, !body.isEmpty {
                Text(body)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(isExpanded ? nil : 3)

                if body.count > 120 {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
                    } label: {
                        Text(isExpanded ? "Show Less" : "Read More")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(courseColor)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct BSDetailEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color(.tertiarySystemGroupedBackground))
                    .frame(width: 72, height: 72)
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(.secondary)
            }
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
        .padding(.bottom, 20)
    }
}

struct BSGradeGoalSheet: View {
    let courseName: String
    let currentGrade: Double?
    @Binding var goalValue: Double
    let hasExistingGoal: Bool
    let onSave: () -> Void
    let onRemove: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.12))
                            .frame(width: 64, height: 64)
                        Image(systemName: "target")
                            .font(.system(size: 28))
                            .foregroundStyle(.orange)
                    }

                    Text(courseName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                if let current = currentGrade {
                    HStack(spacing: 20) {
                        VStack(spacing: 4) {
                            Text("\(Int(current))%")
                                .font(.title2.bold().monospacedDigit())
                                .foregroundStyle(current >= 80 ? .green : current >= 60 ? .orange : .red)
                            Text("Current")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)

                        Image(systemName: "arrow.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)

                        VStack(spacing: 4) {
                            Text("\(Int(goalValue))%")
                                .font(.title2.bold().monospacedDigit())
                                .foregroundStyle(.orange)
                            Text("Goal")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                VStack(spacing: 8) {
                    Text("Target Grade: \(Int(goalValue))%")
                        .font(.subheadline.weight(.semibold))

                    Slider(value: $goalValue, in: 50...100, step: 1)
                        .tint(.orange)

                    HStack {
                        Text("50%")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        Spacer()
                        Text("100%")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.horizontal)

                HStack(spacing: 6) {
                    ForEach([70, 75, 80, 85, 90, 95], id: \.self) { preset in
                        Button {
                            goalValue = Double(preset)
                        } label: {
                            Text("\(preset)%")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Int(goalValue) == preset ? .white : .secondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Int(goalValue) == preset ? Color.orange : Color(.tertiarySystemGroupedBackground))
                                .clipShape(Capsule())
                        }
                    }
                }

                Spacer()

                VStack(spacing: 10) {
                    Button {
                        onSave()
                        dismiss()
                    } label: {
                        Text("Set Goal")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color.orange.gradient)
                            .clipShape(.rect(cornerRadius: 14))
                    }

                    if hasExistingGoal {
                        Button(role: .destructive) {
                            onRemove()
                            dismiss()
                        } label: {
                            Text("Remove Goal")
                                .font(.caption.weight(.medium))
                        }
                    }
                }
                .padding(.horizontal)
            }
            .padding(.top, 24)
            .navigationTitle("Grade Goal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

struct BSCourseNoteSheet: View {
    let courseName: String
    @Binding var noteText: String
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.blue.opacity(0.12))
                            .frame(width: 56, height: 56)
                        Image(systemName: "note.text")
                            .font(.system(size: 24))
                            .foregroundStyle(.blue)
                    }
                    Text(courseName)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                TextEditor(text: $noteText)
                    .font(.body)
                    .frame(minHeight: 120)
                    .padding(12)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .strokeBorder(Color(.separator).opacity(0.3), lineWidth: 0.5)
                    )

                HStack(spacing: 4) {
                    Image(systemName: "lightbulb.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.yellow)
                    Text("Add reminders, instructor info, or study tips for this course.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    onSave()
                    dismiss()
                } label: {
                    Text("Save Note")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color.blue.gradient)
                        .clipShape(.rect(cornerRadius: 14))
                }
            }
            .padding()
            .padding(.top, 8)
            .navigationTitle("Course Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
