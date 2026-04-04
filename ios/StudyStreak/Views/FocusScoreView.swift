import SwiftUI

struct FocusScoreView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var animatedScore: Double = 0
    @State private var appeared: Bool = false

    private var score: FocusScore {
        viewModel.focusScore
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    scoreRing
                    weeklyTrendSection
                    breakdownCards
                    streakImpactSection
                    tipsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Focus Score")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                withAnimation(.spring(response: 1.2, dampingFraction: 0.8)) {
                    appeared = true
                    animatedScore = Double(score.totalScore)
                }
            }
        }
    }

    private var scoreRing: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 16)
                    .frame(width: 200, height: 200)

                Circle()
                    .trim(from: 0, to: appeared ? animatedScore / 100.0 : 0)
                    .stroke(
                        AngularGradient(
                            colors: scoreGradientColors,
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(270)
                        ),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .frame(width: 200, height: 200)
                    .rotationEffect(.degrees(-90))

                if appeared {
                    Circle()
                        .fill(scoreAccentColor)
                        .frame(width: 16, height: 16)
                        .shadow(color: scoreAccentColor.opacity(0.6), radius: 4)
                        .offset(y: -100)
                        .rotationEffect(.degrees(animatedScore / 100.0 * 360))
                        .animation(.spring(response: 1.2, dampingFraction: 0.8), value: animatedScore)
                }

                VStack(spacing: 4) {
                    Text("\(score.totalScore)")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .contentTransition(.numericText())
                        .foregroundStyle(scoreAccentColor)

                    Text("out of 100")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: score.grade.iconName)
                    .foregroundStyle(scoreAccentColor)
                    .symbolEffect(.bounce, value: appeared)
                Text(score.grade.label)
                    .font(.title3.weight(.semibold))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 10)
            .background(scoreAccentColor.opacity(0.1))
            .clipShape(Capsule())

            HStack(spacing: 24) {
                ScoreQuickStat(value: String(format: "%.0f", viewModel.todayTotalMinutes), unit: "min", label: "Today", color: .orange)
                ScoreQuickStat(value: "\(viewModel.currentStreak)", unit: "days", label: "Streak", color: .blue)
                ScoreQuickStat(value: String(format: "%.0f%%", viewModel.consistencyPercentage), unit: "", label: "Consistent", color: .green)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .background(.regularMaterial)
            .clipShape(.rect(cornerRadius: 16))
        }
        .padding(.top, 8)
    }

    private var weeklyTrendSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("7-Day Score Trend")
                    .font(.title3.bold())
                Spacer()
                Text(scoreTrendLabel)
                    .font(.caption.bold())
                    .foregroundStyle(scoreTrendPositive ? .green : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((scoreTrendPositive ? Color.green : Color.orange).opacity(0.12))
                    .clipShape(Capsule())
            }

            let trendData = weeklyScoreTrend
            let maxVal = max(trendData.map(\.score).max() ?? 1, 1.0)

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(trendData.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 6) {
                        Text("\(Int(item.score))")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                item.score > 0
                                ? LinearGradient(colors: [scoreAccentColor.opacity(0.5), scoreAccentColor], startPoint: .bottom, endPoint: .top)
                                : LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .bottom, endPoint: .top)
                            )
                            .frame(height: max(CGFloat(item.score / maxVal) * 80, 6))

                        Text(item.label)
                            .font(.system(size: 9))
                            .foregroundStyle(item.isToday ? .orange : .secondary)
                            .fontWeight(item.isToday ? .bold : .regular)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 120)
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    private var weeklyScoreTrend: [(label: String, score: Double, isToday: Bool)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let minutes = viewModel.minutesForDate(date)
            let hasStudied = minutes > 0
            let dayScore: Double
            if hasStudied {
                let minuteScore = min(minutes / Double(max(viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes }, 1)), 1.0) * 40
                let streakBonus = Double(min(viewModel.currentStreak, 30)) / 30.0 * 35
                dayScore = minuteScore + streakBonus + (minutes > 25 ? 15 : 0)
            } else {
                dayScore = 0
            }
            let label = String(formatter.string(from: date).prefix(2))
            return (label: label, score: min(dayScore, 100), isToday: offset == 0)
        }
    }

    private var scoreTrendLabel: String {
        let data = weeklyScoreTrend
        let recent = data.suffix(3).map(\.score).reduce(0, +) / 3.0
        let earlier = data.prefix(3).map(\.score).reduce(0, +) / max(Double(data.prefix(3).count), 1)
        if recent > earlier { return "Improving" }
        if recent < earlier { return "Declining" }
        return "Steady"
    }

    private var scoreTrendPositive: Bool {
        let data = weeklyScoreTrend
        let recent = data.suffix(3).map(\.score).reduce(0, +)
        let earlier = data.prefix(3).map(\.score).reduce(0, +)
        return recent >= earlier
    }

    private var breakdownCards: some View {
        VStack(spacing: 12) {
            Text("Score Breakdown")
                .font(.title3.bold())
                .frame(maxWidth: .infinity, alignment: .leading)

            ScoreBreakdownRow(
                icon: "clock.fill",
                label: "Daily Study Time",
                value: score.dailyStudyScore,
                maxValue: 40,
                color: .orange,
                detail: detailForStudyTime
            )

            ScoreBreakdownRow(
                icon: "calendar.badge.checkmark",
                label: "Consistency",
                value: score.consistencyScore,
                maxValue: 35,
                color: .blue,
                detail: detailForConsistency
            )

            ScoreBreakdownRow(
                icon: "cup.and.saucer.fill",
                label: "Break Discipline",
                value: score.breakDisciplineScore,
                maxValue: 25,
                color: .green,
                detail: detailForBreakDiscipline
            )
        }
    }

    private var streakImpactSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Streak Impact")
                .font(.title3.bold())

            HStack(spacing: 12) {
                StreakImpactCard(
                    icon: "flame.fill",
                    value: "\(viewModel.currentStreak)",
                    label: "Current",
                    color: .orange
                )
                StreakImpactCard(
                    icon: "star.fill",
                    value: "\(viewModel.earnedBadges.count)",
                    label: "Badges",
                    color: .yellow
                )
                StreakImpactCard(
                    icon: "books.vertical.fill",
                    value: "\(viewModel.uniqueSubjectsStudied)",
                    label: "Subjects",
                    color: .purple
                )
                StreakImpactCard(
                    icon: "clock.arrow.circlepath",
                    value: String(format: "%.0f", viewModel.totalStudyHours),
                    label: "Total hrs",
                    color: .blue
                )
            }
        }
    }

    private var detailForStudyTime: String {
        let totalGoal = viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
        let studied = Int(viewModel.todayTotalMinutes)
        return "\(studied)/\(totalGoal) min today"
    }

    private var detailForConsistency: String {
        let pct = Int(viewModel.consistencyPercentage)
        return "\(pct)% over 30 days"
    }

    private var detailForBreakDiscipline: String {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let recent = viewModel.breakDisciplineRecords.filter { $0.date >= cutoff }
        let completed = recent.reduce(0) { $0 + $1.breaksCompleted }
        let skipped = recent.reduce(0) { $0 + $1.breaksSkipped }
        let total = completed + skipped
        if total == 0 { return "No break data yet" }
        return "\(completed)/\(total) breaks completed"
    }

    private var tipsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("How to Improve")
                .font(.title3.bold())

            ForEach(Array(tips.enumerated()), id: \.offset) { index, tip in
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: tipIcons[index % tipIcons.count])
                        .font(.caption)
                        .foregroundStyle(tipColors[index % tipColors.count])
                        .frame(width: 28, height: 28)
                        .background(tipColors[index % tipColors.count].opacity(0.12))
                        .clipShape(.rect(cornerRadius: 8))

                    Text(tip)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private let tipIcons = ["lightbulb.fill", "target", "sparkles", "bolt.fill"]
    private let tipColors: [Color] = [.yellow, .orange, .purple, .blue]

    private var tips: [String] {
        var result: [String] = []
        if score.dailyStudyScore < 30 {
            result.append("Hit your daily study goals to boost your study time score.")
        }
        if score.consistencyScore < 25 {
            result.append("Study every day, even briefly, to build consistency.")
        }
        if score.breakDisciplineScore < 18 {
            result.append("Complete your breaks fully instead of skipping them for better recovery.")
        }
        if result.isEmpty {
            result.append("You're doing great! Maintain your habits to keep your score high.")
        }
        return result
    }

    private var scoreAccentColor: Color {
        switch score.grade {
        case .elite: return .orange
        case .strong: return .blue
        case .building: return .green
        case .developing: return .teal
        case .starting: return .secondary
        }
    }

    private var scoreGradientColors: [Color] {
        switch score.grade {
        case .elite: return [.orange, .red, .orange]
        case .strong: return [.blue, .purple, .blue]
        case .building: return [.green, .teal, .green]
        case .developing: return [.teal, .mint, .teal]
        case .starting: return [.gray, .secondary, .gray]
        }
    }
}

private struct ScoreQuickStat: View {
    let value: String
    let unit: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 2) {
                Text(value)
                    .font(.headline.bold().monospacedDigit())
                if !unit.isEmpty {
                    Text(unit)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct ScoreBreakdownRow: View {
    let icon: String
    let label: String
    let value: Double
    let maxValue: Double
    let color: Color
    let detail: String
    @State private var appeared: Bool = false

    private var progress: Double {
        guard maxValue > 0 else { return 0 }
        return value / maxValue
    }

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(color.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 8))

                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.subheadline.weight(.semibold))
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("\(Int(value))")
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(color)
                +
                Text("/\(Int(maxValue))")
                    .font(.caption.weight(.medium).monospacedDigit())
                    .foregroundStyle(.secondary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [color, color.opacity(0.7)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: geo.size.width * (appeared ? progress : 0))
                        .animation(.spring(response: 0.8, dampingFraction: 0.7), value: appeared)
                }
            }
            .frame(height: 8)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .onAppear { appeared = true }
    }
}

private struct StreakImpactCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)

            Text(value)
                .font(.headline.bold().monospacedDigit())

            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}
