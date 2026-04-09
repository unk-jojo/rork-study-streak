import SwiftUI

struct GoogleClassroomView: View {
    @State private var viewModel = GoogleClassroomViewModel()
    @State private var appeared: Bool = false

    var body: some View {
        NavigationStack {
            Group {
                if viewModel.isSignedIn {
                    if viewModel.userRole == .teacher {
                        teacherContent
                    } else {
                        studentContent
                    }
                } else {
                    signInPrompt
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(viewModel.isSignedIn && viewModel.userRole == .teacher ? "Teacher Dashboard" : "Classroom")
            .toolbar {
                if viewModel.isSignedIn {
                    ToolbarItem(placement: .topBarLeading) {
                        if viewModel.isSyncing {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.mini)
                                Text("Syncing...")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        } else if let syncLabel = viewModel.lastSyncedLabel {
                            Text("Updated \(syncLabel)")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            if let profile = viewModel.userProfile {
                                Section {
                                    Label(profile.name?.fullName ?? "User", systemImage: "person.fill")
                                    if let email = profile.emailAddress {
                                        Label(email, systemImage: "envelope.fill")
                                    }
                                }
                            }
                            Section {
                                Label(viewModel.userRole == .teacher ? "Teacher Mode" : "Student Mode", systemImage: viewModel.userRole == .teacher ? "person.fill.viewfinder" : "studentdesk")
                            }
                            Section {
                                Button {
                                    Task { await viewModel.loadInitialData() }
                                } label: {
                                    Label("Refresh Now", systemImage: "arrow.clockwise")
                                }
                            }
                            Button(role: .destructive) {
                                viewModel.signOut()
                            } label: {
                                Label("Sign Out", systemImage: "rectangle.portrait.and.arrow.right")
                            }
                        } label: {
                            if let profile = viewModel.userProfile {
                                Text(String(profile.name?.givenName?.prefix(1) ?? "U").uppercased())
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 30, height: 30)
                                    .background(viewModel.userRole == .teacher ? Color.indigo : Color.blue)
                                    .clipShape(Circle())
                            } else {
                                Image(systemName: "ellipsis.circle")
                            }
                        }
                    }
                }
            }
            .alert("Error", isPresented: .init(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK") { viewModel.errorMessage = nil }
                if !viewModel.isSignedIn {
                    Button("Sign In Again") {
                        viewModel.errorMessage = nil
                        viewModel.signIn(as: viewModel.userRole)
                    }
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .navigationDestination(for: GCCourse.self) { course in
                CourseDetailView(
                    course: course,
                    courseWork: viewModel.courseWork[course.id] ?? [],
                    submissions: viewModel.submissions,
                    announcements: viewModel.announcements[course.id] ?? [],
                    isTeacher: viewModel.userRole == .teacher,
                    studentCount: viewModel.students[course.id]?.count,
                    teacherName: viewModel.teacherName(for: course.id),
                    topics: viewModel.topics[course.id] ?? [],
                    materials: viewModel.courseMaterials[course.id] ?? [],
                    viewModel: viewModel
                )
            }
        }
        .onAppear {
            withAnimation(.spring(duration: 0.6, bounce: 0.2)) {
                appeared = true
            }
        }
        .task {
            await viewModel.refreshIfNeeded()
        }
    }

    // MARK: - Sign In

    private var signInPrompt: some View {
        ScrollView {
            VStack(spacing: 0) {
                Spacer(minLength: 50)

                VStack(spacing: 28) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [.green.opacity(0.15), .green.opacity(0.03), .clear],
                                    center: .center,
                                    startRadius: 20,
                                    endRadius: 80
                                )
                            )
                            .frame(width: 160, height: 160)
                            .scaleEffect(appeared ? 1 : 0.3)

                        Circle()
                            .strokeBorder(
                                AngularGradient(
                                    colors: [.green.opacity(0.5), .blue.opacity(0.3), .green.opacity(0.1), .green.opacity(0.5)],
                                    center: .center
                                ),
                                lineWidth: 2
                            )
                            .frame(width: 110, height: 110)
                            .opacity(appeared ? 1 : 0)

                        Image(systemName: "graduationcap.fill")
                            .font(.system(size: 48))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.green, .blue.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .shadow(color: .green.opacity(0.3), radius: 10, y: 4)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : -15)

                    VStack(spacing: 10) {
                        Text("Google Classroom")
                            .font(.system(size: 30, weight: .bold))

                        Text("Connect your account to access courses,\nassignments, grades, and more")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 10)

                    VStack(spacing: 12) {
                        Button {
                            viewModel.signIn(as: .student)
                        } label: {
                            HStack(spacing: 10) {
                                if viewModel.isSigningIn && viewModel.userRole == .student {
                                    ProgressView()
                                        .tint(.white)
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "studentdesk")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                Text("Continue as Student")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: [Color(red: 0.26, green: 0.52, blue: 0.96), Color(red: 0.2, green: 0.4, blue: 0.85)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(.rect(cornerRadius: 14))
                            .shadow(color: .blue.opacity(0.2), radius: 10, y: 4)
                        }
                        .disabled(viewModel.isSigningIn)

                        Button {
                            viewModel.signIn(as: .teacher)
                        } label: {
                            HStack(spacing: 10) {
                                if viewModel.isSigningIn && viewModel.userRole == .teacher {
                                    ProgressView()
                                        .tint(.white)
                                        .controlSize(.small)
                                } else {
                                    Image(systemName: "person.fill.viewfinder")
                                        .font(.system(size: 16, weight: .semibold))
                                }
                                Text("Continue as Teacher")
                                    .font(.system(size: 16, weight: .semibold))
                            }
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 54)
                            .background(
                                LinearGradient(
                                    colors: [.indigo, .purple.opacity(0.85)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .clipShape(.rect(cornerRadius: 14))
                            .shadow(color: .indigo.opacity(0.2), radius: 10, y: 4)
                        }
                        .disabled(viewModel.isSigningIn)
                    }
                    .padding(.horizontal, 32)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 15)

                    if let error = viewModel.signInError {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.red)
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red.opacity(0.06))
                        .clipShape(.rect(cornerRadius: 10))
                        .padding(.horizontal, 32)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    VStack(spacing: 14) {
                        ClassroomFeatureRow(icon: "book.fill", title: "View Courses", subtitle: "Access all your active courses", color: .blue)
                        ClassroomFeatureRow(icon: "doc.text.fill", title: "Track Assignments", subtitle: "Stay on top of deadlines", color: .orange)
                        ClassroomFeatureRow(icon: "chart.bar.fill", title: "Monitor Grades", subtitle: "See your progress across courses", color: .green)
                        ClassroomFeatureRow(icon: "person.3.fill", title: "Teacher Dashboard", subtitle: "Monitor student performance", color: .purple)
                    }
                    .padding(.horizontal, 32)
                    .opacity(appeared ? 1 : 0)
                }

                Spacer(minLength: 50)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Student Content

    private var studentContent: some View {
        VStack(spacing: 0) {
            if !viewModel.isLoading && !viewModel.courses.isEmpty {
                studentTabPicker
                    .padding(.horizontal)
                    .padding(.vertical, 8)
            }

            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading {
                        loadingView
                    } else if viewModel.courses.isEmpty {
                        emptyState
                    } else {
                        switch viewModel.selectedTab {
                        case .upcoming:
                            focusNowCard
                            workloadCard
                            studyTimeEstimateCard
                            todaySummaryCard
                            studentProgressCard
                            weeklyTimeline
                            deadlineBanner
                            missingWorkSection
                            upcomingSection
                        case .stream:
                            streamSection
                        case .courses:
                            coursesGrid
                        case .announcements:
                            announcementsSection
                        case .grades:
                            gpaCard
                            courseCompletionRanking
                            gradesSection
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .refreshable {
                await viewModel.loadInitialData()
            }
            .task {
                if viewModel.courses.isEmpty {
                    await viewModel.loadInitialData()
                }
            }
        }
    }

    private var studentTabPicker: some View {
        HStack(spacing: 4) {
            ForEach(GoogleClassroomViewModel.ClassroomTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.snappy(duration: 0.25)) { viewModel.selectedTab = tab }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: studentTabIcon(for: tab))
                            .font(.system(size: 11, weight: .semibold))
                        Text(tab.rawValue)
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(viewModel.selectedTab == tab ? .white : .secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(viewModel.selectedTab == tab ? Color.blue : Color.clear)
                    .clipShape(.rect(cornerRadius: 10))
                }
                .sensoryFeedback(.selection, trigger: viewModel.selectedTab)
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func studentTabIcon(for tab: GoogleClassroomViewModel.ClassroomTab) -> String {
        switch tab {
        case .upcoming: return "clock.badge.exclamationmark"
        case .stream: return "bolt.horizontal.fill"
        case .courses: return "building.columns.fill"
        case .announcements: return "megaphone.fill"
        case .grades: return "checkmark.seal.fill"
        }
    }

    // MARK: - Workload Card

    @ViewBuilder
    private var workloadCard: some View {
        let level = viewModel.workloadScore
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(level.color.opacity(0.12))
                    .frame(width: 44, height: 44)
                Image(systemName: level.icon)
                    .font(.title3)
                    .foregroundStyle(level.color)
                    .symbolEffect(.bounce, value: level.rawValue)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("Workload")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(level.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(level.color)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(level.color.opacity(0.1))
                        .clipShape(Capsule())
                }
                Text(level.tip)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(level.color.opacity(0.15), lineWidth: 1)
                )
        )
    }

    // MARK: - Focus Now Card

    @ViewBuilder
    private var focusNowCard: some View {
        if let focus = viewModel.focusNowItem {
            let accentColor: Color = focus.urgencyLevel >= 3 ? .red : focus.urgencyLevel >= 2 ? .orange : .yellow
            let bgGradient: [Color] = focus.urgencyLevel >= 3 ? [.red.opacity(0.12), .red.opacity(0.05)] : focus.urgencyLevel >= 2 ? [.orange.opacity(0.12), .orange.opacity(0.05)] : [.yellow.opacity(0.12), .yellow.opacity(0.05)]

            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "target")
                        .font(.caption.bold())
                        .foregroundStyle(accentColor)
                        .symbolEffect(.pulse, options: .repeating.speed(0.5))
                    Text("FOCUS NOW")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(accentColor)
                        .tracking(0.5)
                    Spacer()
                    Text(focus.reason)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(accentColor.opacity(0.8))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.1))
                        .clipShape(Capsule())
                }

                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(focus.work.title)
                            .font(.subheadline.weight(.bold))
                            .lineLimit(2)
                        Text(focus.courseName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if let due = focus.work.dueAsDate {
                        let remaining = due.timeIntervalSince(Date())
                        let hours = Int(remaining / 3600)
                        VStack(spacing: 2) {
                            if remaining < 0 {
                                Text("LATE")
                                    .font(.system(size: 11, weight: .heavy))
                                    .foregroundStyle(.red)
                            } else if hours < 1 {
                                Text("\(max(1, Int(remaining / 60)))m")
                                    .font(.title3.bold().monospacedDigit())
                                    .foregroundStyle(accentColor)
                            } else if hours < 24 {
                                Text("\(hours)h")
                                    .font(.title3.bold().monospacedDigit())
                                    .foregroundStyle(accentColor)
                            } else {
                                Text("\(hours / 24)d")
                                    .font(.title3.bold().monospacedDigit())
                                    .foregroundStyle(accentColor)
                            }
                            Text("remaining")
                                .font(.system(size: 8))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(LinearGradient(colors: bgGradient, startPoint: .topLeading, endPoint: .bottomTrailing))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(accentColor.opacity(0.25), lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Weekly Timeline

    @ViewBuilder
    private var weeklyTimeline: some View {
        let timeline = viewModel.weeklyDeadlineTimeline
        if !timeline.allSatisfy({ $0.assignments.isEmpty }) || viewModel.thisWeekAssignmentCount > 0 {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("This Week")
                        .font(.subheadline.bold())
                    Spacer()
                    if viewModel.thisWeekAssignmentCount > 0 {
                        Text("\(viewModel.thisWeekAssignmentCount) due")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 0) {
                    ForEach(timeline, id: \.date) { day in
                        VStack(spacing: 8) {
                            Text(day.dayLabel)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(day.isToday ? .blue : .secondary)

                            ZStack {
                                Circle()
                                    .fill(day.isToday ? Color.blue : day.assignments.isEmpty ? Color(.tertiarySystemGroupedBackground) : Color.green.opacity(0.15))
                                    .frame(width: 34, height: 34)

                                if day.assignments.isEmpty {
                                    Text(day.dayNumber)
                                        .font(.caption.weight(day.isToday ? .bold : .medium).monospacedDigit())
                                        .foregroundStyle(day.isToday ? .white : .secondary)
                                } else {
                                    Text("\(day.assignments.count)")
                                        .font(.caption.bold().monospacedDigit())
                                        .foregroundStyle(day.isToday ? .white : .green)
                                }
                            }

                            RoundedRectangle(cornerRadius: 2)
                                .fill(day.assignments.isEmpty ? Color.clear : (day.isToday ? Color.blue : Color.green.opacity(0.5)))
                                .frame(width: 4, height: day.assignments.isEmpty ? 0 : min(CGFloat(day.assignments.count) * 6, 18))
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    // MARK: - Today Summary

    @ViewBuilder
    private var todaySummaryCard: some View {
        let dueToday = viewModel.dueTodayAssignments()
        let overdue = viewModel.overdueAssignments()
        let recentAnnouncements = viewModel.recentAnnouncements

        if !dueToday.isEmpty || !overdue.isEmpty || !recentAnnouncements.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.orange)
                    Text("Today's Snapshot")
                        .font(.subheadline.bold())
                    Spacer()
                    Text(Date(), style: .date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if !dueToday.isEmpty {
                    HStack(spacing: 10) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.system(size: 13))
                            .foregroundStyle(.orange)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(dueToday.count) due today")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                            Text(dueToday.prefix(3).map { $0.work.title }.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                if !overdue.isEmpty {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(.red)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(overdue.count) overdue")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                            Text(overdue.prefix(2).map { $0.work.title }.joined(separator: ", "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                if !recentAnnouncements.isEmpty {
                    HStack(spacing: 10) {
                        Image(systemName: "megaphone.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(.purple)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(recentAnnouncements.count) new announcements")
                                .font(.caption.bold())
                                .foregroundStyle(.purple)
                            Text(recentAnnouncements.first?.course.name ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.orange.opacity(0.3), .purple.opacity(0.15)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
        }
    }

    private var studentProgressCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 0) {
                StudentStatItem(value: "\(viewModel.courses.count)", label: "Courses", icon: "building.columns.fill", color: .blue)
                StudentStatItem(value: "\(viewModel.totalAssignments)", label: "Tasks", icon: "doc.text.fill", color: .orange)
                StudentStatItem(value: "\(viewModel.completedAssignments)", label: "Done", icon: "checkmark.circle.fill", color: .green)
                StudentStatItem(value: "\(viewModel.overdueAssignments().count)", label: "Overdue", icon: "exclamationmark.circle.fill", color: .red)
            }

            if viewModel.totalAssignments > 0 {
                VStack(spacing: 6) {
                    HStack {
                        Text("Overall Progress")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(viewModel.overallProgress * 100))%")
                            .font(.caption.bold())
                            .foregroundStyle(.blue)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.quaternarySystemFill))
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [.blue, .green],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(width: geo.size.width * viewModel.overallProgress)
                                .animation(.spring(duration: 0.5), value: viewModel.overallProgress)
                        }
                    }
                    .frame(height: 6)
                }
                .padding(.horizontal, 4)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    @ViewBuilder
    private var deadlineBanner: some View {
        let nextDeadline = viewModel.nextDeadlineItem()
        if let item = nextDeadline {
            HStack(spacing: 12) {
                Image(systemName: "alarm.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.orange)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Deadline")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(item.work.title)
                        .font(.subheadline.bold())
                        .lineLimit(1)
                }

                Spacer()

                if let due = item.work.dueAsDate {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(due, style: .relative)
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                        Text(item.course.name)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.orange.opacity(0.2), lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Courses Grid (Student)

    private var coursesGrid: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("My Classes")
                        .font(.title3.bold())
                    Text("\(viewModel.filteredCourses.count) active course\(viewModel.filteredCourses.count == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("Search courses...", text: $viewModel.courseSearchText)
                    .font(.subheadline)
                if !viewModel.courseSearchText.isEmpty {
                    Button {
                        viewModel.courseSearchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 12))

            if viewModel.filteredCourses.isEmpty && !viewModel.courseSearchText.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 30))
                        .foregroundStyle(.secondary)
                    Text("No courses match \"\(viewModel.courseSearchText)\"")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 24)
            }

            ForEach(viewModel.filteredCourses) { course in
                NavigationLink(value: course) {
                    ImportedCourseCard(
                        course: course,
                        teacherName: viewModel.teacherName(for: course.id),
                        workCount: viewModel.courseWork[course.id]?.count ?? 0,
                        completedCount: viewModel.courseWork[course.id]?.filter { viewModel.submissions[$0.id]?.isCompleted == true }.count ?? 0,
                        announcementCount: viewModel.announcements[course.id]?.count ?? 0,
                        averageGrade: viewModel.courseGradeAverage(for: course.id),
                        upcomingCount: viewModel.upcomingWorkForCourse(course.id).count,
                        materialCount: viewModel.courseMaterials[course.id]?.count ?? 0
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    if let link = course.alternateLink, let url = URL(string: link) {
                        Link(destination: url) {
                            Label("Open in Google Classroom", systemImage: "safari")
                        }
                    }
                    if let code = course.enrollmentCode, !code.isEmpty {
                        Button {
                            UIPasteboard.general.string = code
                        } label: {
                            Label("Copy Class Code", systemImage: "doc.on.doc")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Teacher Content

    private var teacherContent: some View {
        VStack(spacing: 0) {
            if !viewModel.isLoading && !viewModel.courses.isEmpty {
                teacherTabPicker
                    .padding(.horizontal)
                    .padding(.vertical, 8)
            }

            ScrollView {
                VStack(spacing: 16) {
                    if viewModel.isLoading || viewModel.isLoadingStudents {
                        loadingView
                    } else if viewModel.courses.isEmpty {
                        emptyState
                    } else {
                        switch viewModel.selectedTeacherTab {
                        case .overview:
                            teacherOverview
                        case .struggling:
                            strugglingStudentsSection
                        case .roster:
                            studentRosterSection
                        case .courses:
                            teacherCoursesSection
                        case .announcements:
                            announcementsSection
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .refreshable {
                await viewModel.loadInitialData()
            }
            .task {
                if viewModel.courses.isEmpty {
                    await viewModel.loadInitialData()
                }
            }
        }
    }

    private var teacherTabPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(GoogleClassroomViewModel.TeacherTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.snappy(duration: 0.25)) { viewModel.selectedTeacherTab = tab }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: teacherTabIcon(for: tab))
                                .font(.system(size: 11, weight: .semibold))
                            Text(tab.rawValue)
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundStyle(viewModel.selectedTeacherTab == tab ? .white : .secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 9)
                        .background(viewModel.selectedTeacherTab == tab ? Color.indigo : Color.clear)
                        .clipShape(.rect(cornerRadius: 10))
                    }
                    .sensoryFeedback(.selection, trigger: viewModel.selectedTeacherTab)
                }
            }
            .padding(4)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .contentMargins(.horizontal, 0)
    }

    private func teacherTabIcon(for tab: GoogleClassroomViewModel.TeacherTab) -> String {
        switch tab {
        case .overview: return "chart.pie.fill"
        case .struggling: return "exclamationmark.triangle.fill"
        case .roster: return "person.3.fill"
        case .courses: return "building.columns.fill"
        case .announcements: return "megaphone.fill"
        }
    }

    // MARK: - Teacher Overview

    private var teacherOverview: some View {
        VStack(spacing: 16) {
            if let profile = viewModel.userProfile {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 52, height: 52)
                        Text(String(profile.name?.givenName?.prefix(1) ?? "T").uppercased())
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Welcome back,")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(profile.name?.givenName ?? "Teacher")
                            .font(.title3.bold())
                    }

                    Spacer()

                    Text("Teacher")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.indigo.opacity(0.12))
                        .clipShape(Capsule())
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                TeacherStatCard(icon: "building.columns.fill", value: "\(viewModel.courses.count)", label: "Courses", color: .blue)
                TeacherStatCard(icon: "person.3.fill", value: "\(viewModel.totalStudentCount)", label: "Students", color: .teal)
                TeacherStatCard(icon: "exclamationmark.triangle.fill", value: "\(viewModel.strugglingStudents.count)", label: "Struggling", color: .orange)
                TeacherStatCard(icon: "xmark.octagon.fill", value: "\(viewModel.atRiskStudents.count)", label: "At Risk", color: .red)
            }

            teacherClassAveragesCard

            if !viewModel.atRiskStudents.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Immediate Attention", systemImage: "exclamationmark.triangle.fill")
                            .font(.headline)
                            .foregroundStyle(.red)
                        Spacer()
                        Button {
                            withAnimation(.snappy) { viewModel.selectedTeacherTab = .struggling }
                        } label: {
                            Text("See All")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                        }
                    }

                    ForEach(viewModel.atRiskStudents.prefix(3)) { student in
                        StudentAlertCard(performance: student)
                    }
                }
            }

            if !viewModel.strugglingStudents.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Needs Support", systemImage: "hand.raised.fill")
                            .font(.headline)
                            .foregroundStyle(.orange)
                        Spacer()
                        Button {
                            withAnimation(.snappy) { viewModel.selectedTeacherTab = .struggling }
                        } label: {
                            Text("See All")
                                .font(.caption.bold())
                                .foregroundStyle(.orange)
                        }
                    }

                    ForEach(viewModel.strugglingStudents.filter { !$0.atRisk }.prefix(3)) { student in
                        StudentAlertCard(performance: student)
                    }
                }
            }

            if viewModel.strugglingStudents.isEmpty && viewModel.atRiskStudents.isEmpty && !viewModel.studentPerformances.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                    Text("All Students On Track")
                        .font(.headline)
                    Text("No students are currently struggling.\nGreat job!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    @ViewBuilder
    private var teacherClassAveragesCard: some View {
        let courseAverages = viewModel.courseAverages
        if !courseAverages.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Label("Class Averages", systemImage: "chart.bar.fill")
                        .font(.subheadline.bold())
                    Spacer()
                }

                ForEach(courseAverages, id: \.courseId) { item in
                    HStack(spacing: 12) {
                        Text(String(item.name.prefix(2)).uppercased())
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                            .frame(width: 32, height: 32)
                            .background(item.color.gradient)
                            .clipShape(.rect(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.name)
                                .font(.caption.weight(.medium))
                                .lineLimit(1)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.quaternarySystemFill))
                                    Capsule()
                                        .fill(item.color.gradient)
                                        .frame(width: max(0, geo.size.width * item.average / 100))
                                }
                            }
                            .frame(height: 5)
                        }

                        Text("\(Int(item.average))%")
                            .font(.caption.bold())
                            .foregroundStyle(item.average >= 80 ? .green : item.average >= 60 ? .orange : .red)
                            .frame(width: 38, alignment: .trailing)
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Struggling Students

    private var strugglingStudentsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !viewModel.courses.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "All Courses", isSelected: viewModel.selectedCourseFilter == nil) {
                            withAnimation(.snappy) { viewModel.selectedCourseFilter = nil }
                        }
                        ForEach(viewModel.courses) { course in
                            FilterChip(title: course.name, isSelected: viewModel.selectedCourseFilter == course.id) {
                                withAnimation(.snappy) { viewModel.selectedCourseFilter = course.id }
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 0)
            }

            let atRisk = viewModel.filteredPerformances.filter { $0.atRisk }
            let struggling = viewModel.filteredPerformances.filter { $0.isStruggling && !$0.atRisk }

            if atRisk.isEmpty && struggling.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "hand.thumbsup.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.green)
                    Text("No At-Risk Students")
                        .font(.headline)
                    Text("All students in this view are performing well.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                if !atRisk.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Critical (\(atRisk.count))", systemImage: "xmark.octagon.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)

                        ForEach(atRisk) { student in
                            StudentPerformanceCard(performance: student)
                        }
                    }
                }

                if !struggling.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Struggling (\(struggling.count))", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)

                        ForEach(struggling) { student in
                            StudentPerformanceCard(performance: student)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Student Roster

    private var studentRosterSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 14))
                TextField("Search students...", text: $viewModel.searchText)
                    .textFieldStyle(.plain)
                    .font(.subheadline)
                if !viewModel.searchText.isEmpty {
                    Button {
                        viewModel.searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 14))
                    }
                }
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 12))

