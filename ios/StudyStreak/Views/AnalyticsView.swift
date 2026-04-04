import SwiftUI

struct AnalyticsView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var selectedSubject: Subject?
    @State private var selectedTimeRange: TimeRange = .week
    @State private var appeared: Bool = false
    @State private var showingDetailReport: Bool = false

    enum TimeRange: String, CaseIterable {
        case week = "7 Days"
        case month = "30 Days"
        case quarter = "90 Days"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    timeRangePicker
                    performanceSummaryCard
                    studyPerformanceGraph
                    focusScoreTrendSection
                    weeklyReportCard
                    subjectDistributionSection
                    personalizedInsightsSection
                    productivityPatternsSection
                    streakGridSection
                    goalProgressSection
                }
                .padding(.horizontal)
                .padding(.bottom, 40)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Analytics")
            .onAppear {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                    appeared = true
                }
            }
        }
    }

    private var timeRangePicker: some View {
        HStack(spacing: 0) {
            ForEach(TimeRange.allCases, id: \.self) { range in
                Button {
                    withAnimation(.spring(duration: 0.35)) {
                        selectedTimeRange = range
                    }
                } label: {
                    Text(range.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedTimeRange == range ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selectedTimeRange == range ? Color.orange : Color.clear)
                        .clipShape(Capsule())
                }
                .sensoryFeedback(.selection, trigger: selectedTimeRange)
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    // MARK: - Performance Summary

    private var performanceSummaryCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 0) {
                PerformanceMetricCell(
                    icon: "flame.fill",
                    iconColor: .orange,
                    value: "\(viewModel.currentStreak)",
                    label: "Streak",
                    trend: viewModel.currentStreak > 3 ? "Hot" : nil,
                    trendPositive: true
                )

                Divider().frame(height: 50)

                PerformanceMetricCell(
                    icon: "clock.fill",
                    iconColor: .blue,
                    value: String(format: "%.1f", rangeStudyHours),
                    label: "Hours",
                    trend: hoursTrend,
                    trendPositive: hoursTrendPositive
                )

                Divider().frame(height: 50)

                PerformanceMetricCell(
                    icon: "checkmark.circle.fill",
                    iconColor: .green,
                    value: "\(rangeSessions)",
                    label: "Sessions",
                    trend: sessionsTrend,
                    trendPositive: sessionsTrendPositive
                )

                Divider().frame(height: 50)

                PerformanceMetricCell(
                    icon: "brain.head.profile.fill",
                    iconColor: .purple,
                    value: "\(viewModel.focusScore.totalScore)",
                    label: "Focus",
                    trend: nil,
                    trendPositive: true
                )
            }
        }
        .padding(.vertical, 18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: - Study Performance Graph

    private var studyPerformanceGraph: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Study Performance")
                        .font(.title3.bold())
                    Text(String(format: "%.0f min daily avg", averageDailyMinutes))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(String(format: "%.1fh", rangeStudyHours))
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(.orange)
                    Text("total")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            let data = dailyData
            let maxMin = max(data.map(\.minutes).max() ?? 1, 1)
            let goalLine = averageDailyGoalMinutes

            VStack(spacing: 0) {
                ZStack(alignment: .bottom) {
                    if goalLine > 0 {
                        GeometryReader { geo in
                            let goalY = max(min(CGFloat(goalLine / maxMin) * (geo.size.height - 20), geo.size.height - 4), 4)
                            Path { path in
                                path.move(to: CGPoint(x: 0, y: geo.size.height - goalY))
                                path.addLine(to: CGPoint(x: geo.size.width, y: geo.size.height - goalY))
                            }
                            .stroke(style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                            .foregroundStyle(.orange.opacity(0.4))

                            Text("Goal")
                                .font(.system(size: 8, weight: .semibold))
                                .foregroundStyle(.orange.opacity(0.6))
                                .position(x: geo.size.width - 16, y: geo.size.height - goalY - 8)
                        }
                    }

                    HStack(alignment: .bottom, spacing: barSpacing) {
                        ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                            let isToday = Calendar.current.isDateInToday(item.date)
                            let metGoal = item.minutes >= averageDailyGoalMinutes && averageDailyGoalMinutes > 0

                            VStack(spacing: 4) {
                                if selectedTimeRange == .week {
                                    Text(String(format: "%.0f", item.minutes))
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .foregroundStyle(isToday ? .orange : .secondary)
                                }

                                RoundedRectangle(cornerRadius: barCornerRadius)
                                    .fill(barFill(minutes: item.minutes, max: maxMin, isToday: isToday, metGoal: metGoal))
                                    .frame(height: max(CGFloat(item.minutes / maxMin) * 110, appeared ? 4 : 0))
                                    .animation(.spring(response: 0.6, dampingFraction: 0.75).delay(Double(data.firstIndex(where: { $0.date == item.date }) ?? 0) * 0.03), value: appeared)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(height: 130)

                if selectedTimeRange == .week {
                    HStack(spacing: barSpacing) {
                        ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                            let isToday = Calendar.current.isDateInToday(item.date)
                            Text(dayAbbreviation(item.date))
                                .font(.system(size: 10, weight: isToday ? .bold : .medium))
                                .foregroundStyle(isToday ? .orange : .secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.top, 6)
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var barSpacing: CGFloat {
        switch selectedTimeRange {
        case .week: return 8
        case .month: return 2
        case .quarter: return 1
        }
    }

    private var barCornerRadius: CGFloat {
        selectedTimeRange == .week ? 6 : 2
    }

    private func barFill(minutes: Double, max: Double, isToday: Bool, metGoal: Bool) -> LinearGradient {
        guard minutes > 0 else {
            return LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .bottom, endPoint: .top)
        }
        if isToday {
            return LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .bottom, endPoint: .top)
        }
        if metGoal {
            return LinearGradient(colors: [.green.opacity(0.6), .green.opacity(0.85)], startPoint: .bottom, endPoint: .top)
        }
        let intensity = minutes / max
        if intensity > 0.7 {
            return LinearGradient(colors: [.orange.opacity(0.6), .orange.opacity(0.9)], startPoint: .bottom, endPoint: .top)
        } else if intensity > 0.3 {
            return LinearGradient(colors: [.orange.opacity(0.4), .orange.opacity(0.65)], startPoint: .bottom, endPoint: .top)
        }
        return LinearGradient(colors: [.orange.opacity(0.25), .orange.opacity(0.4)], startPoint: .bottom, endPoint: .top)
    }

    // MARK: - Focus Score Trend

    private var focusScoreTrendSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Focus Score Trend")
                    .font(.title3.bold())
                Spacer()
                let grade = viewModel.focusScore.grade
                HStack(spacing: 4) {
                    Image(systemName: grade.iconName)
                        .font(.caption)
                    Text(grade.label)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(focusGradeColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(focusGradeColor.opacity(0.12))
                .clipShape(Capsule())
            }

            let trendData = focusScoreTrendData
            let maxScore = max(trendData.map(\.score).max() ?? 1, 1.0)

            GeometryReader { geo in
                let width = geo.size.width
                let height = geo.size.height
                let stepX = trendData.count > 1 ? width / CGFloat(trendData.count - 1) : width
                let points = trendData.enumerated().map { index, item in
                    CGPoint(
                        x: CGFloat(index) * stepX,
                        y: height - (CGFloat(item.score / maxScore) * (height - 20)) - 10
                    )
                }

                ZStack {
                    Path { path in
                        guard points.count > 1 else { return }
                        path.move(to: CGPoint(x: points[0].x, y: height))
                        path.addLine(to: points[0])
                        for i in 1..<points.count {
                            let control1 = CGPoint(x: (points[i-1].x + points[i].x) / 2, y: points[i-1].y)
                            let control2 = CGPoint(x: (points[i-1].x + points[i].x) / 2, y: points[i].y)
                            path.addCurve(to: points[i], control1: control1, control2: control2)
                        }
                        path.addLine(to: CGPoint(x: points.last?.x ?? 0, y: height))
                        path.closeSubpath()
                    }
                    .fill(
                        LinearGradient(
                            colors: [focusGradeColor.opacity(0.25), focusGradeColor.opacity(0.02)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                    Path { path in
                        guard points.count > 1 else { return }
                        path.move(to: points[0])
                        for i in 1..<points.count {
                            let control1 = CGPoint(x: (points[i-1].x + points[i].x) / 2, y: points[i-1].y)
                            let control2 = CGPoint(x: (points[i-1].x + points[i].x) / 2, y: points[i].y)
                            path.addCurve(to: points[i], control1: control1, control2: control2)
                        }
                    }
                    .stroke(focusGradeColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))

                    if let lastPoint = points.last {
                        Circle()
                            .fill(focusGradeColor)
                            .frame(width: 8, height: 8)
                            .shadow(color: focusGradeColor.opacity(0.5), radius: 4)
                            .position(lastPoint)
                    }
                }
            }
            .frame(height: 100)
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            HStack(spacing: 20) {
                FocusScorePill(
                    label: "Study",
                    value: Int(viewModel.focusScore.dailyStudyScore),
                    max: 40,
                    color: .orange
                )
                FocusScorePill(
                    label: "Consistency",
                    value: Int(viewModel.focusScore.consistencyScore),
                    max: 35,
                    color: .blue
                )
                FocusScorePill(
                    label: "Breaks",
                    value: Int(viewModel.focusScore.breakDisciplineScore),
                    max: 25,
                    color: .green
                )
            }
        }
    }

    private var focusScoreTrendData: [(label: String, score: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = rangeDays
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"

        return stride(from: days - 1, through: 0, by: -max(days / 10, 1)).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let minutes = viewModel.minutesForDate(date)
            let totalGoal = max(viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes }, 1)
            let minuteScore = min(minutes / Double(totalGoal), 1.0) * 40
            let streakBonus = Double(min(viewModel.currentStreak, 30)) / 30.0 * 35
            let breakBonus = minutes > 25 ? 15.0 : 0
            let dayScore = min(minuteScore + streakBonus + breakBonus, 100)
            return (label: formatter.string(from: date), score: dayScore)
        }
    }

    // MARK: - Weekly Report Card

    private var weeklyReportCard: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(reportTitle)
                        .font(.title3.bold())
                    Text(reportDateRange)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "doc.text.fill")
                    .font(.title3)
                    .foregroundStyle(.orange)
            }
            .padding(16)

            Divider().padding(.horizontal, 16)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 0) {
                ReportStatCell(label: "Total Study Time", value: String(format: "%.1fh", rangeStudyHours), icon: "clock.fill", color: .blue)
                ReportStatCell(label: "Sessions Completed", value: "\(rangeSessions)", icon: "checkmark.circle.fill", color: .green)
                ReportStatCell(label: "Avg Session", value: String(format: "%.0f min", rangeAverageSessionMinutes), icon: "timer", color: .purple)
                ReportStatCell(label: "Focus Rate", value: String(format: "%.0f%%", viewModel.focusPercentageWeekly), icon: "eye.fill", color: .orange)
                ReportStatCell(label: "Consistency", value: String(format: "%.0f%%", viewModel.consistencyPercentage), icon: "calendar.badge.checkmark", color: .teal)
                ReportStatCell(label: "Subjects Active", value: "\(rangeActiveSubjects)", icon: "books.vertical.fill", color: .indigo)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: - Subject Distribution

    private var subjectDistributionSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Subject Distribution")
                .font(.title3.bold())

            if viewModel.subjects.isEmpty {
                emptySubjectState
            } else {
                let subjectData = rangeSubjectData
                let totalMinutes = max(subjectData.reduce(0.0) { $0 + $1.minutes }, 1)

                VStack(spacing: 10) {
                    GeometryReader { geo in
                        HStack(spacing: 2) {
                            ForEach(Array(subjectData.enumerated()), id: \.offset) { _, item in
                                let ratio = item.minutes / totalMinutes
                                if ratio > 0 {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.fromName(item.subject.colorName))
                                        .frame(width: max(geo.size.width * ratio, 4))
                                }
                            }
                            if subjectData.allSatisfy({ $0.minutes == 0 }) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(.tertiarySystemFill))
                            }
                        }
                    }
                    .frame(height: 12)
                    .clipShape(.rect(cornerRadius: 6))
                    .padding(.horizontal, 16)
                    .padding(.top, 16)

                    VStack(spacing: 0) {
                        ForEach(Array(subjectData.enumerated()), id: \.offset) { index, item in
                            Button {
                                withAnimation(.spring(duration: 0.35)) {
                                    selectedSubject = selectedSubject?.id == item.subject.id ? nil : item.subject
                                }
                            } label: {
                                SubjectDistributionRow(
                                    subject: item.subject,
                                    minutes: item.minutes,
                                    percentage: item.minutes / totalMinutes * 100,
                                    trend: item.trend,
                                    isExpanded: selectedSubject?.id == item.subject.id,
                                    weeklyData: viewModel.weeklyHours(for: item.subject)
                                )
                            }
                            .buttonStyle(.plain)

                            if index < subjectData.count - 1 {
                                Divider().padding(.leading, 56)
                            }
                        }
                    }
                    .padding(.bottom, 8)
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    // MARK: - Personalized Insights

    private var personalizedInsightsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Personalized Insights")
                    .font(.title3.bold())
                Spacer()
                Image(systemName: "sparkles")
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse, isActive: appeared)
            }

            let insights = generateInsights()

            if insights.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 10) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.title)
                            .foregroundStyle(.tertiary)
                        Text("Study more to unlock insights")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 32)
                    Spacer()
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(insights.prefix(5).enumerated()), id: \.offset) { _, insight in
                        InsightCard(insight: insight)
                    }
                }
            }
        }
    }

    // MARK: - Productivity Patterns

    private var productivityPatternsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Productivity Patterns")
                .font(.title3.bold())

            HStack(spacing: 12) {
                PatternCard(
                    icon: "sun.max.fill",
                    title: "Best Day",
                    value: bestStudyDay,
                    color: .orange
                )
                PatternCard(
                    icon: "chart.bar.fill",
                    title: "Peak Time",
                    value: peakStudyTime,
                    color: .blue
                )
            }

            HStack(spacing: 12) {
                PatternCard(
                    icon: "timer",
                    title: "Avg Session",
                    value: String(format: "%.0f min", viewModel.averageSessionLengthMinutes),
                    color: .purple
                )
                PatternCard(
                    icon: "arrow.triangle.2.circlepath",
                    title: "Distractions",
                    value: String(format: "%.1f/session", viewModel.averageDistractionsPerSession),
                    color: .red
                )
            }
        }
    }

    // MARK: - Streak Grid

    private var streakGridSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Activity Calendar")
                    .font(.title3.bold())
                Spacer()
                NavigationLink {
                    StudyHeatmapView(viewModel: viewModel)
                } label: {
                    let consistency = viewModel.consistencyPercentage
                    HStack(spacing: 4) {
                        Circle()
                            .fill(consistency >= 70 ? .green : consistency >= 40 ? .orange : .red)
                            .frame(width: 6, height: 6)
                        Text(String(format: "%.0f%% active", consistency))
                            .font(.caption.weight(.medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                }
            }

            let data = viewModel.streakConsistencyData()
            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

            VStack(spacing: 8) {
                HStack(spacing: 4) {
                    ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { day in
                        Text(day)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.tertiary)
                            .frame(maxWidth: .infinity)
                    }
                }

                LazyVGrid(columns: columns, spacing: 4) {
                    ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                        let minutes = viewModel.minutesForDate(item.date)
                        RoundedRectangle(cornerRadius: 4)
                            .fill(activityColor(minutes: minutes, studied: item.studied))
                            .aspectRatio(1, contentMode: .fit)
                            .overlay {
                                if Calendar.current.isDateInToday(item.date) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .strokeBorder(Color.primary.opacity(0.3), lineWidth: 1.5)
                                }
                            }
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            HStack(spacing: 16) {
                StreakLegendItem(color: Color(.tertiarySystemFill), label: "None")
                StreakLegendItem(color: .orange.opacity(0.35), label: "< 30m")
                StreakLegendItem(color: .orange.opacity(0.6), label: "30-60m")
                StreakLegendItem(color: .orange, label: "60m+")
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: - Goal Progress

    private var goalProgressSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Weekly Goal Progress")
                .font(.title3.bold())

            VStack(spacing: 10) {
                ForEach(viewModel.subjects) { subject in
                    let weeklyMinutes = viewModel.totalHoursThisWeek(for: subject) * 60
                    let weeklyGoal = Double(subject.dailyGoalMinutes) * 7
                    let progress = weeklyGoal > 0 ? min(weeklyMinutes / weeklyGoal, 1.0) : 0

                    HStack(spacing: 12) {
                        Image(systemName: subject.iconName)
                            .font(.caption)
                            .foregroundStyle(Color.fromName(subject.colorName))
                            .frame(width: 30, height: 30)
                            .background(Color.fromName(subject.colorName).opacity(0.12))
                            .clipShape(.rect(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(subject.name)
                                    .font(.subheadline.weight(.medium))
                                Spacer()
                                Text(String(format: "%.0f/%.0f min", weeklyMinutes, weeklyGoal))
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.tertiarySystemFill))
                                    Capsule()
                                        .fill(
                                            progress >= 1.0
                                            ? LinearGradient(colors: [.green, .green.opacity(0.8)], startPoint: .leading, endPoint: .trailing)
                                            : LinearGradient(colors: [Color.fromName(subject.colorName), Color.fromName(subject.colorName).opacity(0.7)], startPoint: .leading, endPoint: .trailing)
                                        )
                                        .frame(width: geo.size.width * (appeared ? progress : 0))
                                        .animation(.spring(response: 0.8, dampingFraction: 0.75), value: appeared)
                                }
                            }
                            .frame(height: 6)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Computed Properties

    private var rangeDays: Int {
        switch selectedTimeRange {
        case .week: return 7
        case .month: return 30
        case .quarter: return 90
        }
    }

    private var rangeStudyHours: Double {
        hoursInLastDays(rangeDays)
    }

    private var rangeSessions: Int {
        sessionsInLastDays(rangeDays)
    }

    private var rangeAverageSessionMinutes: Double {
        let sessions = rangeSessions
        guard sessions > 0 else { return 0 }
        return (rangeStudyHours * 60) / Double(sessions)
    }

    private var rangeActiveSubjects: Int {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -rangeDays, to: calendar.startOfDay(for: Date())) ?? Date()
        let subjectIds = Set(viewModel.sessions.filter { $0.date >= cutoff }.map { $0.subjectId })
        return subjectIds.count
    }

    private var hoursTrend: String? {
        let days = rangeDays
        let current = hoursInLastDays(days)
        let previous = hoursInDayRange(from: days * 2, to: days)
        guard previous > 0 else { return current > 0 ? "+100%" : nil }
        let pct = ((current - previous) / previous) * 100
        return String(format: "%+.0f%%", pct)
    }

    private var hoursTrendPositive: Bool {
        let days = rangeDays
        return hoursInLastDays(days) >= hoursInDayRange(from: days * 2, to: days)
    }

    private var sessionsTrend: String? {
        let days = rangeDays
        let current = sessionsInLastDays(days)
        let previous = sessionsInDayRange(from: days * 2, to: days)
        guard previous > 0 else { return current > 0 ? "+\(current)" : nil }
        let diff = current - previous
        return diff != 0 ? "\(diff > 0 ? "+" : "")\(diff)" : nil
    }

    private var sessionsTrendPositive: Bool {
        let days = rangeDays
        return sessionsInLastDays(days) >= sessionsInDayRange(from: days * 2, to: days)
    }

    private var averageDailyMinutes: Double {
        let data = dailyData
        let totalMinutes = data.reduce(0.0) { $0 + $1.minutes }
        let activeDays = max(data.filter { $0.minutes > 0 }.count, 1)
        return totalMinutes / Double(activeDays)
    }

    private var averageDailyGoalMinutes: Double {
        Double(viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes })
    }

    private var dailyData: [(date: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<rangeDays).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (date: date, minutes: viewModel.minutesForDate(date))
        }
    }

    private var reportTitle: String {
        switch selectedTimeRange {
        case .week: return "Weekly Report"
        case .month: return "Monthly Report"
        case .quarter: return "Quarterly Report"
        }
    }

    private var reportDateRange: String {
        let calendar = Calendar.current
        let today = Date()
        let start = calendar.date(byAdding: .day, value: -rangeDays, to: today) ?? today
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "\(formatter.string(from: start)) – \(formatter.string(from: today))"
    }

    private var bestStudyDay: String {
        let data = dailyData
        guard let best = data.max(by: { $0.minutes < $1.minutes }), best.minutes > 0 else { return "—" }
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter.string(from: best.date)
    }

    private var peakStudyTime: String {
        guard viewModel.bestStudyTimeWindow != nil else {
            return "—"
        }
        return viewModel.bestStudyTimeFormatted
    }

    private var focusGradeColor: Color {
        switch viewModel.focusScore.grade {
        case .elite: return .orange
        case .strong: return .blue
        case .building: return .green
        case .developing: return .teal
        case .starting: return .secondary
        }
    }

    private var rangeSubjectData: [(subject: Subject, minutes: Double, trend: Double?)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let days = rangeDays
        let cutoff = calendar.date(byAdding: .day, value: -days, to: today) ?? today
        let prevCutoff = calendar.date(byAdding: .day, value: -days * 2, to: today) ?? today

        return viewModel.subjects.map { subject in
            let currentMinutes = viewModel.sessions
                .filter { $0.subjectId == subject.id && $0.date >= cutoff }
                .reduce(0.0) { $0 + $1.durationMinutes }
            let prevMinutes = viewModel.sessions
                .filter { $0.subjectId == subject.id && $0.date >= prevCutoff && $0.date < cutoff }
                .reduce(0.0) { $0 + $1.durationMinutes }

            let trend: Double? = prevMinutes > 0 ? ((currentMinutes - prevMinutes) / prevMinutes) * 100 : (currentMinutes > 0 ? 100 : nil)
            return (subject: subject, minutes: currentMinutes, trend: trend)
        }
        .sorted { $0.minutes > $1.minutes }
    }

    // MARK: - Helper Functions

    private func hoursInLastDays(_ days: Int) -> Double {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: Date())) ?? Date()
        return viewModel.sessions
            .filter { $0.date >= cutoff }
            .reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    private func sessionsInLastDays(_ days: Int) -> Int {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: Date())) ?? Date()
        return viewModel.sessions.filter { $0.date >= cutoff }.count
    }

    private func hoursInDayRange(from: Int, to: Int) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -from, to: today) ?? Date()
        let end = calendar.date(byAdding: .day, value: -to, to: today) ?? Date()
        return viewModel.sessions
            .filter { $0.date >= start && $0.date < end }
            .reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    private func sessionsInDayRange(from: Int, to: Int) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let start = calendar.date(byAdding: .day, value: -from, to: today) ?? Date()
        let end = calendar.date(byAdding: .day, value: -to, to: today) ?? Date()
        return viewModel.sessions.filter { $0.date >= start && $0.date < end }.count
    }

    private func dayAbbreviation(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(2))
    }

    private func activityColor(minutes: Double, studied: Bool) -> Color {
        guard studied else { return Color(.tertiarySystemFill) }
        if minutes >= 60 { return .orange }
        if minutes >= 30 { return .orange.opacity(0.6) }
        return .orange.opacity(0.35)
    }

    private var emptySubjectState: some View {
        VStack(spacing: 8) {
            Image(systemName: "chart.bar.xaxis")
                .font(.largeTitle)
                .foregroundStyle(.tertiary)
            Text("No subjects yet")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Insights Generator

    private func generateInsights() -> [AnalyticsInsight] {
        var insights: [AnalyticsInsight] = []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        if let improved = viewModel.mostImprovedSubject, let pct = viewModel.improvementPercentage(for: improved) {
            insights.append(AnalyticsInsight(
                icon: "arrow.up.right.circle.fill",
                iconColor: .green,
                title: "Rising Star",
                message: "\(improved.name) is up \(Int(pct))% from last period. Keep this momentum going!",
                category: .positive
            ))
        }

        if let weakest = viewModel.weakestSubject {
            let hours = viewModel.totalHoursThisWeek(for: weakest)
            if hours < 1 {
                insights.append(AnalyticsInsight(
                    icon: "exclamationmark.triangle.fill",
                    iconColor: .orange,
                    title: "Needs Attention",
                    message: "\(weakest.name) has only \(String(format: "%.1f", hours))h this week. Try scheduling a session.",
                    category: .warning
                ))
            }
        }

        let consistency = viewModel.consistencyPercentage
        if consistency >= 80 {
            insights.append(AnalyticsInsight(
                icon: "star.circle.fill",
                iconColor: .yellow,
                title: "Consistency Champion",
                message: "You studied \(Int(consistency))% of the last 30 days — outstanding discipline!",
                category: .positive
            ))
        } else if consistency >= 50 {
            insights.append(AnalyticsInsight(
                icon: "chart.line.uptrend.xyaxis",
                iconColor: .blue,
                title: "Building Momentum",
                message: "\(Int(consistency))% consistency — aim for 80%+ to maximize retention.",
                category: .tip
            ))
        } else if consistency > 0 {
            insights.append(AnalyticsInsight(
                icon: "arrow.up.heart.fill",
                iconColor: .teal,
                title: "Room to Grow",
                message: "Try studying every day, even for 10 minutes, to build the habit.",
                category: .tip
            ))
        }

        let avgSession = viewModel.averageSessionLengthMinutes
        if avgSession > 60 {
            insights.append(AnalyticsInsight(
                icon: "bolt.circle.fill",
                iconColor: .purple,
                title: "Deep Focus Sessions",
                message: "Your average session is \(Int(avgSession)) min — you're a deep work pro!",
                category: .positive
            ))
        } else if avgSession > 0 && avgSession < 15 {
            insights.append(AnalyticsInsight(
                icon: "timer",
                iconColor: .orange,
                title: "Extend Your Sessions",
                message: "Sessions average \(Int(avgSession)) min. Try 25-min Pomodoro blocks for better focus.",
                category: .tip
            ))
        }

        let streak = viewModel.currentStreak
        let hasSessionToday = viewModel.sessions.contains { calendar.isDate($0.date, inSameDayAs: today) }
        if streak > 0 && !hasSessionToday {
            insights.append(AnalyticsInsight(
                icon: "flame.fill",
                iconColor: .red,
                title: "Streak at Risk!",
                message: "Study today to keep your \(streak)-day streak alive!",
                category: .warning
            ))
        } else if streak >= 7 {
            insights.append(AnalyticsInsight(
                icon: "flame.fill",
                iconColor: .orange,
                title: "\(streak)-Day Streak!",
                message: "Incredible commitment — you've studied \(streak) days straight!",
                category: .positive
            ))
        }

        if let window = viewModel.bestStudyTimeWindow {
            insights.append(AnalyticsInsight(
                icon: viewModel.bestStudyTimeIcon,
                iconColor: .indigo,
                title: "Peak Focus: \(viewModel.bestStudyTimePeriod)",
                message: "You focus best around \(viewModel.bestStudyTimeFormatted), averaging \(String(format: "%.0f", window.avgMinutes)) min per session.",
                category: .tip
            ))
        }

        let distractionsPerSession = viewModel.averageDistractionsPerSession
        if distractionsPerSession > 3 {
            insights.append(AnalyticsInsight(
                icon: "eye.slash.fill",
                iconColor: .red,
                title: "Distraction Alert",
                message: "You average \(String(format: "%.1f", distractionsPerSession)) distractions per session. Try Deep Focus mode.",
                category: .warning
            ))
        } else if distractionsPerSession > 0 && distractionsPerSession <= 1 {
            insights.append(AnalyticsInsight(
                icon: "eye.fill",
                iconColor: .green,
                title: "Laser Focus",
                message: "Minimal distractions per session — your focus game is strong!",
                category: .positive
            ))
        }

        return insights
    }
}

// MARK: - Supporting Types

private struct AnalyticsInsight {
    let icon: String
    let iconColor: Color
    let title: String
    let message: String
    let category: Category

    enum Category {
        case positive, warning, tip
    }
}

// MARK: - Subviews

private struct PerformanceMetricCell: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String
    let trend: String?
    let trendPositive: Bool

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(iconColor)

            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)

            if let trend {
                Text(trend)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
                    .foregroundStyle(trendPositive ? .green : .red)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background((trendPositive ? Color.green : Color.red).opacity(0.1))
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ReportStatCell: View {
    let label: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 26, height: 26)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.subheadline.weight(.bold).monospacedDigit())
                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }
}

