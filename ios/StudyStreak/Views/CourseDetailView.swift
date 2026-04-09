import SwiftUI

struct CourseDetailView: View {
    let course: GCCourse
    let courseWork: [GCCourseWork]
    let submissions: [String: GCStudentSubmission]
    let announcements: [GCAnnouncement]
    let isTeacher: Bool
    let studentCount: Int?
    let teacherName: String?
    let topics: [GCTopic]
    let materials: [GCCourseMaterial]
    let viewModel: GoogleClassroomViewModel

    @State private var selectedSegment: Int = 0
    @State private var appeared: Bool = false
    @State private var assignmentFilter: AssignmentFilter = .all
    @State private var selectedWork: GCCourseWork?
    @State private var selectedTopicFilter: String?
    @State private var showSubmissionSheet: Bool = false
    @State private var submitWork: GCCourseWork?
    @State private var classmates: [GCStudent] = []
    @State private var isLoadingClassmates: Bool = false
    @State private var searchText: String = ""
    @State private var isRefreshing: Bool = false
    @State private var sortOption: SortOption = .dueDate
    @State private var showSortMenu: Bool = false

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(course.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var completedCount: Int {
        courseWork.filter { submissions[$0.id]?.isCompleted == true }.count
    }

    private var gradedWork: [(work: GCCourseWork, submission: GCStudentSubmission)] {
        courseWork.compactMap { work in
            guard let sub = submissions[work.id], sub.assignedGrade != nil else { return nil }
            return (work: work, submission: sub)
        }
    }

    private var averageGrade: Double? {
        let graded = gradedWork
        guard !graded.isEmpty else { return nil }
        var totalPoints: Double = 0
        var totalMax: Double = 0
        for item in graded {
            totalPoints += item.submission.assignedGrade ?? 0
            totalMax += item.work.maxPoints ?? 100
        }
        guard totalMax > 0 else { return nil }
        return (totalPoints / totalMax) * 100
    }

    private var overdueCount: Int {
        let now = Date()
        return courseWork.filter { work in
            guard let due = work.dueAsDate, due < now else { return false }
            let sub = submissions[work.id]
            return sub == nil || !(sub?.isCompleted ?? false)
        }.count
    }

    private var upcomingCount: Int {
        let now = Date()
        return courseWork.filter { work in
            guard let due = work.dueAsDate, due > now else { return false }
            let sub = submissions[work.id]
            return sub == nil || !(sub?.isCompleted ?? false)
        }.count
    }

    nonisolated enum AssignmentFilter: String, CaseIterable {
        case all = "All"
        case upcoming = "Upcoming"
        case completed = "Done"
        case missing = "Missing"
    }

    nonisolated enum SortOption: String, CaseIterable {
        case dueDate = "Due Date"
        case title = "Title"
        case points = "Points"
        case status = "Status"
    }

    private var segmentCount: Int {
        var count = 4
        if !materials.isEmpty { count += 1 }
        return count + 1
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                headerSection
                statsRibbon
                    .padding(.horizontal)
                    .padding(.top, 14)

                segmentPicker
                    .padding(.horizontal)
                    .padding(.top, 14)
                    .padding(.bottom, 10)

                if selectedSegment == 0 || selectedSegment == 1 {
                    searchBar
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                }

                contentSection
                    .padding(.horizontal)
                    .padding(.bottom, 32)
            }
        }
        .refreshable {
            await refreshCourseData()
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Section("Actions") {
                        Button {
                            Task { await refreshCourseData() }
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                        }
                        if let link = course.alternateLink, let url = URL(string: link) {
                            Link(destination: url) {
                                Label("Open in Google Classroom", systemImage: "safari")
                            }
                        }
                    }
                    Section {
                        if let code = course.enrollmentCode, !code.isEmpty {
                            Button {
                                UIPasteboard.general.string = code
                            } label: {
                                Label("Copy Class Code: \(code)", systemImage: "doc.on.doc")
                            }
                        }
                    }
                    if selectedSegment == 0 {
                        Section("Sort By") {
                            ForEach(SortOption.allCases, id: \.self) { option in
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) { sortOption = option }
                                } label: {
                                    Label(option.rawValue, systemImage: sortOption == option ? "checkmark" : "")
                                }
                            }
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(item: $selectedWork) { work in
            AssignmentDetailSheet(
                work: work,
                submission: submissions[work.id],
                courseName: course.name,
                courseColor: courseColor,
                onSubmit: {
                    selectedWork = nil
                    submitWork = work
                }
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationContentInteraction(.scrolls)
        }
        .sheet(item: $submitWork) { work in
            HomeworkSubmissionView(
                courseId: course.id,
                courseWorkId: work.id,
                courseWorkTitle: work.title,
                courseName: course.name,
                submission: submissions[work.id],
                viewModel: viewModel
            )
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.5)) { appeared = true }
        }
        .sensoryFeedback(.selection, trigger: selectedSegment)
    }

    private func refreshCourseData() async {
        isRefreshing = true
        defer { isRefreshing = false }
        await viewModel.loadCourseWork(for: course.id)
        await viewModel.loadAnnouncements(for: course.id)
        await viewModel.loadTopics(for: course.id)
        await viewModel.loadCourseMaterials(for: course.id)
        for work in (viewModel.courseWork[course.id] ?? []) {
            await viewModel.loadSubmission(courseId: course.id, courseWorkId: work.id)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.secondary)
            TextField(selectedSegment == 0 ? "Search assignments..." : "Search grades...", text: $searchText)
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

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(
                    colors: [courseColor, courseColor.opacity(0.6)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 170)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 100))
                        .foregroundStyle(.white.opacity(0.05))
                        .rotationEffect(.degrees(-15))
                        .offset(x: 25, y: -15)
                }
                .overlay(alignment: .topTrailing) {
                    if !courseWork.isEmpty {
                        let progress = courseWork.isEmpty ? 0 : Double(completedCount) / Double(max(courseWork.count, 1))
                        VStack(spacing: 3) {
                            ZStack {
                                Circle()
                                    .stroke(.white.opacity(0.15), lineWidth: 3.5)
                                Circle()
                                    .trim(from: 0, to: appeared ? progress : 0)
                                    .stroke(.white, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                    .animation(.spring(duration: 0.8).delay(0.3), value: appeared)
                                Text("\(Int(progress * 100))%")
                                    .font(.system(size: 10, weight: .heavy))
                                    .foregroundStyle(.white)
                            }
                            .frame(width: 42, height: 42)
                            Text("done")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .padding(16)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        if course.isActive {
                            Text("ACTIVE")
                                .font(.system(size: 10, weight: .heavy))
                                .tracking(0.8)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.white.opacity(0.2))
                                .clipShape(Capsule())
                        }
                        Spacer()
                    }

                    Text(course.name)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .lineLimit(2)

                    HStack(spacing: 14) {
                        if let teacher = teacherName {
                            HStack(spacing: 5) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 10))
                                Text(teacher)
                                    .font(.caption.weight(.medium))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                        }
                        if let section = course.section, !section.isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 10))
                                Text(section)
                                    .font(.caption.weight(.medium))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                        }
                        if let room = course.room, !room.isEmpty {
                            HStack(spacing: 5) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 10))
                                Text(room)
                                    .font(.caption.weight(.medium))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                        }
                        if isTeacher, let count = studentCount {
                            HStack(spacing: 5) {
                                Image(systemName: "person.2.fill")
                                    .font(.system(size: 10))
                                Text("\(count) students")
                                    .font(.caption.weight(.medium))
                            }
                            .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                }
                .padding(20)
            }
        }
    }

    // MARK: - Stats

    private var statsRibbon: some View {
        HStack(spacing: 8) {
            CourseStatPill(
                icon: "doc.text.fill",
                value: "\(courseWork.count)",
                label: "Total",
                color: courseColor
            )
            CourseStatPill(
                icon: "checkmark.circle.fill",
                value: "\(completedCount)",
                label: "Done",
                color: .green
            )
            if overdueCount > 0 {
                CourseStatPill(
                    icon: "exclamationmark.circle.fill",
                    value: "\(overdueCount)",
                    label: "Overdue",
                    color: .red
                )
            } else if upcomingCount > 0 {
                CourseStatPill(
                    icon: "clock.badge.exclamationmark",
                    value: "\(upcomingCount)",
                    label: "Upcoming",
                    color: .orange
                )
            }
            if let avg = averageGrade {
                CourseStatPill(
                    icon: "chart.bar.fill",
                    value: "\(Int(avg))%",
                    label: "Average",
                    color: avg >= 80 ? .green : avg >= 60 ? .orange : .red
                )
            } else {
                let prog = courseWork.isEmpty ? 0 : Int(Double(completedCount) / Double(max(courseWork.count, 1)) * 100)
                CourseStatPill(
                    icon: "percent",
                    value: "\(prog)%",
                    label: "Progress",
                    color: .blue
                )
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Segments

    private var segmentPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                CourseSegmentButton(title: "Work", icon: "doc.text.fill", isSelected: selectedSegment == 0, color: courseColor) {
                    withAnimation(.snappy(duration: 0.25)) { selectedSegment = 0 }
                }
                CourseSegmentButton(title: "Grades", icon: "checkmark.seal.fill", isSelected: selectedSegment == 1, color: courseColor) {
                    withAnimation(.snappy(duration: 0.25)) { selectedSegment = 1 }
                }
                CourseSegmentButton(title: "News", icon: "megaphone.fill", isSelected: selectedSegment == 2, color: courseColor) {
                    withAnimation(.snappy(duration: 0.25)) { selectedSegment = 2 }
                }
                if !materials.isEmpty {
                    CourseSegmentButton(title: "Materials", icon: "folder.fill", isSelected: selectedSegment == 4, color: courseColor) {
                        withAnimation(.snappy(duration: 0.25)) { selectedSegment = 4 }
                    }
                }
                if !isTeacher {
                    CourseSegmentButton(title: "People", icon: "person.2.fill", isSelected: selectedSegment == 5, color: courseColor) {
                        withAnimation(.snappy(duration: 0.25)) { selectedSegment = 5 }
                    }
                }
                CourseSegmentButton(title: "Info", icon: "info.circle.fill", isSelected: selectedSegment == 3, color: courseColor) {
                    withAnimation(.snappy(duration: 0.25)) { selectedSegment = 3 }
                }
            }
            .padding(4)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .contentMargins(.horizontal, 0)
        .sensoryFeedback(.selection, trigger: selectedSegment)
    }

    @ViewBuilder
    private var contentSection: some View {
        switch selectedSegment {
        case 0: assignmentsContent
        case 1: gradesContent
        case 2: announcementsContent
        case 4: materialsContent
        case 5: classmatesContent
        default: infoContent
        }
    }

    // MARK: - Assignments

    @ViewBuilder
    private var assignmentsContent: some View {
        if courseWork.isEmpty {
            CourseEmptyState(icon: "doc.text", title: "No Assignments", subtitle: "No coursework has been posted yet.")
        } else {
            VStack(alignment: .leading, spacing: 14) {
                assignmentFilterBar

                if !topics.isEmpty {
                    topicFilterBar
                }

                if sortOption != .dueDate {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.system(size: 10, weight: .semibold))
                        Text("Sorted by \(sortOption.rawValue)")
                            .font(.caption.weight(.medium))
                        Spacer()
                        Button {
                            withAnimation(.snappy(duration: 0.2)) { sortOption = .dueDate }
                        } label: {
                            Text("Reset")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(courseColor)
                        }
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                }

                let filtered = filteredAssignments
                if filtered.isEmpty {
                    CourseEmptyState(icon: "line.3.horizontal.decrease.circle", title: "No Results", subtitle: searchText.isEmpty ? "No assignments match this filter." : "No assignments match '\(searchText)'.")
                } else {
                    Text("\(filtered.count) assignment\(filtered.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .padding(.leading, 4)

                    ForEach(filtered) { work in
                        Button {
                            selectedWork = work
                        } label: {
                            EnhancedWorkCard(work: work, submission: submissions[work.id], courseColor: courseColor)
                        }
                        .buttonStyle(.plain)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }
                }
            }
        }
    }

    private var assignmentFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AssignmentFilter.allCases, id: \.self) { filter in
                    let count = countForFilter(filter)
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { assignmentFilter = filter }
                    } label: {
                        HStack(spacing: 4) {
                            Text(filter.rawValue)
                                .font(.caption.weight(.semibold))
                            if count > 0 && filter != .all {
                                Text("\(count)")
                                    .font(.caption2.bold())
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(assignmentFilter == filter ? .white.opacity(0.25) : Color(.quaternarySystemFill))
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(assignmentFilter == filter ? .white : .primary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(assignmentFilter == filter ? courseColor : Color(.tertiarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    @ViewBuilder
    private var topicFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { selectedTopicFilter = nil }
                } label: {
                    Text("All Topics")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(selectedTopicFilter == nil ? .white : .secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(selectedTopicFilter == nil ? courseColor.opacity(0.7) : Color(.quaternarySystemFill))
                        .clipShape(Capsule())
                }
                ForEach(topics) { topic in
                    Button {
                        withAnimation(.snappy(duration: 0.2)) { selectedTopicFilter = topic.topicId }
                    } label: {
                        Text(topic.name)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(selectedTopicFilter == topic.topicId ? .white : .secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(selectedTopicFilter == topic.topicId ? courseColor.opacity(0.7) : Color(.quaternarySystemFill))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    private var filteredAssignments: [GCCourseWork] {
        let now = Date()
        var result: [GCCourseWork]
        switch assignmentFilter {
        case .all:
            result = courseWork
        case .upcoming:
            result = courseWork.filter { ($0.dueAsDate ?? .distantFuture) > now }
        case .completed:
            result = courseWork.filter { submissions[$0.id]?.isCompleted == true }
        case .missing:
            result = courseWork.filter { work in
                let sub = submissions[work.id]
                let notDone = sub == nil || !(sub?.isCompleted ?? false)
                let overdue = (work.dueAsDate ?? .distantFuture) < now
                return notDone && overdue
            }
        }

        if !searchText.isEmpty {
            result = result.filter { $0.title.localizedStandardContains(searchText) || ($0.description ?? "").localizedStandardContains(searchText) }
        }

        if let topicId = selectedTopicFilter {
            result = result.filter { $0.topicId == topicId }
        }

        switch sortOption {
        case .dueDate:
            result.sort { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
        case .title:
            result.sort { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        case .points:
            result.sort { ($0.maxPoints ?? 0) > ($1.maxPoints ?? 0) }
        case .status:
            result.sort {
                let s0 = submissions[$0.id]?.isCompleted ?? false
                let s1 = submissions[$1.id]?.isCompleted ?? false
                if s0 != s1 { return !s0 }
                return ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture)
            }
        }

        return result
    }

    private func countForFilter(_ filter: AssignmentFilter) -> Int {
        let now = Date()
        switch filter {
        case .all: return courseWork.count
        case .upcoming: return courseWork.filter { ($0.dueAsDate ?? .distantFuture) > now }.count
        case .completed: return courseWork.filter { submissions[$0.id]?.isCompleted == true }.count
        case .missing: return overdueCount
        }
    }

    // MARK: - Grades

    @ViewBuilder
    private var gradesContent: some View {
        let graded = gradedWork
        if graded.isEmpty {
            CourseEmptyState(icon: "chart.bar.doc.horizontal", title: "No Grades", subtitle: "Grades will appear here once assignments are returned.")
        } else {
            let filteredGraded = searchText.isEmpty ? graded : graded.filter { $0.work.title.localizedStandardContains(searchText) }
            VStack(spacing: 12) {
                gradeOverviewCard(graded: graded)
                gradeDistributionBar(graded: graded)

                if !filteredGraded.isEmpty {
                    ForEach(filteredGraded, id: \.work.id) { item in
                        Button {
                            selectedWork = item.work
                        } label: {
                            EnhancedGradeCard(work: item.work, submission: item.submission, courseColor: courseColor)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    CourseEmptyState(icon: "magnifyingglass", title: "No Results", subtitle: "No grades match '\(searchText)'.")
                }
            }
        }
    }

    private func gradeOverviewCard(graded: [(work: GCCourseWork, submission: GCStudentSubmission)]) -> some View {
        let avg = averageGrade ?? 0
        let highCount = graded.filter {
            guard let g = $0.submission.assignedGrade, let m = $0.work.maxPoints, m > 0 else { return false }
            return g / m >= 0.9
        }.count
        let lowCount = graded.filter {
            guard let g = $0.submission.assignedGrade, let m = $0.work.maxPoints, m > 0 else { return false }
            return g / m < 0.7
        }.count

        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 7)
                Circle()
                    .trim(from: 0, to: avg / 100)
                    .stroke(
                        LinearGradient(
                            colors: avg >= 80 ? [.green, .mint] : avg >= 60 ? [.orange, .yellow] : [.red, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.8), value: avg)
                VStack(spacing: 1) {
                    Text("\(Int(avg))%")
                        .font(.title3.bold())
                    Text("avg")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 76, height: 76)

            VStack(alignment: .leading, spacing: 8) {
                Text("Course Average")
                    .font(.headline)
                Text(gradeLabel(for: avg))
                    .font(.caption.bold())
                    .foregroundStyle(avg >= 80 ? .green : avg >= 60 ? .orange : .red)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background((avg >= 80 ? Color.green : avg >= 60 ? Color.orange : Color.red).opacity(0.1))
                    .clipShape(Capsule())

                HStack(spacing: 12) {
                    Label("\(graded.count) graded", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if highCount > 0 {
                        Label("\(highCount) A's", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                    if lowCount > 0 {
                        Label("\(lowCount) low", systemImage: "arrow.down")
                            .font(.caption)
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

    private func gradeDistributionBar(graded: [(work: GCCourseWork, submission: GCStudentSubmission)]) -> some View {
        let aCount = graded.filter { pctFor($0) >= 90 }.count
        let bCount = graded.filter { let p = pctFor($0); return p >= 80 && p < 90 }.count
        let cCount = graded.filter { let p = pctFor($0); return p >= 70 && p < 80 }.count
        let dCount = graded.filter { let p = pctFor($0); return p >= 60 && p < 70 }.count
        let fCount = graded.filter { pctFor($0) < 60 }.count
        let total = max(graded.count, 1)

        return VStack(alignment: .leading, spacing: 8) {
            Text("Grade Distribution")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            GeometryReader { geo in
                HStack(spacing: 2) {
                    if aCount > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.green)
                            .frame(width: geo.size.width * Double(aCount) / Double(total))
                    }
                    if bCount > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.teal)
                            .frame(width: geo.size.width * Double(bCount) / Double(total))
                    }
                    if cCount > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.orange)
                            .frame(width: geo.size.width * Double(cCount) / Double(total))
                    }
                    if dCount > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.red.opacity(0.7))
                            .frame(width: geo.size.width * Double(dCount) / Double(total))
                    }
                    if fCount > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.red)
                            .frame(width: geo.size.width * Double(fCount) / Double(total))
                    }
                }
            }
            .frame(height: 8)

            HStack(spacing: 12) {
                GradeLegendDot(label: "A (\(aCount))", color: .green)
                GradeLegendDot(label: "B (\(bCount))", color: .teal)
                GradeLegendDot(label: "C (\(cCount))", color: .orange)
                if dCount + fCount > 0 {
                    GradeLegendDot(label: "D/F (\(dCount + fCount))", color: .red)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func pctFor(_ item: (work: GCCourseWork, submission: GCStudentSubmission)) -> Double {
        guard let g = item.submission.assignedGrade, let m = item.work.maxPoints, m > 0 else { return 0 }
        return g / m * 100
    }

    // MARK: - Announcements

    @ViewBuilder
    private var announcementsContent: some View {
        if announcements.isEmpty {
            CourseEmptyState(icon: "megaphone", title: "No Announcements", subtitle: "No announcements have been posted in this course.")
        } else {
            VStack(spacing: 10) {
                ForEach(announcements) { announcement in
                    EnhancedAnnouncementCard(announcement: announcement, courseColor: courseColor)
                }
            }
        }
    }

    // MARK: - Materials

    @ViewBuilder
    private var materialsContent: some View {
        if materials.isEmpty {
            CourseEmptyState(icon: "folder", title: "No Materials", subtitle: "No course materials have been posted yet.")
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(materials.count) Materials")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                ForEach(materials) { material in
                    CourseMaterialCard(material: material, courseColor: courseColor)
                }
            }
        }
    }

    // MARK: - Classmates

    @ViewBuilder
    private var classmatesContent: some View {
        VStack(alignment: .leading, spacing: 14) {
            if isLoadingClassmates {
                VStack(spacing: 16) {
                    ProgressView()
                        .controlSize(.large)
                    Text("Loading classmates...")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else if classmates.isEmpty {
                CourseEmptyState(icon: "person.2", title: "No Classmates", subtitle: "Classmate information is not available.")
            } else {
                HStack {
                    Text("\(classmates.count) Classmates")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Spacer()
                }

                ForEach(classmates) { student in
                    ClassmateRow(student: student, courseColor: courseColor)
                }
            }
        }
        .task {
            guard classmates.isEmpty, !isLoadingClassmates else { return }
            isLoadingClassmates = true
            defer { isLoadingClassmates = false }
            do {
                classmates = try await GoogleClassroomService.shared.fetchClassmates(courseId: course.id)
            } catch {
                classmates = []
            }
        }
    }

    // MARK: - Info

    private var infoContent: some View {
        VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 16) {
                if let desc = course.description, !desc.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Description", systemImage: "text.alignleft")
                            .font(.subheadline.bold())
                            .foregroundStyle(courseColor)
                        Text(desc)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if let heading = course.descriptionHeading, !heading.isEmpty, heading != course.description {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Heading", systemImage: "textformat.size")
                            .font(.subheadline.bold())
                            .foregroundStyle(courseColor)
                        Text(heading)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if let teacher = teacherName {
                    CourseInfoRow(icon: "person.fill", label: "Teacher", value: teacher, color: courseColor)
                }
                if let section = course.section, !section.isEmpty {
                    CourseInfoRow(icon: "clock.fill", label: "Section", value: section, color: courseColor)
                }
                if let room = course.room, !room.isEmpty {
                    CourseInfoRow(icon: "mappin.circle.fill", label: "Room", value: room, color: courseColor)
                }
                if let code = course.enrollmentCode, !code.isEmpty {
                    HStack(spacing: 12) {
                        Image(systemName: "key.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(courseColor)
                            .frame(width: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Enrollment Code")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(code)
                                .font(.subheadline.bold().monospaced())
                        }
                        Spacer()
                        Button {
                            UIPasteboard.general.string = code
                        } label: {
                            Image(systemName: "doc.on.doc")
                                .font(.caption)
                                .foregroundStyle(courseColor)
                        }
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            if !topics.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Topics", systemImage: "list.bullet.indent")
                        .font(.subheadline.bold())
                        .foregroundStyle(courseColor)

                    ForEach(topics) { topic in
                        HStack(spacing: 10) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(courseColor.opacity(0.4))
                                .frame(width: 4, height: 24)
                            Text(topic.name)
                                .font(.subheadline)
                            Spacer()
                        }
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }

            if let link = course.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    HStack(spacing: 10) {
                        Image(systemName: "safari")
                            .font(.body)
                        Text("Open in Google Classroom")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                    .foregroundStyle(courseColor)
                    .padding(16)
                    .background(courseColor.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 14))
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Quick Stats")
                    .font(.subheadline.bold())
                    .foregroundStyle(.secondary)

                HStack(spacing: 0) {
                    CourseStatPill(icon: "doc.text.fill", value: "\(courseWork.count)", label: "Assignments", color: courseColor)
                    CourseStatPill(icon: "megaphone.fill", value: "\(announcements.count)", label: "News", color: .purple)
                    CourseStatPill(icon: "checkmark.seal.fill", value: "\(gradedWork.count)", label: "Graded", color: .green)
                    if !materials.isEmpty {
                        CourseStatPill(icon: "folder.fill", value: "\(materials.count)", label: "Materials", color: .orange)
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private func gradeLabel(for avg: Double) -> String {
        if avg >= 90 { return "Excellent" }
        if avg >= 80 { return "Good" }
        if avg >= 70 { return "Satisfactory" }
        if avg >= 60 { return "Needs Improvement" }
        return "At Risk"
    }
}

// MARK: - Assignment Detail Sheet

private struct AssignmentDetailSheet: View {
    let work: GCCourseWork
    let submission: GCStudentSubmission?
    let courseName: String
    let courseColor: Color
    var onSubmit: (() -> Void)? = nil

    private var urgency: WorkUrgency {
        guard let due = work.dueAsDate else { return .none }
        let hours = Calendar.current.dateComponents([.hour], from: Date(), to: due).hour ?? 0
        if due < Date() { return .overdue }
        if hours <= 24 { return .urgent }
        if hours <= 72 { return .soon }
        return .none
    }

    nonisolated enum WorkUrgency {
        case overdue, urgent, soon, none
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    statusSection
                    if let desc = work.description, !desc.isEmpty {
                        descriptionSection(desc)
                    }
                    attachmentsSection
                    detailsSection
                    actionsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Assignment")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: workTypeIcon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 36, height: 36)
                    .background(courseColor.gradient)
                    .clipShape(.rect(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(workTypeLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(courseColor)
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let points = work.maxPoints {
                    VStack(spacing: 1) {
                        Text("\(Int(points))")
                            .font(.title3.bold())
                            .foregroundStyle(courseColor)
                        Text("pts")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(courseColor.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 10))
                }
            }

            Text(work.title)
                .font(.title3.bold())
                .fixedSize(horizontal: false, vertical: true)

            if let due = work.dueAsDate {
                HStack(spacing: 8) {
                    Image(systemName: urgency == .overdue ? "exclamationmark.circle.fill" : "calendar.badge.clock")
                        .font(.system(size: 13))
                        .foregroundStyle(urgencyColor)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(urgency == .overdue ? "Past Due" : "Due Date")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(due, style: .date)
                            .font(.subheadline.weight(.medium))
                        + Text("  ")
                        + Text(due, style: .time)
                            .font(.subheadline.weight(.medium))
                    }

                    Spacer()

                    if urgency != .overdue {
                        Text(due, style: .relative)
                            .font(.caption.bold())
                            .foregroundStyle(urgencyColor)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(urgencyColor.opacity(0.1))
                            .clipShape(Capsule())
                    } else {
                        Text("OVERDUE")
                            .font(.caption2.weight(.heavy))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
    }

    private var statusSection: some View {
        VStack(spacing: 12) {
            if let sub = submission {
                HStack(spacing: 14) {
                    VStack(spacing: 4) {
                        Image(systemName: sub.isCompleted ? "checkmark.circle.fill" : "circle.dashed")
                            .font(.system(size: 28))
                            .foregroundStyle(sub.isCompleted ? .green : .orange)
                        Text(sub.stateLabel)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(sub.isCompleted ? .green : .orange)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background((sub.isCompleted ? Color.green : Color.orange).opacity(0.06))
                    .clipShape(.rect(cornerRadius: 14))

                    if let grade = sub.assignedGrade {
                        VStack(spacing: 4) {
                            Text("\(Int(grade))")
                                .font(.system(size: 28, weight: .bold))
                                .foregroundStyle(gradeColor(grade: grade, max: work.maxPoints))
                            HStack(spacing: 2) {
                                Text("/ \(Int(work.maxPoints ?? 100))")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(gradeColor(grade: grade, max: work.maxPoints).opacity(0.06))
                        .clipShape(.rect(cornerRadius: 14))
                    }

                    if sub.late == true {
                        VStack(spacing: 4) {
                            Image(systemName: "clock.badge.exclamationmark")
                                .font(.system(size: 28))
                                .foregroundStyle(.red)
                            Text("Late")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.red)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.red.opacity(0.06))
                        .clipShape(.rect(cornerRadius: 14))
                    }
                }
            } else {
                HStack(spacing: 10) {
                    Image(systemName: "circle.dashed")
                        .font(.system(size: 20))
                        .foregroundStyle(.secondary)
                    Text("No submission yet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
    }

    private func descriptionSection(_ desc: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Instructions", systemImage: "text.alignleft")
                .font(.subheadline.bold())
                .foregroundStyle(.primary)

            Text(desc)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    @ViewBuilder
    private var attachmentsSection: some View {
        if let items = work.materials, !items.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Label("Attachments", systemImage: "paperclip")
                    .font(.subheadline.bold())

                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    if let drive = item.driveFile?.driveFile {
                        attachmentLink(
                            title: drive.title ?? "File",
                            icon: "doc.fill",
                            url: drive.alternateLink
                        )
                    } else if let video = item.youtubeVideo {
                        attachmentLink(
                            title: video.title ?? "Video",
                            icon: "play.rectangle.fill",
                            url: video.alternateLink
                        )
                    } else if let link = item.link {
                        attachmentLink(
                            title: link.title ?? link.url ?? "Link",
                            icon: "link",
                            url: link.url
                        )
                    } else if let form = item.form {
                        attachmentLink(
                            title: form.title ?? "Form",
                            icon: "list.clipboard.fill",
                            url: form.formUrl
                        )
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    @ViewBuilder
    private func attachmentLink(title: String, icon: String, url: String?) -> some View {
        if let urlString = url, let linkURL = URL(string: urlString) {
            Link(destination: linkURL) {
                HStack(spacing: 10) {
                    Image(systemName: icon)
                        .font(.system(size: 13))
                        .foregroundStyle(courseColor)
                        .frame(width: 26)
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding(10)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 10))
            }
        } else {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(courseColor)
                    .frame(width: 26)
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                Spacer()
            }
            .padding(10)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 10))
        }
    }

    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Details", systemImage: "info.circle.fill")
                .font(.subheadline.bold())

            HStack {
                Text("Type")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(workTypeLabel)
                    .font(.caption.weight(.medium))
            }

            if let created = work.creationTime {
                HStack {
                    Text("Created")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(formatISO(created))
                        .font(.caption.weight(.medium))
                }
            }

            if let updated = work.updateTime, updated != work.creationTime {
                HStack {
                    Text("Updated")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(formatISO(updated))
                        .font(.caption.weight(.medium))
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var actionsSection: some View {
        VStack(spacing: 10) {
            if !(submission?.isCompleted ?? false) {
                Button {
                    onSubmit?()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "paperplane.fill")
                            .font(.body)
                        Text("Submit Homework")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                    .background(
                        LinearGradient(
                            colors: [.green, .green.opacity(0.85)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .clipShape(.rect(cornerRadius: 14))
                }
            }

            if let link = work.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    HStack(spacing: 10) {
                        Image(systemName: "safari")
                            .font(.body)
                        Text("Open in Google Classroom")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                    .foregroundStyle(.white)
                    .padding(16)
                    .background(courseColor.gradient)
                    .clipShape(.rect(cornerRadius: 14))
                }
            }
        }
    }

    private func gradeColor(grade: Double, max: Double?) -> Color {
        let maxPts = max ?? 100
        guard maxPts > 0 else { return .blue }
        let pct = grade / maxPts
        if pct >= 0.9 { return .green }
        if pct >= 0.7 { return .orange }
        return .red
    }

    private var urgencyColor: Color {
        switch urgency {
        case .overdue: return .red
        case .urgent: return .orange
        case .soon: return .yellow
        case .none: return .green
        }
    }

    private var workTypeIcon: String {
        switch work.workType {
        case "ASSIGNMENT": return "doc.text.fill"
        case "SHORT_ANSWER_QUESTION": return "questionmark.circle.fill"
        case "MULTIPLE_CHOICE_QUESTION": return "list.bullet.circle.fill"
        default: return "doc.fill"
        }
    }

    private var workTypeLabel: String {
        switch work.workType {
        case "ASSIGNMENT": return "Assignment"
        case "SHORT_ANSWER_QUESTION": return "Short Answer"
        case "MULTIPLE_CHOICE_QUESTION": return "Multiple Choice"
        default: return "Coursework"
        }
    }

    private func formatISO(_ string: String) -> String {
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        guard let date = iso.date(from: string) ?? ISO8601DateFormatter().date(from: string) else { return string }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

// MARK: - Supporting Views

private struct CourseStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 17, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct CourseSegmentButton: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.system(size: 11, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background(isSelected ? color : Color.clear)
            .clipShape(.rect(cornerRadius: 10))
        }
    }
}

private struct CourseInfoRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.subheadline.weight(.medium))
            }
            Spacer()
        }
    }
}

private struct GradeLegendDot: View {
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

private struct CourseMaterialCard: View {
    let material: GCCourseMaterial
    let courseColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: materialIcon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 34, height: 34)
                    .background(courseColor.opacity(0.8).gradient)
                    .clipShape(.rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 3) {
                    Text(material.title ?? "Untitled Material")
                        .font(.subheadline.bold())
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let desc = material.description, !desc.isEmpty {
                        Text(desc)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                if let link = material.alternateLink, let url = URL(string: link) {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 14))
                            .foregroundStyle(courseColor)
                    }
                }
            }

            if let items = material.materials, !items.isEmpty {
                VStack(spacing: 6) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        MaterialItemRow(item: item, courseColor: courseColor)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var materialIcon: String {
        guard let items = material.materials, let first = items.first else { return "folder.fill" }
        if first.driveFile != nil { return "doc.fill" }
        if first.youtubeVideo != nil { return "play.rectangle.fill" }
        if first.link != nil { return "link" }
        if first.form != nil { return "list.clipboard.fill" }
        return "folder.fill"
    }
}

private struct MaterialItemRow: View {
    let item: GCMaterialItem
    let courseColor: Color

    var body: some View {
        if let drive = item.driveFile?.driveFile {
            materialLink(
                title: drive.title ?? "File",
                icon: "doc.fill",
                url: drive.alternateLink
            )
        } else if let video = item.youtubeVideo {
            materialLink(
                title: video.title ?? "Video",
                icon: "play.rectangle.fill",
                url: video.alternateLink
            )
        } else if let link = item.link {
            materialLink(
                title: link.title ?? link.url ?? "Link",
                icon: "link",
                url: link.url
            )
        } else if let form = item.form {
            materialLink(
                title: form.title ?? "Form",
                icon: "list.clipboard.fill",
                url: form.formUrl
            )
        }
    }

    @ViewBuilder
    private func materialLink(title: String, icon: String, url: String?) -> some View {
        if let urlString = url, let linkURL = URL(string: urlString) {
            Link(destination: linkURL) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.system(size: 11))
                        .foregroundStyle(courseColor)
                        .frame(width: 22)
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
                .padding(8)
                .background(Color(.tertiarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 8))
            }
        } else {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                    .foregroundStyle(courseColor)
                    .frame(width: 22)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                Spacer()
            }
            .padding(8)
            .background(Color(.tertiarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 8))
        }
    }
}

private struct EnhancedWorkCard: View {
    let work: GCCourseWork
    let submission: GCStudentSubmission?
    let courseColor: Color

    private var urgency: WorkCardUrgency {
        guard let due = work.dueAsDate else { return .none }
        let hours = Calendar.current.dateComponents([.hour], from: Date(), to: due).hour ?? 0
        if due < Date() { return .overdue }
        if hours <= 24 { return .urgent }
        if hours <= 72 { return .soon }
        return .none
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(urgencyColor)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: workTypeIcon)
                        .font(.system(size: 12))
                        .foregroundStyle(courseColor)
                    Text(work.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.caption2.bold())
                        .foregroundStyle(.tertiary)
                }

                if let desc = work.description, !desc.isEmpty {
                    Text(desc)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }

                HStack(spacing: 10) {
                    if let due = work.formattedDueDate {
                        Label(due, systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(urgency == .overdue ? .red : urgency == .urgent ? .orange : .secondary)
                    }
                    if let points = work.maxPoints {
                        Label("\(Int(points)) pts", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 6) {
                    if let sub = submission {
                        Text(sub.stateLabel)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(sub.isCompleted ? .green : .orange)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background((sub.isCompleted ? Color.green : Color.orange).opacity(0.1))
                            .clipShape(Capsule())

                        if let grade = sub.assignedGrade, let max = work.maxPoints, max > 0 {
                            Text("\(Int(grade))/\(Int(max))")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.green)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.1))
                                .clipShape(Capsule())
                        }

                        if sub.late == true {
                            Text("Late")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.red)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Color.red.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }

                    if urgency == .overdue && !(submission?.isCompleted ?? false) {
                        Text("OVERDUE")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.red)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.red.opacity(0.08))
                            .clipShape(Capsule())
                    } else if urgency == .urgent {
                        Text("DUE SOON")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Color.orange.opacity(0.08))
                            .clipShape(Capsule())
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var urgencyColor: Color {
        switch urgency {
        case .overdue: return .red
        case .urgent: return .orange
        case .soon: return .yellow
        case .none: return courseColor.opacity(0.4)
        }
    }

    private var workTypeIcon: String {
        switch work.workType {
        case "ASSIGNMENT": return "doc.text.fill"
        case "SHORT_ANSWER_QUESTION": return "questionmark.circle.fill"
        case "MULTIPLE_CHOICE_QUESTION": return "list.bullet.circle.fill"
        default: return "doc.fill"
        }
    }

    nonisolated enum WorkCardUrgency {
        case overdue, urgent, soon, none
    }
}

private struct EnhancedGradeCard: View {
    let work: GCCourseWork
    let submission: GCStudentSubmission
    let courseColor: Color

    private var percentage: Double? {
        guard let grade = submission.assignedGrade, let max = work.maxPoints, max > 0 else { return nil }
        return grade / max * 100
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 3.5)
                if let pct = percentage {
                    Circle()
                        .trim(from: 0, to: pct / 100)
                        .stroke(gradeColor, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                }
                if let grade = submission.assignedGrade {
                    Text("\(Int(grade))")
                        .font(.caption.bold())
                        .foregroundStyle(gradeColor)
                }
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(work.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    if let max = work.maxPoints {
                        Text("/ \(Int(max)) pts")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if submission.late == true {
                        Text("Late")
                            .font(.caption2.bold())
                            .foregroundStyle(.red)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.red.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }
            }

            Spacer()

            HStack(spacing: 8) {
                if let pct = percentage {
                    VStack(spacing: 2) {
                        Text("\(Int(pct))%")
                            .font(.subheadline.bold())
                            .foregroundStyle(gradeColor)
                        Text(letterGrade(pct))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(gradeColor.opacity(0.1))
                    .clipShape(.rect(cornerRadius: 10))
                }

                Image(systemName: "chevron.right")
                    .font(.caption2.bold())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var gradeColor: Color {
        guard let pct = percentage else { return .blue }
        if pct >= 90 { return .green }
        if pct >= 80 { return .teal }
        if pct >= 70 { return .orange }
        return .red
    }

    private func letterGrade(_ pct: Double) -> String {
        if pct >= 93 { return "A" }
        if pct >= 90 { return "A-" }
        if pct >= 87 { return "B+" }
        if pct >= 83 { return "B" }
        if pct >= 80 { return "B-" }
        if pct >= 77 { return "C+" }
        if pct >= 73 { return "C" }
        if pct >= 70 { return "C-" }
        if pct >= 67 { return "D+" }
        if pct >= 60 { return "D" }
        return "F"
    }
}

private struct EnhancedAnnouncementCard: View {
    let announcement: GCAnnouncement
    let courseColor: Color
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                    .foregroundStyle(courseColor)
                if let date = announcement.formattedDate {
                    Text(date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if let link = announcement.alternateLink, let url = URL(string: link) {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Text(announcement.text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(isExpanded ? nil : 4)

            if announcement.text.count > 200 {
                Button {
                    withAnimation(.snappy(duration: 0.25)) { isExpanded.toggle() }
                } label: {
                    Text(isExpanded ? "Show Less" : "Read More")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(courseColor)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
        .contextMenu {
            if let link = announcement.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open in Classroom", systemImage: "safari")
                }
            }
            Button {
                UIPasteboard.general.string = announcement.text
            } label: {
                Label("Copy Text", systemImage: "doc.on.doc")
            }
        }
    }
}

private struct ClassmateRow: View {
    let student: GCStudent
    let courseColor: Color

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(courseColor.opacity(0.12))
                    .frame(width: 42, height: 42)
                Text(String(student.profile?.name?.givenName?.prefix(1) ?? "?").uppercased())
                    .font(.subheadline.bold())
                    .foregroundStyle(courseColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(student.profile?.name?.fullName ?? student.profile?.name?.givenName ?? "Unknown")
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                if let email = student.profile?.emailAddress {
                    Text(email)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Image(systemName: "person.fill")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct CourseEmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.headline)
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }
}