            if !viewModel.courses.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "All", isSelected: viewModel.selectedCourseFilter == nil) {
                            withAnimation(.snappy) { viewModel.selectedCourseFilter = nil }
                        }
                        ForEach(viewModel.courses) { course in
                            FilterChip(title: course.name, isSelected: viewModel.selectedCourseFilter == course.id) {
                                withAnimation(.snappy) { viewModel.selectedCourseFilter = course.id }
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 0)
            }

            let filtered = viewModel.filteredPerformances
            if filtered.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "person.slash")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("No Students Found")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 40)
            } else {
                Text("\(filtered.count) students")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ForEach(filtered) { student in
                    StudentPerformanceCard(performance: student)
                }
            }
        }
    }

    // MARK: - Teacher Courses (navigable)

    private var teacherCoursesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(viewModel.courses.count) Active Courses")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            ForEach(viewModel.courses) { course in
                NavigationLink(value: course) {
                    TeacherCourseRow(
                        course: course,
                        workCount: viewModel.courseWork[course.id]?.count ?? 0,
                        studentCount: viewModel.students[course.id]?.count
                    )
                }
                .buttonStyle(.plain)
                .contextMenu {
                    if let link = course.alternateLink, let url = URL(string: link) {
                        Link(destination: url) {
                            Label("Open in Google Classroom", systemImage: "safari")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Shared Sections

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text(viewModel.userRole == .teacher ? "Loading teacher dashboard..." : "Loading your courses...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("No Active Courses")
                .font(.title3.bold())
            Text("You don't have any active courses\nin Google Classroom.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await viewModel.loadInitialData() }
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .tint(.blue)
            .padding(.top, 8)
        }
        .padding(.top, 60)
    }

    @ViewBuilder
    private var upcomingSection: some View {
        let overdue = viewModel.overdueAssignments()
        let upcoming = viewModel.upcomingAssignments()

        if overdue.isEmpty && upcoming.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: appeared)
                Text("All caught up!")
                    .font(.headline)
                Text("No upcoming assignments due.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        } else {
            if !overdue.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Overdue (\(overdue.count))", systemImage: "exclamationmark.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.red)

                    ForEach(overdue.prefix(5), id: \.work.id) { item in
                        UpcomingWorkCard(
                            courseName: item.course.name,
                            work: item.work,
                            submission: viewModel.submissions[item.work.id],
                            isOverdue: true
                        )
                    }
                }
            }

            if !upcoming.isEmpty {
                let todayItems = upcoming.filter { Calendar.current.isDateInToday($0.work.dueAsDate ?? .distantFuture) }
                let tomorrowItems = upcoming.filter { Calendar.current.isDateInTomorrow($0.work.dueAsDate ?? .distantFuture) }
                let laterItems = upcoming.filter {
                    guard let due = $0.work.dueAsDate else { return true }
                    return !Calendar.current.isDateInToday(due) && !Calendar.current.isDateInTomorrow(due)
                }

                if !todayItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Today (\(todayItems.count))", systemImage: "sun.max.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)

                        ForEach(todayItems, id: \.work.id) { item in
                            UpcomingWorkCard(
                                courseName: item.course.name,
                                work: item.work,
                                submission: viewModel.submissions[item.work.id],
                                isOverdue: false
                            )
                        }
                    }
                }

                if !tomorrowItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Tomorrow (\(tomorrowItems.count))", systemImage: "sunrise.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.yellow)

                        ForEach(tomorrowItems, id: \.work.id) { item in
                            UpcomingWorkCard(
                                courseName: item.course.name,
                                work: item.work,
                                submission: viewModel.submissions[item.work.id],
                                isOverdue: false
                            )
                        }
                    }
                }

                if !laterItems.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("Coming Up (\(laterItems.count))", systemImage: "clock.badge.exclamationmark")
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)

                        ForEach(laterItems, id: \.work.id) { item in
                            UpcomingWorkCard(
                                courseName: item.course.name,
                                work: item.work,
                                submission: viewModel.submissions[item.work.id],
                                isOverdue: false
                            )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Stream

    @ViewBuilder
    private var streamSection: some View {
        let stream = viewModel.activityStream
        if stream.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "bolt.horizontal")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Activity Yet")
                    .font(.headline)
                Text("Your course activity will appear here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.horizontal.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text("Recent Activity")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(stream.count) items")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ForEach(stream.prefix(30)) { item in
                    ActivityStreamCard(item: item)
                }
            }
        }
    }

    // MARK: - Study Time Estimate

    @ViewBuilder
    private var studyTimeEstimateCard: some View {
        let upcoming = viewModel.upcomingAssignments()
        if !upcoming.isEmpty {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.teal.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Image(systemName: "hourglass.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.teal)
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("Study Time")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Text(viewModel.totalStudyTimeThisWeek)
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.teal)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(Color.teal.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    Text("Estimated study time needed this week")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.teal.opacity(0.15), lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Missing Work Priority

    @ViewBuilder
    private var missingWorkSection: some View {
        let missing = viewModel.missingWorkPriority
        if !missing.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.red)
                    Text("Missing Work")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(missing.count) item\(missing.count == 1 ? "" : "s")")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.red.opacity(0.1))
                        .clipShape(Capsule())
                }

                ForEach(missing.prefix(5), id: \.work.id) { item in
                    MissingWorkCard(
                        courseName: item.course.name,
                        work: item.work,
                        daysOverdue: item.daysOverdue,
                        estimatedTime: viewModel.estimatedStudyTime(for: item.work)
                    )
                }

                if missing.count > 5 {
                    Text("+ \(missing.count - 5) more missing")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
            }
        }
    }

    // MARK: - GPA Card

    @ViewBuilder
    private var gpaCard: some View {
        if let gpa = viewModel.estimatedGPA {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color(.quaternarySystemFill), lineWidth: 6)
                    Circle()
                        .trim(from: 0, to: gpa / 4.0)
                        .stroke(
                            LinearGradient(
                                colors: gpa >= 3.5 ? [.green, .mint] : gpa >= 2.5 ? [.orange, .yellow] : [.red, .orange],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.8), value: gpa)
                    VStack(spacing: 1) {
                        Text(String(format: "%.2f", gpa))
                            .font(.title3.bold())
                        Text("GPA")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(width: 72, height: 72)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Estimated GPA")
                        .font(.headline)
                    Text(gpaDescription(gpa))
                        .font(.caption.bold())
                        .foregroundStyle(gpa >= 3.5 ? .green : gpa >= 2.5 ? .orange : .red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background((gpa >= 3.5 ? Color.green : gpa >= 2.5 ? Color.orange : Color.red).opacity(0.1))
                        .clipShape(Capsule())
                    Text("Based on \(viewModel.courseGradeSummaries.count) course\(viewModel.courseGradeSummaries.count == 1 ? "" : "s") with grades")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(.secondarySystemGroupedBackground))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [.green.opacity(0.2), .blue.opacity(0.1)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
            )
        }
    }

    private func gpaDescription(_ gpa: Double) -> String {
        if gpa >= 3.7 { return "Dean's List" }
        if gpa >= 3.5 { return "Honors" }
        if gpa >= 3.0 { return "Good Standing" }
        if gpa >= 2.5 { return "Satisfactory" }
        if gpa >= 2.0 { return "Needs Improvement" }
        return "Academic Warning"
    }

    // MARK: - Course Completion Ranking

    @ViewBuilder
    private var courseCompletionRanking: some View {
        let rankings = viewModel.courseCompletionRanking
        if rankings.count > 1 {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                    Text("Completion Ranking")
                        .font(.subheadline.bold())
                    Spacer()
                }

                ForEach(Array(rankings.enumerated()), id: \.element.course.id) { index, item in
                    HStack(spacing: 12) {
                        Text("\(index + 1)")
                            .font(.caption.bold())
                            .foregroundStyle(index == 0 ? .yellow : .secondary)
                            .frame(width: 22)

                        Text(item.course.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)

                        Spacer()

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color(.quaternarySystemFill))
                                Capsule()
                                    .fill(item.completionRate >= 0.8 ? Color.green.gradient : item.completionRate >= 0.5 ? Color.orange.gradient : Color.red.gradient)
                                    .frame(width: max(0, geo.size.width * item.completionRate))
                            }
                        }
                        .frame(width: 60, height: 5)

                        Text("\(Int(item.completionRate * 100))%")
                            .font(.caption.bold())
                            .foregroundStyle(item.completionRate >= 0.8 ? .green : item.completionRate >= 0.5 ? .orange : .red)
                            .frame(width: 38, alignment: .trailing)
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    @ViewBuilder
    private var announcementsSection: some View {
        let allAnnouncements = viewModel.allAnnouncements
        if allAnnouncements.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "megaphone")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Announcements")
                    .font(.headline)
                Text("No announcements have been posted yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("\(allAnnouncements.count) Announcements")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                ForEach(allAnnouncements.prefix(20), id: \.announcement.id) { item in
                    AnnouncementCard(courseName: item.course.name, announcement: item.announcement)
                }
            }
        }
    }

    @ViewBuilder
    private var gradesSection: some View {
        let graded = viewModel.gradedWork.filter { $0.submission.assignedGrade != nil }
        let summaries = viewModel.courseGradeSummaries
        if graded.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "chart.bar.doc.horizontal")
                    .font(.system(size: 40))
                    .foregroundStyle(.secondary)
                Text("No Grades Yet")
                    .font(.headline)
                Text("Grades will appear here once your\nteachers return assignments.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 40)
        } else {
            VStack(alignment: .leading, spacing: 12) {
                gradesSummaryCard(graded: graded)

                if !summaries.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "building.columns.fill")
                                .font(.caption)
                                .foregroundStyle(.blue)
                            Text("By Course")
                                .font(.subheadline.bold())
                            Spacer()
                        }

                        ForEach(summaries) { summary in
                            GCCourseGradeRow(summary: summary)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 14))
                }

                Text("\(graded.count) Graded Assignments")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)

                ForEach(graded, id: \.work.id) { item in
                    GradeCard(courseName: item.course.name, work: item.work, submission: item.submission)
                }
            }
        }
    }

    private func gradesSummaryCard(graded: [(course: GCCourse, work: GCCourseWork, submission: GCStudentSubmission)]) -> some View {
        let totalPoints = graded.reduce(0.0) { $0 + ($1.submission.assignedGrade ?? 0) }
        let totalMax = graded.reduce(0.0) { $0 + ($1.work.maxPoints ?? 100) }
        let avgPct = totalMax > 0 ? (totalPoints / totalMax) * 100 : 0
        let highCount = graded.filter {
            guard let g = $0.submission.assignedGrade, let m = $0.work.maxPoints, m > 0 else { return false }
            return g / m >= 0.9
        }.count

        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 6)
                Circle()
                    .trim(from: 0, to: avgPct / 100)
                    .stroke(
                        LinearGradient(
                            colors: avgPct >= 80 ? [.green, .mint] : avgPct >= 60 ? [.orange, .yellow] : [.red, .orange],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 1) {
                    Text("\(Int(avgPct))%")
                        .font(.title3.bold())
                    Text("avg")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 72, height: 72)

            VStack(alignment: .leading, spacing: 6) {
                Text("Grade Overview")
                    .font(.headline)
                HStack(spacing: 12) {
                    Label("\(graded.count) graded", systemImage: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if highCount > 0 {
                        Label("\(highCount) A's", systemImage: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                }
            }

            Spacer()
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    @ViewBuilder
    private func courseGradeBreakdown(graded: [(course: GCCourse, work: GCCourseWork, submission: GCStudentSubmission)]) -> some View {
        let courseIds = Array(Set(graded.map { $0.course.id }))
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

        if courseIds.count > 1 {
            VStack(alignment: .leading, spacing: 10) {
                Text("By Course")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                ForEach(courseIds, id: \.self) { courseId in
                    let courseGraded = graded.filter { $0.course.id == courseId }
                    let courseName = courseGraded.first?.course.name ?? ""
                    let tp = courseGraded.reduce(0.0) { $0 + ($1.submission.assignedGrade ?? 0) }
                    let tm = courseGraded.reduce(0.0) { $0 + ($1.work.maxPoints ?? 100) }
                    let avg = tm > 0 ? (tp / tm) * 100 : 0
                    let hash = abs(courseId.hashValue)
                    let color = courseColors[hash % courseColors.count]

                    HStack(spacing: 10) {
                        Circle()
                            .fill(color)
                            .frame(width: 8, height: 8)

                        Text(courseName)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)

                        Spacer()

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.quaternarySystemFill))
                                Capsule().fill(color.gradient)
                                    .frame(width: max(0, geo.size.width * avg / 100))
                            }
                        }
                        .frame(width: 80, height: 5)

                        Text("\(Int(avg))%")
                            .font(.caption.bold())
                            .foregroundStyle(avg >= 80 ? .green : avg >= 60 ? .orange : .red)
                            .frame(width: 36, alignment: .trailing)
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }
}

// MARK: - Supporting Views

private struct ClassroomFeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.1))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}