private struct FocusScorePill: View {
    let label: String
    let value: Int
    let max: Int
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: CGFloat(value) / CGFloat(max))
                    .stroke(color, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text("\(value)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
            }
            .frame(width: 40, height: 40)

            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct SubjectDistributionRow: View {
    let subject: Subject
    let minutes: Double
    let percentage: Double
    let trend: Double?
    let isExpanded: Bool
    let weeklyData: [(weekLabel: String, hours: Double)]

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: subject.iconName)
                    .font(.caption)
                    .foregroundStyle(Color.fromName(subject.colorName))
                    .frame(width: 32, height: 32)
                    .background(Color.fromName(subject.colorName).opacity(0.12))
                    .clipShape(.rect(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text(subject.name)
                        .font(.subheadline.weight(.semibold))
                    Text(String(format: "%.0f min · %.0f%%", minutes, percentage))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if let trend {
                    HStack(spacing: 2) {
                        Image(systemName: trend >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.system(size: 9, weight: .bold))
                        Text(String(format: "%.0f%%", abs(trend)))
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(trend >= 0 ? .green : .red)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background((trend >= 0 ? Color.green : Color.red).opacity(0.1))
                    .clipShape(Capsule())
                }

                Image(systemName: "chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if isExpanded {
                Divider().padding(.horizontal, 14)
                SubjectWeeklyChart(data: weeklyData, color: Color.fromName(subject.colorName))
                    .padding(14)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

private struct SubjectWeeklyChart: View {
    let data: [(weekLabel: String, hours: Double)]
    let color: Color

    var body: some View {
        let maxHours = max(data.map(\.hours).max() ?? 1, 0.5)

        HStack(alignment: .bottom, spacing: 10) {
            ForEach(Array(data.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 6) {
                    Text(String(format: "%.1f", item.hours))
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)

                    RoundedRectangle(cornerRadius: 5)
                        .fill(
                            item.hours > 0
                            ? LinearGradient(colors: [color.opacity(0.5), color], startPoint: .bottom, endPoint: .top)
                            : LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .bottom, endPoint: .top)
                        )
                        .frame(height: max(CGFloat(item.hours / maxHours) * 70, 6))

                    Text(item.weekLabel)
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 110)
    }
}

private struct InsightCard: View {
    let insight: AnalyticsInsight

    private var bgColor: Color {
        switch insight.category {
        case .positive: return .green
        case .warning: return .orange
        case .tip: return .blue
        }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: insight.icon)
                .font(.title3)
                .foregroundStyle(insight.iconColor)
                .frame(width: 36, height: 36)
                .background(insight.iconColor.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(insight.title)
                    .font(.subheadline.weight(.bold))
                Text(insight.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct PatternCard: View {
    let icon: String
    let title: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(color.opacity(0.12))
                .clipShape(.rect(cornerRadius: 9))

            Text(value)
                .font(.headline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct StreakLegendItem: View {
    let color: Color
    let label: String

    var body: some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 3)
                .fill(color)
                .frame(width: 12, height: 12)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}
