import SwiftUI

struct StudyHeatmapView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var selectedDay: StudyViewModel.HeatmapDay?
    @State private var appeared: Bool = false
    @State private var selectedMonths: Int = 6

    private let calendar = Calendar.current

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                streakStatsHeader
                monthSelector
                heatmapGrid
                if let day = selectedDay {
                    dayDetailCard(day)
                        .transition(.asymmetric(
                            insertion: .scale(scale: 0.95).combined(with: .opacity),
                            removal: .opacity
                        ))
                }
                streakTimelineSection
                monthlyBreakdownSection
            }
            .padding(.horizontal)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Study Heatmap")
        .navigationBarTitleDisplayMode(.large)
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.8)) {
                appeared = true
            }
        }
    }

    // MARK: - Streak Stats Header

    private var streakStatsHeader: some View {
        HStack(spacing: 0) {
            StatPill(
                icon: "flame.fill",
                value: "\(viewModel.currentStreak)",
                label: "Current",
                color: .orange,
                appeared: appeared
            )

            StatDivider()

            StatPill(
                icon: "trophy.fill",
                value: "\(viewModel.longestStreakEver().length)",
                label: "Longest",
                color: .yellow,
                appeared: appeared
            )

            StatDivider()

            StatPill(
                icon: "calendar.badge.checkmark",
                value: "\(viewModel.totalStudyDays)",
                label: "Studied",
                color: .green,
                appeared: appeared
            )

            StatDivider()

            StatPill(
                icon: "calendar.badge.minus",
                value: "\(viewModel.totalMissedDays)",
                label: "Missed",
                color: .red,
                appeared: appeared
            )
        }
        .padding(.vertical, 18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    // MARK: - Month Selector

    private var monthSelector: some View {
        HStack(spacing: 0) {
            ForEach([3, 6, 12], id: \.self) { months in
                Button {
                    withAnimation(.spring(duration: 0.35)) {
                        selectedMonths = months
                        selectedDay = nil
                    }
                } label: {
                    Text("\(months)M")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(selectedMonths == months ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selectedMonths == months ? Color.orange : Color.clear)
                        .clipShape(Capsule())
                }
                .sensoryFeedback(.selection, trigger: selectedMonths)
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    // MARK: - Heatmap Grid

    private var heatmapGrid: some View {
        let days = viewModel.heatmapData(months: selectedMonths)
        let weeks = groupIntoWeeks(days)
        let monthLabels = extractMonthLabels(from: weeks)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Activity")
                    .font(.title3.bold())
                Spacer()
                let consistency = consistencyForRange(days)
                HStack(spacing: 5) {
                    Circle()
                        .fill(consistency >= 70 ? .green : consistency >= 40 ? .orange : .red)
                        .frame(width: 7, height: 7)
                    Text(String(format: "%.0f%% active", consistency))
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 2) {
                        monthLabelRow(monthLabels, weekCount: weeks.count)

                        HStack(alignment: .top, spacing: 3) {
                            VStack(alignment: .trailing, spacing: 0) {
                                ForEach(["", "M", "", "W", "", "F", ""], id: \.self) { label in
                                    Text(label)
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(.tertiary)
                                        .frame(height: 14)
                                }
                            }
                            .frame(width: 16)

                            HStack(spacing: 3) {
                                ForEach(Array(weeks.enumerated()), id: \.offset) { weekIdx, week in
                                    VStack(spacing: 3) {
                                        ForEach(Array(week.enumerated()), id: \.offset) { _, day in
                                            if let day {
                                                heatmapCell(day, weekIdx: weekIdx)
                                            } else {
                                                Color.clear.frame(width: 14, height: 14)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 16)

                HStack(spacing: 5) {
                    Spacer()
                    Text("Less")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                    ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { level in
                        RoundedRectangle(cornerRadius: 2.5)
                            .fill(level > 0 ? Color.orange.opacity(level) : Color(.quaternarySystemFill))
                            .frame(width: 12, height: 12)
                    }
                    Text("More")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
            }
            .padding(.top, 12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private func heatmapCell(_ day: StudyViewModel.HeatmapDay, weekIdx: Int) -> some View {
        let isToday = calendar.isDateInToday(day.date)
        let intensity = heatmapIntensity(minutes: day.minutes)
        let isSelected = selectedDay?.date == day.date

        return Button {
            withAnimation(.spring(duration: 0.3)) {
                selectedDay = selectedDay?.date == day.date ? nil : day
            }
        } label: {
            RoundedRectangle(cornerRadius: 3)
                .fill(intensity > 0 ? Color.orange.opacity(intensity) : Color(.quaternarySystemFill))
                .frame(width: 14, height: 14)
                .overlay {
                    if isToday {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(.orange, lineWidth: 1.5)
                    }
                    if isSelected {
                        RoundedRectangle(cornerRadius: 3)
                            .strokeBorder(.primary, lineWidth: 2)
                    }
                }
                .scaleEffect(appeared ? 1 : 0.3)
                .opacity(appeared ? 1 : 0)
                .animation(
                    .spring(response: 0.4, dampingFraction: 0.7)
                    .delay(Double(weekIdx) * 0.008),
                    value: appeared
                )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selectedDay?.date)
    }

    // MARK: - Day Detail Card

    private func dayDetailCard(_ day: StudyViewModel.HeatmapDay) -> some View {
        let daySessions = viewModel.sessionsForDate(day.date)
        let isToday = calendar.isDateInToday(day.date)
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"

        return VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(day.studied ? .green : .red.opacity(0.7))
                            .frame(width: 8, height: 8)
                        Text(isToday ? "Today" : formatter.string(from: day.date))
                            .font(.headline)
                    }
                    Text(day.studied ? "You studied this day" : "No study sessions")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        selectedDay = nil
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                }
            }

            if day.studied {
                Divider()

                HStack(spacing: 0) {
                    DayStatItem(
                        icon: "clock.fill",
                        value: String(format: "%.0f min", day.minutes),
                        color: .blue
                    )
                    DayStatItem(
                        icon: "number",
                        value: "\(day.sessionCount) sessions",
                        color: .purple
                    )
                    DayStatItem(
                        icon: "book.fill",
                        value: "\(Set(daySessions.map(\.subjectId)).count) subjects",
                        color: .green
                    )
                }

                if !daySessions.isEmpty {
                    Divider()
                    VStack(spacing: 6) {
                        ForEach(daySessions.prefix(5)) { session in
                            HStack(spacing: 10) {
                                if let subject = viewModel.subject(for: session.subjectId) {
                                    Image(systemName: subject.iconName)
                                        .font(.system(size: 10))
                                        .foregroundStyle(Color.fromName(subject.colorName))
                                        .frame(width: 24, height: 24)
                                        .background(Color.fromName(subject.colorName).opacity(0.12))
                                        .clipShape(.rect(cornerRadius: 6))

                                    Text(subject.name)
                                        .font(.caption.weight(.medium))
                                }
                                Spacer()
                                Text("\(Int(session.durationMinutes))m")
                                    .font(.caption.weight(.bold).monospacedDigit())
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Streak Timeline

    private var streakTimelineSection: some View {
        let longestResult = viewModel.longestStreakEver()
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"

        return VStack(alignment: .leading, spacing: 14) {
            Text("Streak Records")
                .font(.title3.bold())

            VStack(spacing: 0) {
                StreakTimelineRow(
                    icon: "flame.fill",
                    iconColor: .orange,
                    title: "Current Streak",
                    value: "\(viewModel.currentStreak) days",
                    subtitle: viewModel.currentStreak > 0 ? "Keep it going!" : "Start studying to build a streak",
                    isActive: viewModel.currentStreak > 0
                )

                Divider().padding(.leading, 52)

                StreakTimelineRow(
                    icon: "trophy.fill",
                    iconColor: .yellow,
                    title: "Longest Streak",
                    value: "\(longestResult.length) days",
                    subtitle: {
                        if let start = longestResult.startDate, let end = longestResult.endDate {
                            return "\(formatter.string(from: start)) – \(formatter.string(from: end))"
                        }
                        return "No streaks yet"
                    }(),
                    isActive: longestResult.length > 0
                )

                Divider().padding(.leading, 52)

                StreakTimelineRow(
                    icon: "chart.line.uptrend.xyaxis",
                    iconColor: .teal,
                    title: "Consistency",
                    value: String(format: "%.0f%%", viewModel.consistencyPercentage),
                    subtitle: "Last 30 days",
                    isActive: viewModel.consistencyPercentage > 0
                )

                Divider().padding(.leading, 52)

                StreakTimelineRow(
                    icon: "star.fill",
                    iconColor: .purple,
                    title: "Best Day",
                    value: String(format: "%.0f min", viewModel.bestStudyDayMinutes),
                    subtitle: viewModel.bestStudyDayDate != nil ? formatter.string(from: viewModel.bestStudyDayDate!) : "No sessions yet",
                    isActive: viewModel.bestStudyDayMinutes > 0
                )
            }
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Monthly Breakdown

    private var monthlyBreakdownSection: some View {
        let months = monthlyData()

        return VStack(alignment: .leading, spacing: 14) {
            Text("Monthly Breakdown")
                .font(.title3.bold())

            VStack(spacing: 0) {
                ForEach(Array(months.enumerated()), id: \.offset) { index, month in
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(month.label)
                                .font(.subheadline.weight(.semibold))
                            Text("\(month.studiedDays)/\(month.totalDays) days")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "%.1fh", month.totalMinutes / 60.0))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(.orange)
                            Text("\(month.sessionCount) sessions")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color(.tertiarySystemFill))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [.orange, .orange.opacity(0.7)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * (appeared ? month.ratio : 0))
                                    .animation(.spring(response: 0.8, dampingFraction: 0.75).delay(Double(index) * 0.05), value: appeared)
                            }
                        }
                        .frame(width: 60, height: 6)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)

                    if index < months.count - 1 {
                        Divider().padding(.leading, 16)
                    }
                }
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Helpers

    private func heatmapIntensity(minutes: Double) -> Double {
        if minutes <= 0 { return 0 }
        if minutes < 15 { return 0.25 }
        if minutes < 30 { return 0.5 }
        if minutes < 60 { return 0.75 }
        return 1.0
    }

    private func groupIntoWeeks(_ days: [StudyViewModel.HeatmapDay]) -> [[StudyViewModel.HeatmapDay?]] {
        guard let first = days.first else { return [] }

        let weekday = calendar.component(.weekday, from: first.date)
        let mondayOffset = (weekday + 5) % 7

        var weeks: [[StudyViewModel.HeatmapDay?]] = []
        var currentWeek: [StudyViewModel.HeatmapDay?] = Array(repeating: nil, count: mondayOffset)

        for day in days {
            currentWeek.append(day)
            if currentWeek.count == 7 {
                weeks.append(currentWeek)
                currentWeek = []
            }
        }
        if !currentWeek.isEmpty {
            while currentWeek.count < 7 {
                currentWeek.append(nil)
            }
            weeks.append(currentWeek)
        }
        return weeks
    }

    private func extractMonthLabels(from weeks: [[StudyViewModel.HeatmapDay?]]) -> [(offset: Int, label: String)] {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        var labels: [(offset: Int, label: String)] = []
        var lastMonth = -1

        for (index, week) in weeks.enumerated() {
            if let firstDay = week.compactMap({ $0 }).first {
                let month = calendar.component(.month, from: firstDay.date)
                if month != lastMonth {
                    labels.append((offset: index, label: formatter.string(from: firstDay.date)))
                    lastMonth = month
                }
            }
        }
        return labels
    }

    private func monthLabelRow(_ labels: [(offset: Int, label: String)], weekCount: Int) -> some View {
        HStack(spacing: 3) {
            Color.clear.frame(width: 16, height: 14)
            ZStack(alignment: .leading) {
                Color.clear.frame(width: CGFloat(weekCount) * 17, height: 14)
                ForEach(Array(labels.enumerated()), id: \.offset) { _, item in
                    Text(item.label)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .offset(x: CGFloat(item.offset) * 17)
                }
            }
        }
    }

    private func consistencyForRange(_ days: [StudyViewModel.HeatmapDay]) -> Double {
        guard !days.isEmpty else { return 0 }
        let studied = days.filter(\.studied).count
        return Double(studied) / Double(days.count) * 100
    }

    private struct MonthData {
        let label: String
        let studiedDays: Int
        let totalDays: Int
        let totalMinutes: Double
        let sessionCount: Int
        let ratio: Double
    }

    private func monthlyData() -> [MonthData] {
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"

        var months: [MonthData] = []
        var maxMinutes: Double = 1

        for monthOffset in 0..<selectedMonths {
            guard let monthDate = calendar.date(byAdding: .month, value: -monthOffset, to: today) else { continue }
            let comps = calendar.dateComponents([.year, .month], from: monthDate)
            guard let monthStart = calendar.date(from: comps),
                  let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) else { continue }

            let daysInMonth = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
            let sessionsInMonth = viewModel.sessions.filter { $0.date >= monthStart && $0.date < monthEnd }
            let totalMin = sessionsInMonth.reduce(0.0) { $0 + $1.durationMinutes }
            let studiedDays = Set(sessionsInMonth.map { calendar.startOfDay(for: $0.date) }).count
            maxMinutes = max(maxMinutes, totalMin)

            months.append(MonthData(
                label: formatter.string(from: monthStart),
                studiedDays: studiedDays,
                totalDays: daysInMonth,
                totalMinutes: totalMin,
                sessionCount: sessionsInMonth.count,
                ratio: 0
            ))
        }

        return months.map { MonthData(
            label: $0.label,
            studiedDays: $0.studiedDays,
            totalDays: $0.totalDays,
            totalMinutes: $0.totalMinutes,
            sessionCount: $0.sessionCount,
            ratio: $0.totalMinutes / maxMinutes
        )}
    }
}

// MARK: - Subviews

private struct StatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    let appeared: Bool

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .symbolEffect(.bounce, value: appeared)

            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
                .contentTransition(.numericText())

            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct StatDivider: View {
    var body: some View {
        Divider().frame(height: 40)
    }
}

private struct DayStatItem: View {
    let icon: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.caption.weight(.semibold))
        }
        .frame(maxWidth: .infinity)
    }
}

private struct StreakTimelineRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    let subtitle: String
    let isActive: Bool

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(isActive ? AnyShapeStyle(iconColor) : AnyShapeStyle(.tertiary))
                .frame(width: 36, height: 36)
                .background((isActive ? iconColor : Color.gray).opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(isActive ? .primary : .tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