private struct StudentStatItem: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(color)
            Text(value)
                .font(.system(size: 18, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ImportedCourseCard: View {
    let course: GCCourse
    let teacherName: String?
    let workCount: Int
    let completedCount: Int
    let announcementCount: Int
    let averageGrade: Double?
    let upcomingCount: Int
    let materialCount: Int

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(course.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var progress: Double {
        guard workCount > 0 else { return 0 }
        return Double(completedCount) / Double(workCount)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(courseColor.gradient)
                    .frame(width: 52, height: 52)
                    .overlay {
                        Text(String(course.name.prefix(2)).uppercased())
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                    }
                    .shadow(color: courseColor.opacity(0.25), radius: 6, y: 3)

                VStack(alignment: .leading, spacing: 4) {
                    Text(course.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let section = course.section, !section.isEmpty {
                        Text(section)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }

                    if let teacher = teacherName {
                        HStack(spacing: 4) {
                            Image(systemName: "person.fill")
                                .font(.system(size: 9))
                            Text(teacher)
                                .font(.caption)
                                .lineLimit(1)
                        }
                        .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(.tertiary)
            }

            if let desc = course.descriptionHeading ?? course.description, !desc.isEmpty {
                Text(desc)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 10)
            }

            HStack(spacing: 8) {
                if let room = course.room, !room.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin.circle.fill")
                            .font(.system(size: 10))
                        Text(room)
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(courseColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(courseColor.opacity(0.1))
                    .clipShape(Capsule())
                }

                if upcomingCount > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.fill")
                            .font(.system(size: 10))
                        Text("\(upcomingCount) upcoming")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
                }

                if let avg = averageGrade {
                    HStack(spacing: 4) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 10))
                        Text("\(Int(avg))%")
                            .font(.caption2.weight(.bold))
                    }
                    .foregroundStyle(avg >= 80 ? .green : avg >= 60 ? .orange : .red)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((avg >= 80 ? Color.green : avg >= 60 ? Color.orange : Color.red).opacity(0.1))
                    .clipShape(Capsule())
                }

                Spacer()

                HStack(spacing: 12) {
                    Label("\(workCount)", systemImage: "doc.text.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)

                    if announcementCount > 0 {
                        Label("\(announcementCount)", systemImage: "megaphone.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    if materialCount > 0 {
                        Label("\(materialCount)", systemImage: "folder.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(.top, 12)

            if workCount > 0 {
                VStack(spacing: 5) {
                    HStack {
                        Text("\(completedCount)/\(workCount) completed")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(progress * 100))%")
                            .font(.caption2.bold())
                            .foregroundStyle(courseColor)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.quaternarySystemFill))
                            Capsule()
                                .fill(courseColor.gradient)
                                .frame(width: max(0, geo.size.width * progress))
                                .animation(.spring(duration: 0.5), value: progress)
                        }
                    }
                    .frame(height: 5)
                }
                .padding(.top, 10)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct TeacherCourseRow: View {
    let course: GCCourse
    let workCount: Int
    let studentCount: Int?

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(course.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(courseColor.gradient)
                .frame(width: 48, height: 48)
                .overlay {
                    Text(String(course.name.prefix(1)).uppercased())
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(course.name)
                    .font(.subheadline.bold())
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    if let section = course.section {
                        Text(section)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if let count = studentCount {
                        Label("\(count) students", systemImage: "person.2.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Label("\(workCount)", systemImage: "doc.text.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.caption.bold())
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct FilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? Color.indigo : Color(.tertiarySystemGroupedBackground))
                .clipShape(Capsule())
        }
    }
}

private struct TeacherStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(color.opacity(0.12))
                    .frame(width: 36, height: 36)
                Image(systemName: icon)
                    .font(.system(size: 15))
                    .foregroundStyle(color)
            }
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct StudentAlertCard: View {
    let performance: StudentPerformance

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.12))
                    .frame(width: 42, height: 42)
                Text(String(performance.name.prefix(1)).uppercased())
                    .font(.subheadline.bold())
                    .foregroundStyle(statusColor)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(performance.name)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Text(performance.courseName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                if let avg = performance.averageGrade {
                    Text("\(Int(avg))%")
                        .font(.subheadline.bold())
                        .foregroundStyle(statusColor)
                }
                if performance.missingCount > 0 {
                    Text("\(performance.missingCount) missing")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var statusColor: Color {
        if performance.atRisk { return .red }
        if performance.isStruggling { return .orange }
        return .green
    }
}

private struct StudentPerformanceCard: View {
    let performance: StudentPerformance

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.12))
                        .frame(width: 44, height: 44)
                    Text(String(performance.name.prefix(1)).uppercased())
                        .font(.subheadline.bold())
                        .foregroundStyle(statusColor)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(performance.name)
                        .font(.subheadline.bold())
                    HStack(spacing: 6) {
                        Text(performance.courseName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if let email = performance.email {
                            Text("·")
                                .foregroundStyle(.secondary)
                            Text(email)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                }

                Spacer()

                if performance.atRisk {
                    Image(systemName: "exclamationmark.octagon.fill")
                        .foregroundStyle(.red)
                } else if performance.isStruggling {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                } else {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                }
            }

            Divider()
                .padding(.vertical, 10)

            HStack(spacing: 0) {
                PerformanceMetric(
                    label: "Avg Grade",
                    value: performance.averageGrade != nil ? "\(Int(performance.averageGrade!))%" : "—",
                    color: gradeColor
                )
                PerformanceMetric(
                    label: "Submitted",
                    value: "\(performance.submittedCount)/\(performance.totalAssignments)",
                    color: performance.completionRate >= 0.8 ? .green : .orange
                )
                PerformanceMetric(
                    label: "Missing",
                    value: "\(performance.missingCount)",
                    color: performance.missingCount > 0 ? .red : .green
                )
                PerformanceMetric(
                    label: "Late",
                    value: "\(performance.lateCount)",
                    color: performance.lateCount > 0 ? .orange : .green
                )
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var statusColor: Color {
        if performance.atRisk { return .red }
        if performance.isStruggling { return .orange }
        return .green
    }

    private var gradeColor: Color {
        guard let avg = performance.averageGrade else { return .secondary }
        if avg >= 90 { return .green }
        if avg >= 70 { return .orange }
        return .red
    }
}

private struct PerformanceMetric: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.subheadline.bold())
                .foregroundStyle(color)
                .monospacedDigit()
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct UpcomingWorkCard: View {
    let courseName: String
    let work: GCCourseWork
    let submission: GCStudentSubmission?
    var isOverdue: Bool = false

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(isOverdue ? Color.red : dueDateColor)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 5) {
                Text(work.title)
                    .font(.subheadline.bold())
                    .lineLimit(2)

                HStack(spacing: 6) {
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let due = work.formattedDueDate {
                        Text("·")
                            .foregroundStyle(.secondary)
                        HStack(spacing: 3) {
                            Image(systemName: "calendar")
                                .font(.system(size: 9))
                            Text(due)
                                .font(.caption.bold())
                        }
                        .foregroundStyle(isOverdue ? .red : dueDateColor)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Image(systemName: workTypeIcon)
                    .font(.system(size: 16))
                    .foregroundStyle(.secondary)

                if let sub = submission {
                    Text(sub.stateLabel)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(sub.isCompleted ? .green : .orange)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
        .contextMenu {
            if let link = work.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open in Classroom", systemImage: "safari")
                }
            }
            if let points = work.maxPoints {
                Label("\(Int(points)) points", systemImage: "star.fill")
            }
        }
    }

    private var dueDateColor: Color {
        guard let due = work.dueAsDate else { return .secondary }
        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: due).day ?? 0
        if daysUntil <= 1 { return .red }
        if daysUntil <= 3 { return .orange }
        return .green
    }

    private var workTypeIcon: String {
        switch work.workType {
        case "ASSIGNMENT": return "doc.text.fill"
        case "SHORT_ANSWER_QUESTION": return "questionmark.circle.fill"
        case "MULTIPLE_CHOICE_QUESTION": return "list.bullet.circle.fill"
        default: return "doc.fill"
        }
    }
}

private struct AnnouncementCard: View {
    let courseName: String
    let announcement: GCAnnouncement
    @State private var isExpanded: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "megaphone.fill")
                    .font(.caption)
                    .foregroundStyle(.purple)
                Text(courseName)
                    .font(.caption.bold())
                    .foregroundStyle(.purple)
                Spacer()
                if let date = announcement.formattedDate {
                    Text(date)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Text(announcement.text)
                .font(.subheadline)
                .foregroundStyle(.primary)
                .lineLimit(isExpanded ? nil : 4)

            if announcement.text.count > 200 {
                Button {
                    withAnimation(.snappy(duration: 0.2)) { isExpanded.toggle() }
                } label: {
                    Text(isExpanded ? "Show Less" : "Read More")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.purple)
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

private struct GradeCard: View {
    let courseName: String
    let work: GCCourseWork
    let submission: GCStudentSubmission

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(gradeColor.opacity(0.12))
                    .frame(width: 46, height: 46)

                if let grade = submission.assignedGrade {
                    Text("\(Int(grade))")
                        .font(.subheadline.bold())
                        .foregroundStyle(gradeColor)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(work.title)
                    .font(.subheadline.bold())
                    .lineLimit(1)

                HStack(spacing: 6) {
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let maxPts = work.maxPoints {
                        Text("/ \(Int(maxPts)) pts")
                            .font(.caption.bold())
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let grade = submission.assignedGrade, let max = work.maxPoints, max > 0 {
                    Text("\(Int(grade / max * 100))%")
                        .font(.caption.bold())
                        .foregroundStyle(gradeColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(gradeColor.opacity(0.1))
                        .clipShape(Capsule())
                }

                if submission.late == true {
                    Text("Late")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.red)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
        .contextMenu {
            if let link = work.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open in Classroom", systemImage: "safari")
                }
            }
        }
    }

    private var gradeColor: Color {
        guard let grade = submission.assignedGrade, let max = work.maxPoints, max > 0 else { return .blue }
        let pct = grade / max
        if pct >= 0.9 { return .green }
        if pct >= 0.7 { return .orange }
        return .red
    }
}

private struct GCCourseGradeRow: View {
    let summary: GCCourseGradeSummary

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(summary.color.gradient)
                .frame(width: 40, height: 40)
                .overlay {
                    Text(String(summary.name.prefix(2)).uppercased())
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(summary.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text("\(summary.gradedCount)/\(summary.totalCount) graded")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 3) {
                Text(summary.letter)
                    .font(.headline.bold())
                    .foregroundStyle(letterColor)
                Text("\(Int(summary.average))%")
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.quaternarySystemFill))
                    Capsule()
                        .fill(summary.color.gradient)
                        .frame(width: max(0, geo.size.width * summary.average / 100))
                }
            }
            .frame(width: 50, height: 6)
        }
    }

    private var letterColor: Color {
        switch summary.letter {
        case "A", "A-": return .green
        case "B+", "B", "B-": return .blue
        case "C+", "C", "C-": return .orange
        default: return .red
        }
    }
}

private struct ActivityStreamCard: View {
    let item: GCActivityItem

    private var itemColor: Color {
        switch item.color {
        case "green": return .green
        case "purple": return .purple
        case "orange": return .orange
        case "red": return .red
        case "teal": return .teal
        default: return .blue
        }
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(itemColor.opacity(0.12))
                    .frame(width: 38, height: 38)
                Image(systemName: item.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(itemColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(activityLabel)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(itemColor)
                        .tracking(0.3)
                    Text(item.courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Text(item.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let subtitle = item.subtitle, !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                if let date = item.date {
                    Text(date, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                if let link = item.alternateLink, let url = URL(string: link) {
                    Link(destination: url) {
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var activityLabel: String {
        switch item.type {
        case .assignment: return "ASSIGNMENT"
        case .announcement: return "ANNOUNCEMENT"
        case .material: return "MATERIAL"
        case .gradeReturned: return "GRADE"
        }
    }
}

private struct MissingWorkCard: View {
    let courseName: String
    let work: GCCourseWork
    let daysOverdue: Int
    let estimatedTime: String

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 4)
                .fill(urgencyColor)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 5) {
                Text(work.title)
                    .font(.subheadline.bold())
                    .lineLimit(2)

                HStack(spacing: 8) {
                    Text(courseName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)

                    HStack(spacing: 3) {
                        Image(systemName: "hourglass")
                            .font(.system(size: 9))
                        Text(estimatedTime)
                            .font(.caption.weight(.medium))
                    }
                    .foregroundStyle(.teal)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text("\(daysOverdue)d")
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(urgencyColor)
                Text("overdue")
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)

                if let points = work.maxPoints {
                    Text("\(Int(points)) pts")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(urgencyColor.opacity(0.15), lineWidth: 1)
                )
        )
        .contextMenu {
            if let link = work.alternateLink, let url = URL(string: link) {
                Link(destination: url) {
                    Label("Open in Classroom", systemImage: "safari")
                }
            }
        }
    }

    private var urgencyColor: Color {
        if daysOverdue >= 7 { return .red }
        if daysOverdue >= 3 { return .orange }
        return .yellow
    }
}
