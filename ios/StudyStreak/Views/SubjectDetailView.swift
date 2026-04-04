import SwiftUI

struct SubjectDetailView: View {
    let subjectId: UUID
    @Bindable var viewModel: StudyViewModel
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var brightspaceViewModel = BrightspaceViewModel()
    @State private var showEditSheet: Bool = false
    @State private var showLinkSheet: Bool = false
    @State private var showBSLinkSheet: Bool = false
    @Environment(\.dismiss) private var dismiss

    private var subject: Subject {
        viewModel.subject(for: subjectId) ?? Subject(name: "Unknown", iconName: "book.fill", colorName: "blue")
    }
    private var color: Color { Color.fromName(subject.colorName) }

    init(subject: Subject, viewModel: StudyViewModel) {
        self.subjectId = subject.id
        self.viewModel = viewModel
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroCard
                lmsLinkCards
                if subject.isLinkedToClassroom {
                    classroomDataSection
                }
                if subject.isLinkedToBrightspace {
                    brightspaceDataSection
                }
                quickInfoRow
                statsGrid
                goalProgressCard
                weeklyChart
                monthlyMiniChart
                insightsCard
                recentSessionsList
                notesCard
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(subject.name)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                HStack(spacing: 12) {
                    Button {
                        withAnimation(.snappy) { viewModel.toggleFavorite(subject) }
                    } label: {
                        Image(systemName: subject.isFavorite ? "heart.fill" : "heart")
                            .foregroundStyle(subject.isFavorite ? .pink : .secondary)
                    }
                    Button {
                        showEditSheet = true
                    } label: {
                        Image(systemName: "pencil.circle.fill")
                            .font(.title3)
                    }
                }
            }
        }
        .sheet(isPresented: $showEditSheet) {
            EditSubjectSheet(viewModel: viewModel, subject: subject)
        }
        .sheet(isPresented: $showLinkSheet) {
            LinkClassroomCourseSheet(subject: subject, viewModel: viewModel, classroomViewModel: classroomViewModel)
        }
        .sheet(isPresented: $showBSLinkSheet) {
            LinkBrightspaceCourseSheet(subject: subject, viewModel: viewModel, brightspaceViewModel: brightspaceViewModel)
        }
        .task {
            if subject.isLinkedToClassroom && classroomViewModel.isSignedIn {
                await classroomViewModel.refreshIfNeeded()
            }
            if subject.isLinkedToBrightspace && brightspaceViewModel.isSignedIn {
                await brightspaceViewModel.refreshIfNeeded()
            }
        }
    }

    private var heroCard: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [color.opacity(0.3), color.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 88, height: 88)

                Image(systemName: subject.iconName)
                    .font(.system(size: 36))
                    .foregroundStyle(color)
                    .symbolEffect(.pulse, options: .repeating.speed(0.3))
            }

            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Text(subject.difficulty.label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.fromName(subject.difficulty.color))
                        .clipShape(Capsule())

                    if subject.isArchived {
                        Text("Archived")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(.gray)
                            .clipShape(Capsule())
                    }

                    if !subject.targetGrade.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "graduationcap.fill")
                                .font(.system(size: 8))
                            Text("Target: \(subject.targetGrade)")
                        }
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(color)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(color.opacity(0.12))
                        .clipShape(Capsule())
                    }
                }

                Text("Goal: \(subject.dailyGoalMinutes) min/day · \(subject.weeklyGoalDays) days/week")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !subject.tags.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(subject.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(color)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(color.opacity(0.08))
                                .clipShape(Capsule())
                        }
                    }
                }

                Text("Added \(subject.createdAt.formatted(date: .abbreviated, time: .omitted))")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    @ViewBuilder
    private var lmsLinkCards: some View {
        VStack(spacing: 8) {
            if subject.isLinkedToClassroom {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.green.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: "graduationcap.fill")
                            .font(.body)
                            .foregroundStyle(.green)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Google Classroom")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                        Text(subject.googleClassroomCourseName ?? "Linked Course")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        showLinkSheet = true
                    } label: {
                        Text("Manage")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.green.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.green.opacity(0.2), lineWidth: 1)
                        )
                )
            } else if !subject.isLinkedToBrightspace {
                Button {
                    showLinkSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "graduationcap.fill")
                            .font(.subheadline)
                            .foregroundStyle(.blue)
                        Text("Link to Google Classroom")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }
            }

            if subject.isLinkedToBrightspace {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.orange.opacity(0.12))
                            .frame(width: 40, height: 40)
                        Image(systemName: "building.columns.fill")
                            .font(.body)
                            .foregroundStyle(.orange)
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        Text("Brightspace")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                        Text(subject.brightspaceCourseName ?? "Linked Course")
                            .font(.subheadline.weight(.medium))
                            .lineLimit(1)
                    }

                    Spacer()

                    Button {
                        showBSLinkSheet = true
                    } label: {
                        Text("Manage")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16)
                        .fill(Color(.secondarySystemGroupedBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .strokeBorder(Color.orange.opacity(0.2), lineWidth: 1)
                        )
                )
            } else if !subject.isLinkedToClassroom {
                Button {
                    showBSLinkSheet = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "building.columns.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                        Text("Link to Brightspace")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption.bold())
                            .foregroundStyle(.tertiary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }
            }
        }
    }

    private var quickInfoRow: some View {
        Group {
            if !subject.teacherName.isEmpty || !subject.roomNumber.isEmpty {
                HStack(spacing: 16) {
                    if !subject.teacherName.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "person.fill")
                                .font(.caption2)
                                .foregroundStyle(color)
                            Text(subject.teacherName)
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }

                    if !subject.roomNumber.isEmpty {
                        HStack(spacing: 6) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.caption2)
                                .foregroundStyle(color)
                            Text("Room \(subject.roomNumber)")
                                .font(.caption)
                                .foregroundStyle(.primary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }

                    Spacer()
                }
            }
        }
    }

    private var statsGrid: some View {
        let totalHours = viewModel.totalStudyHours(for: subject)
        let totalSessionCount = viewModel.totalSessions(for: subject)
        let avgSession = viewModel.averageSessionLength(for: subject)
        let subjectStreak = viewModel.streak(for: subject)
        let weekHours = viewModel.totalHoursThisWeek(for: subject)
        let goalRate = viewModel.goalCompletionRate(for: subject)

        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            DetailStatCard(icon: "clock.fill", value: String(format: "%.1fh", totalHours), label: "Total", color: .blue)
            DetailStatCard(icon: "checkmark.circle.fill", value: "\(totalSessionCount)", label: "Sessions", color: .green)
            DetailStatCard(icon: "flame.fill", value: "\(subjectStreak)", label: "Streak", color: .orange)
            DetailStatCard(icon: "hourglass", value: String(format: "%.0fm", avgSession), label: "Avg Session", color: .purple)
            DetailStatCard(icon: "calendar", value: String(format: "%.1fh", weekHours), label: "This Week", color: .teal)
            DetailStatCard(icon: "target", value: "\(Int(goalRate * 100))%", label: "Goal Rate", color: .red)
        }
    }

    private var weeklyChart: some View {
        let data = viewModel.weeklyStudyData(for: subject)
        let maxMinutes = max(data.map(\.minutes).max() ?? 1, 1)
        let goalLine = Double(subject.dailyGoalMinutes)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This Week")
                    .font(.headline)
                Spacer()
                let daysStudied = viewModel.daysStudiedThisWeek(for: subject)
                Text("\(daysStudied)/\(subject.weeklyGoalDays) days")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(daysStudied >= subject.weeklyGoalDays ? .green : .secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
            }

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(data, id: \.date) { item in
                    let isToday = Calendar.current.isDateInToday(item.date)
                    let meetsGoal = item.minutes >= goalLine

                    VStack(spacing: 6) {
                        Text(item.minutes > 0 ? String(format: "%.0f", item.minutes) : "")
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(isToday ? color : .secondary)

                        ZStack(alignment: .bottom) {
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color(.tertiarySystemFill))
                                .frame(height: max(CGFloat(goalLine / maxMinutes) * 100, 6))

                            RoundedRectangle(cornerRadius: 6)
                                .fill(
                                    item.minutes > 0
                                    ? LinearGradient(
                                        colors: meetsGoal
                                        ? [color, color.opacity(0.7)]
                                        : [color.opacity(0.5), color.opacity(0.3)],
                                        startPoint: .bottom, endPoint: .top
                                    )
                                    : LinearGradient(colors: [Color(.quaternarySystemFill)], startPoint: .bottom, endPoint: .top)
                                )
                                .frame(height: max(CGFloat(item.minutes / maxMinutes) * 100, item.minutes > 0 ? 6 : 0))
                        }
                        .frame(height: max(CGFloat(max(goalLine, maxMinutes) / maxMinutes) * 100, 30))

                        Text(dayAbbrev(item.date))
                            .font(.caption2)
                            .foregroundStyle(isToday ? color : .secondary)
                            .fontWeight(isToday ? .bold : .regular)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 150)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private var monthlyMiniChart: some View {
        let data = viewModel.monthlyStudyData(for: subject, days: 30)
        let maxMinutes = max(data.map(\.minutes).max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Last 30 Days")
                    .font(.headline)
                Spacer()
                let activeDays = data.filter { $0.minutes > 0 }.count
                Text("\(activeDays) active days")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 1.5) {
                ForEach(data, id: \.date) { item in
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(item.minutes > 0 ? color.opacity(0.3 + 0.7 * (item.minutes / maxMinutes)) : Color(.quaternarySystemFill))
                        .frame(height: max(item.minutes > 0 ? CGFloat(item.minutes / maxMinutes) * 50 : 3, 3))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 55)

            if let improvement = viewModel.improvementPercentage(for: subject) {
                HStack(spacing: 4) {
                    Image(systemName: improvement >= 0 ? "arrow.up.right" : "arrow.down.right")
                        .font(.caption2)
                    Text(improvement >= 0 ? "+\(Int(improvement))% vs last week" : "\(Int(improvement))% vs last week")
                        .font(.caption)
                }
                .foregroundStyle(improvement >= 0 ? .green : .red)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private var insightsCard: some View {
        let bestDay = viewModel.bestStudyDay(for: subject)
        let daysSince = viewModel.daysSinceLastStudied(for: subject)

        return VStack(alignment: .leading, spacing: 14) {
            Text("Insights")
                .font(.headline)

            VStack(spacing: 10) {
                if let best = bestDay {
                    InsightRow(
                        icon: "calendar.badge.clock",
                        color: .blue,
                        title: "Best Day",
                        detail: "\(best.day) — \(Int(best.minutes)) min total"
                    )
                }

                if let days = daysSince {
                    InsightRow(
                        icon: days == 0 ? "checkmark.circle.fill" : "clock.badge.exclamationmark",
                        color: days == 0 ? .green : (days >= 3 ? .red : .orange),
                        title: days == 0 ? "Studied Today" : "Last Studied",
                        detail: days == 0 ? "Keep it up!" : (days == 1 ? "Yesterday" : "\(days) days ago")
                    )
                }

                let weeklyHours = viewModel.weeklyHours(for: subject)
                if weeklyHours.count >= 2 {
                    let current = weeklyHours.last?.hours ?? 0
                    let previous = weeklyHours.dropLast().last?.hours ?? 0
                    if current > 0 || previous > 0 {
                        InsightRow(
                            icon: "chart.line.uptrend.xyaxis",
                            color: .purple,
                            title: "Weekly Trend",
                            detail: String(format: "%.1fh this week vs %.1fh last week", current, previous)
                        )
                    }
                }

                let goalRate = viewModel.goalCompletionRate(for: subject)
                InsightRow(
                    icon: goalRate >= 0.7 ? "star.fill" : "arrow.up.heart",
                    color: goalRate >= 0.7 ? .yellow : .mint,
                    title: goalRate >= 0.7 ? "Great Consistency" : "Room to Grow",
                    detail: "You hit your daily goal \(Int(goalRate * 100))% of studied days"
                )
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private var goalProgressCard: some View {
        let progress = viewModel.todayProgress(for: subject)
        let todayMin = Int(viewModel.todayMinutes(for: subject))

        return VStack(spacing: 14) {
            HStack {
                Text("Today's Progress")
                    .font(.headline)
                Spacer()
                if progress >= 1.0 {
                    Label("Complete", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.green)
                }
            }

            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemFill), lineWidth: 8)
                        .frame(width: 80, height: 80)

                    Circle()
                        .trim(from: 0, to: min(progress, 1.0))
                        .stroke(color.gradient, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .frame(width: 80, height: 80)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.6), value: progress)

                    VStack(spacing: 0) {
                        Text("\(Int(progress * 100))")
                            .font(.system(size: 22, weight: .bold, design: .rounded))
                        Text("%")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    GoalDetailRow(icon: "clock.fill", label: "Studied", value: "\(todayMin) min", color: .blue)
                    GoalDetailRow(icon: "target", label: "Goal", value: "\(subject.dailyGoalMinutes) min", color: .orange)
                    GoalDetailRow(icon: "arrow.down.to.line", label: "Remaining", value: "\(max(subject.dailyGoalMinutes - todayMin, 0)) min", color: progress >= 1.0 ? .green : .red)
                }

                Spacer()
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private var recentSessionsList: some View {
        let recent = viewModel.recentSessions(for: subject, limit: 7)

        return VStack(alignment: .leading, spacing: 12) {
            Text("Recent Sessions")
                .font(.headline)

            if recent.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "clock.badge.questionmark")
                            .font(.title2)
                            .foregroundStyle(.tertiary)
                        Text("No sessions yet")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Start a study session to see your history")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 24)
                    Spacer()
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(recent.enumerated()), id: \.element.id) { index, session in
                        if index > 0 {
                            Divider().padding(.leading, 48)
                        }
                        HStack(spacing: 12) {
                            Image(systemName: "timer")
                                .font(.caption)
                                .foregroundStyle(color)
                                .frame(width: 32, height: 32)
                                .background(color.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(Int(session.durationMinutes)) minutes")
                                    .font(.subheadline.weight(.medium))
                                Text(session.date, style: .relative)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }

                            Spacer()

                            let meetsGoal = session.durationMinutes >= Double(subject.dailyGoalMinutes)
                            if meetsGoal {
                                Image(systemName: "star.fill")
                                    .font(.caption)
                                    .foregroundStyle(.yellow)
                            }

                            Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    private var notesCard: some View {
        Group {
            if !subject.notes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "note.text")
                            .foregroundStyle(color)
                        Text("Notes")
                            .font(.headline)
                    }

                    Text(subject.notes)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    @ViewBuilder
    private var classroomDataSection: some View {
        if let courseId = subject.googleClassroomCourseId {
            let upcoming = classroomViewModel.upcomingWorkForCourse(courseId)
            let gradeAvg = classroomViewModel.courseGradeAverage(for: courseId)
            let recentAnnouncements = classroomViewModel.announcementsForLinkedSubject(courseId: courseId)

            VStack(spacing: 12) {
                if gradeAvg != nil || !upcoming.isEmpty {
                    HStack(spacing: 12) {
                        if let avg = gradeAvg {
                            classroomMiniStat(
                                icon: "chart.bar.fill",
                                value: "\(Int(avg))%",
                                label: "Grade",
                                color: avg >= 80 ? .green : avg >= 60 ? .orange : .red
                            )
                        }

                        classroomMiniStat(
                            icon: "doc.text.fill",
                            value: "\(classroomViewModel.courseWorkForLinkedSubject(courseId: courseId).count)",
                            label: "Assignments",
                            color: .blue
                        )

                        classroomMiniStat(
                            icon: "clock.badge.exclamationmark",
                            value: "\(upcoming.count)",
                            label: "Upcoming",
                            color: upcoming.isEmpty ? .green : .orange
                        )
                    }
                }

                if !upcoming.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("Next Due")
                                .font(.subheadline.bold())
                            Spacer()
                            if upcoming.count > 3 {
                                Text("\(upcoming.count) total")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        ForEach(upcoming.prefix(3), id: \.id) { work in
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(dueDateColorForWork(work))
                                    .frame(width: 3)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(work.title)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)
                                    if let due = work.formattedDueDate {
                                        HStack(spacing: 4) {
                                            Image(systemName: "calendar")
                                                .font(.system(size: 9))
                                            Text(due)
                                                .font(.caption)
                                        }
                                        .foregroundStyle(dueDateColorForWork(work))
                                    }
                                }

                                Spacer()

                                if let pts = work.maxPoints {
                                    Text("\(Int(pts)) pts")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color(.quaternarySystemFill))
                                        .clipShape(Capsule())
                                }
                            }
                            .padding(.vertical, 6)
                            .contextMenu {
                                if let link = work.alternateLink, let url = URL(string: link) {
                                    Link(destination: url) {
                                        Label("Open in Classroom", systemImage: "safari")
                                    }
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }

                if !recentAnnouncements.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "megaphone.fill")
                                .font(.caption)
                                .foregroundStyle(.purple)
                            Text("Latest Announcement")
                                .font(.subheadline.bold())
                            Spacer()
                        }

                        if let latest = recentAnnouncements.first {
                            Text(latest.text)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)

                            if let date = latest.formattedDate {
                                Text(date)
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }
            }
        }
    }

    @ViewBuilder
    private var brightspaceDataSection: some View {
        if let courseId = subject.brightspaceCourseId, let orgId = Int(courseId) {
            let upcoming = brightspaceViewModel.upcomingAssignmentsForCourse(orgId)
            let gradeAvg = brightspaceViewModel.courseGradeAverage(for: orgId)
            let grades = brightspaceViewModel.gradesForCourse(orgId)
            let news = brightspaceViewModel.newsForCourse(orgId)

            VStack(spacing: 12) {
                if gradeAvg != nil || !upcoming.isEmpty {
                    HStack(spacing: 12) {
                        if let avg = gradeAvg {
                            classroomMiniStat(
                                icon: "chart.bar.fill",
                                value: "\(Int(avg))%",
                                label: "Grade",
                                color: avg >= 80 ? .green : avg >= 60 ? .orange : .red
                            )
                        }

                        classroomMiniStat(
                            icon: "doc.text.fill",
                            value: "\(brightspaceViewModel.assignmentsForCourse(orgId).count)",
                            label: "Assignments",
                            color: .blue
                        )

                        classroomMiniStat(
                            icon: "clock.badge.exclamationmark",
                            value: "\(upcoming.count)",
                            label: "Upcoming",
                            color: upcoming.isEmpty ? .green : .orange
                        )
                    }
                }

                if !upcoming.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: "clock.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("Next Due")
                                .font(.subheadline.bold())
                            Spacer()
                            if upcoming.count > 3 {
                                Text("\(upcoming.count) total")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        ForEach(upcoming.prefix(3)) { folder in
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(bsDueDateColor(folder))
                                    .frame(width: 3)

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(folder.name)
                                        .font(.subheadline.weight(.medium))
                                        .lineLimit(1)
                                    if let due = folder.formattedDueDate {
                                        HStack(spacing: 4) {
                                            Image(systemName: "calendar")
                                                .font(.system(size: 9))
                                            Text(due)
                                                .font(.caption)
                                        }
                                        .foregroundStyle(bsDueDateColor(folder))
                                    }
                                }

                                Spacer()
                            }
                            .padding(.vertical, 6)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }

                if !grades.filter({ $0.pointsNumerator != nil }).isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "chart.bar.fill")
                                .font(.caption)
                                .foregroundStyle(.green)
                            Text("Recent Grades")
                                .font(.subheadline.bold())
                            Spacer()
                        }

                        ForEach(grades.filter({ $0.pointsNumerator != nil }).prefix(3)) { grade in
                            HStack {
                                Text(grade.gradeObjectName ?? "Grade")
                                    .font(.caption)
                                    .lineLimit(1)
                                Spacer()
                                if let num = grade.pointsNumerator, let den = grade.pointsDenominator {
                                    Text("\(Int(num))/\(Int(den))")
                                        .font(.caption.weight(.semibold))
                                        .monospacedDigit()
                                }
                                if let pct = grade.percentage {
                                    Text("\(Int(pct))%")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(pct >= 80 ? .green : pct >= 60 ? .orange : .red)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }

                if let latest = news.first {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "megaphone.fill")
                                .font(.caption)
                                .foregroundStyle(.purple)
                            Text("Latest Announcement")
                                .font(.subheadline.bold())
                            Spacer()
                        }

                        if let title = latest.title, !title.isEmpty {
                            Text(title)
                                .font(.caption.weight(.medium))
                                .lineLimit(2)
                        }

                        if let body = latest.body?.text, !body.isEmpty {
                            Text(body)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(3)
                        }

                        if let date = latest.formattedDate {
                            Text(date)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }
            }
        }
    }

    private func bsDueDateColor(_ folder: BSDropboxFolder) -> Color {
        guard let due = folder.dueAsDate else { return .secondary }
        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: due).day ?? 0
        if daysUntil <= 1 { return .red }
        if daysUntil <= 3 { return .orange }
        return .green
    }

    private func classroomMiniStat(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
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
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func dueDateColorForWork(_ work: GCCourseWork) -> Color {
        guard let due = work.dueAsDate else { return .secondary }
        let daysUntil = Calendar.current.dateComponents([.day], from: Date(), to: due).day ?? 0
        if daysUntil <= 1 { return .red }
        if daysUntil <= 3 { return .orange }
        return .green
    }

    private func dayAbbrev(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(2))
    }
}

private struct DetailStatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)

            Text(value)
                .font(.system(.title3, design: .rounded).bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct GoalDetailRow: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 18)
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
    }
}

private struct InsightRow: View {
    let icon: String
    let color: Color
    let title: String
    let detail: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
                .frame(width: 28, height: 28)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
    }
}
