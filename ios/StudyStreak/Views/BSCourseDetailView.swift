import SwiftUI

struct BSCourseDetailView: View {
    let enrollment: BSMyEnrollment
    let viewModel: BrightspaceViewModel

    @State private var selectedSection: CourseSection = .overview

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    private var orgId: Int { enrollment.orgUnit.id }

    enum CourseSection: String, CaseIterable {
        case overview = "Overview"
        case grades = "Grades"
        case assignments = "Assignments"
        case content = "Content"
        case discussions = "Discussions"
        case calendar = "Calendar"
        case news = "News"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                courseHeader
                sectionPicker
                    .padding(.horizontal)
                    .padding(.top, 12)

                sectionContent
                    .padding(.horizontal)
                    .padding(.top, 16)
                    .padding(.bottom, 32)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(enrollment.orgUnit.name)
        .navigationBarTitleDisplayMode(.inline)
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
                            }
                        }

                        Spacer()

                        quickStatsRow
                    }
                    .padding(16)
                }
            }
            .frame(height: 120)
        }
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
        default:
            return 0
        }
    }

    private func sectionIcon(_ section: CourseSection) -> String {
        switch section {
        case .overview: return "square.grid.2x2.fill"
        case .grades: return "chart.bar.fill"
        case .assignments: return "doc.text.fill"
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

            HStack(spacing: 3) {
                ForEach(Array(percentages.sorted().enumerated()), id: \.offset) { _, pct in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(pct >= 80 ? Color.green : pct >= 60 ? Color.orange : Color.red)
                        .frame(maxWidth: .infinity, maxHeight: max(CGFloat(pct) / 100 * 40, 4))
                }
            }
            .frame(height: 40, alignment: .bottom)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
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
        let grades = viewModel.gradesForCourse(orgId).filter { $0.pointsNumerator != nil }

        if grades.isEmpty {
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
                            Text("\(grades.count) graded items")
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            let highest = grades.compactMap(\.percentage).max()
                            let lowest = grades.compactMap(\.percentage).min()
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
                Text("Grade Trend")
                    .font(.subheadline.bold())
                Spacer()
                if let last = trendData.last {
                    Text("\(Int(last.percentage))%")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(gradeColor(last.percentage))
                }
            }

            GeometryReader { geo in
                let width = geo.size.width
                let height: CGFloat = 100
                let minPct = max((trendData.map(\.percentage).min() ?? 0) - 10, 0)
                let maxPct = min((trendData.map(\.percentage).max() ?? 100) + 10, 100)
                let range = max(maxPct - minPct, 1)

                ZStack(alignment: .bottom) {
                    HStack(spacing: 0) {
                        ForEach([0.25, 0.5, 0.75], id: \.self) { fraction in
                            Rectangle()
                                .fill(Color(.tertiarySystemGroupedBackground))
                                .frame(height: 1)
                                .frame(maxWidth: .infinity)
                                .offset(y: -height * fraction)
                        }
                    }

                    Path { path in
                        for (i, point) in trendData.enumerated() {
                            let x = trendData.count > 1 ? width * CGFloat(i) / CGFloat(trendData.count - 1) : width / 2
                            let y = height - height * CGFloat(point.percentage - minPct) / CGFloat(range)
                            if i == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                    }
                    .stroke(courseColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))

                    Path { path in
                        for (i, point) in trendData.enumerated() {
                            let x = trendData.count > 1 ? width * CGFloat(i) / CGFloat(trendData.count - 1) : width / 2
                            let y = height - height * CGFloat(point.percentage - minPct) / CGFloat(range)
                            if i == 0 {
                                path.move(to: CGPoint(x: x, y: y))
                            } else {
                                path.addLine(to: CGPoint(x: x, y: y))
                            }
                        }
                        if let lastIdx = trendData.indices.last {
                            let lastX = trendData.count > 1 ? width * CGFloat(lastIdx) / CGFloat(trendData.count - 1) : width / 2
                            path.addLine(to: CGPoint(x: lastX, y: height))
                            path.addLine(to: CGPoint(x: 0, y: height))
                            path.closeSubpath()
                        }
                    }
                    .fill(
                        LinearGradient(
                            colors: [courseColor.opacity(0.2), courseColor.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    ForEach(trendData) { point in
                        let x = trendData.count > 1 ? width * CGFloat(point.index) / CGFloat(trendData.count - 1) : width / 2
                        let y = height - height * CGFloat(point.percentage - minPct) / CGFloat(range)
                        Circle()
                            .fill(courseColor)
                            .frame(width: 6, height: 6)
                            .position(x: x, y: y)
                    }
                }
                .frame(height: height)
            }
            .frame(height: 100)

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

    // MARK: - Assignments

    @ViewBuilder
    private var assignmentsSection: some View {
        let all = viewModel.assignmentsForCourse(orgId)
        let upcoming = all.filter { ($0.dueAsDate ?? .distantFuture) > Date() }
            .sorted { ($0.dueAsDate ?? .distantFuture) < ($1.dueAsDate ?? .distantFuture) }
        let past = all.filter { guard let d = $0.dueAsDate else { return true }; return d <= Date() }

        if all.isEmpty {
            BSDetailEmptyState(icon: "doc.text", title: "No Assignments", subtitle: "Dropbox assignments will appear here.")
        } else {
            VStack(spacing: 14) {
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

    private func courseAssignmentRow(_ folder: BSDropboxFolder, isPast: Bool = false) -> some View {
        HStack(spacing: 12) {
            let urgency = assignmentUrgency(folder)
            RoundedRectangle(cornerRadius: 3)
                .fill(isPast ? Color.secondary.opacity(0.3) : urgencyColor(urgency))
                .frame(width: 4, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(folder.name)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(2)
                    .foregroundStyle(isPast ? .secondary : .primary)
                if let due = folder.formattedDueDate {
                    Label(due, systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(isPast ? Color.secondary : urgencyColor(urgency))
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
        let modules = viewModel.contentForCourse(orgId)

        if modules.isEmpty {
            BSDetailEmptyState(icon: "folder", title: "No Content", subtitle: "Course content modules will appear here.")
        } else {
            VStack(spacing: 10) {
                ForEach(modules) { module in
                    BSContentModuleCard(module: module, courseColor: courseColor)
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
                    BSDiscussionForumCard(forum: forum, courseColor: courseColor)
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
        let news = viewModel.newsForCourse(orgId)
            .sorted { lhsDate(for: $0) > lhsDate(for: $1) }

        if news.isEmpty {
            BSDetailEmptyState(icon: "megaphone", title: "No Announcements", subtitle: "Course news will appear here.")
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
                            HStack(spacing: 10) {
                                Image(systemName: topic.typeIcon)
                                    .font(.caption)
                                    .foregroundStyle(courseColor.opacity(0.7))
                                    .frame(width: 24)

                                VStack(alignment: .leading, spacing: 1) {
                                    Text(topic.title ?? "Topic")
                                        .font(.caption.weight(.medium))
                                        .lineLimit(2)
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
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)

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
}

private struct BSDiscussionForumCard: View {
    let forum: BSDiscussionForum
    let courseColor: Color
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
                        HStack(spacing: 10) {
                            Image(systemName: "text.bubble")
                                .font(.caption)
                                .foregroundStyle(courseColor.opacity(0.6))
                                .frame(width: 24)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(topic.name ?? "Topic")
                                    .font(.caption.weight(.medium))
                                    .lineLimit(2)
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
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)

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
