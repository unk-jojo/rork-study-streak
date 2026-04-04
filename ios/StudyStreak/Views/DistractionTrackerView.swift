import SwiftUI

struct DistractionTrackerView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var appeared: Bool = false
    @State private var selectedTimeRange: TimeRange = .today

    private enum TimeRange: String, CaseIterable {
        case today = "Today"
        case week = "7 Days"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    focusGauge
                    timeRangePicker
                    statsGrid
                    distractionChart
                    distractionBreakdown
                    recentEventsSection
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Focus Tracker")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                withAnimation(.spring(response: 1.0, dampingFraction: 0.8)) {
                    appeared = true
                }
            }
        }
    }

    private var focusGauge: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 14)
                    .frame(width: 180, height: 180)

                Circle()
                    .trim(from: 0, to: appeared ? currentFocusPercentage / 100.0 : 0)
                    .stroke(
                        AngularGradient(
                            colors: focusGradientColors,
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(270)
                        ),
                        style: StrokeStyle(lineWidth: 14, lineCap: .round)
                    )
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 1.2, dampingFraction: 0.8), value: appeared)

                VStack(spacing: 4) {
                    Text("\(Int(currentFocusPercentage))%")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundStyle(focusColor)
                        .contentTransition(.numericText())

                    Text("Focus")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(1)
                }
            }

            HStack(spacing: 8) {
                Image(systemName: focusGradeIcon)
                    .foregroundStyle(focusColor)
                    .symbolEffect(.bounce, value: appeared)
                Text(focusGradeLabel)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(focusColor.opacity(0.1))
            .clipShape(Capsule())

            if viewModel.isTimerRunning {
                liveSessionBanner
            }
        }
        .padding(.top, 8)
    }

    private var liveSessionBanner: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(.red)
                .frame(width: 8, height: 8)
                .opacity(appeared ? 1 : 0.3)

            Text("Session Active")
                .font(.caption.weight(.semibold))

            Spacer()

            Text("\(currentDistractionCount) distractions")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.red.opacity(0.08))
        .clipShape(.rect(cornerRadius: 10))
    }

    private var timeRangePicker: some View {
        HStack(spacing: 4) {
            ForEach(TimeRange.allCases, id: \.self) { range in
                Button {
                    withAnimation(.snappy) {
                        selectedTimeRange = range
                    }
                } label: {
                    Text(range.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(selectedTimeRange == range ? Color.blue : Color.clear)
                        .foregroundStyle(selectedTimeRange == range ? .white : .secondary)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatCard(
                icon: "eye.slash.fill",
                iconColor: .red,
                value: "\(selectedDistractionCount)",
                label: "Distractions"
            )

            StatCard(
                icon: "clock.fill",
                iconColor: .orange,
                value: formattedAvgSession,
                label: "Avg Session"
            )

            StatCard(
                icon: "waveform.path.ecg",
                iconColor: .purple,
                value: String(format: "%.1f", viewModel.averageDistractionsPerSession),
                label: "Per Session"
            )

            StatCard(
                icon: "timer",
                iconColor: .teal,
                value: formattedDistractionTime,
                label: "Time Lost"
            )
        }
    }

    private var distractionChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("7-Day Distractions")
                    .font(.title3.bold())
                Spacer()
                let trend = distractionTrend
                Text(trend.label)
                    .font(.caption.bold())
                    .foregroundStyle(trend.isGood ? .green : .orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background((trend.isGood ? Color.green : Color.orange).opacity(0.12))
                    .clipShape(Capsule())
            }

            let chartData = viewModel.weeklyDistractionData()
            let maxVal = max(chartData.map(\.count).max() ?? 1, 1)

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(Array(chartData.enumerated()), id: \.offset) { _, item in
                    VStack(spacing: 6) {
                        Text("\(item.count)")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(.secondary)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                item.count > 0
                                ? LinearGradient(colors: [.red.opacity(0.4), .red.opacity(0.8)], startPoint: .bottom, endPoint: .top)
                                : LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .bottom, endPoint: .top)
                            )
                            .frame(height: max(CGFloat(item.count) / CGFloat(maxVal) * 80, 6))

                        Text(item.label)
                            .font(.system(size: 9))
                            .foregroundStyle(item.isToday ? .blue : .secondary)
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

    private var distractionBreakdown: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Breakdown")
                .font(.title3.bold())

            let events = selectedDistractions
            let appLeftCount = events.filter { $0.type == .appLeft }.count
            let pausedCount = events.filter { $0.type == .sessionPaused }.count
            let focusBrokenCount = events.filter { $0.type == .focusBroken }.count
            let total = max(events.count, 1)

            BreakdownRow(
                icon: "iphone.and.arrow.forward",
                label: "Left App",
                count: appLeftCount,
                total: total,
                color: .red
            )

            BreakdownRow(
                icon: "pause.circle.fill",
                label: "Paused Session",
                count: pausedCount,
                total: total,
                color: .orange
            )

            BreakdownRow(
                icon: "exclamationmark.triangle.fill",
                label: "Focus Broken",
                count: focusBrokenCount,
                total: total,
                color: .purple
            )
        }
    }

    private var recentEventsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Recent Events")
                .font(.title3.bold())

            let events = Array(selectedDistractions.sorted { $0.date > $1.date }.prefix(10))

            if events.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "checkmark.shield.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.green)

                    Text("No distractions recorded")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Text("Keep up the great focus!")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            } else {
                VStack(spacing: 0) {
                    ForEach(events) { event in
                        HStack(spacing: 12) {
                            Image(systemName: iconForType(event.type))
                                .font(.subheadline)
                                .foregroundStyle(colorForType(event.type))
                                .frame(width: 32, height: 32)
                                .background(colorForType(event.type).opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 2) {
                                Text(event.type.rawValue)
                                    .font(.subheadline.weight(.medium))
                                Text(event.date, style: .relative)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if event.durationSeconds > 0 {
                                Text(formatDuration(event.durationSeconds))
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.vertical, 10)
                        .padding(.horizontal, 14)

                        if event.id != events.last?.id {
                            Divider().padding(.leading, 58)
                        }
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    private var currentFocusPercentage: Double {
        selectedTimeRange == .today ? viewModel.focusPercentageToday : viewModel.focusPercentageWeekly
    }

    private var selectedDistractions: [DistractionEvent] {
        selectedTimeRange == .today ? viewModel.todayDistractions : viewModel.weeklyDistractions
    }

    private var selectedDistractionCount: Int {
        selectedDistractions.count
    }

    private var currentDistractionCount: Int {
        guard let sessionId = viewModel.currentSessionId else { return 0 }
        return viewModel.distractionEvents.filter { $0.sessionId == sessionId }.count
    }

    private var formattedAvgSession: String {
        let avg = viewModel.averageSessionLengthMinutes
        if avg < 1 { return "0m" }
        if avg < 60 { return "\(Int(avg))m" }
        return String(format: "%.1fh", avg / 60)
    }

    private var formattedDistractionTime: String {
        let totalSeconds = selectedDistractions.reduce(0) { $0 + $1.durationSeconds }
        if totalSeconds < 60 { return "\(totalSeconds)s" }
        let minutes = totalSeconds / 60
        if minutes < 60 { return "\(minutes)m" }
        return String(format: "%.1fh", Double(minutes) / 60)
    }

    private var focusColor: Color {
        let pct = currentFocusPercentage
        if pct >= 90 { return .green }
        if pct >= 70 { return .blue }
        if pct >= 50 { return .orange }
        return .red
    }

    private var focusGradientColors: [Color] {
        let pct = currentFocusPercentage
        if pct >= 90 { return [.green, .mint, .green] }
        if pct >= 70 { return [.blue, .cyan, .blue] }
        if pct >= 50 { return [.orange, .yellow, .orange] }
        return [.red, .orange, .red]
    }

    private var focusGradeLabel: String {
        let pct = currentFocusPercentage
        if pct >= 90 { return "Laser Focused" }
        if pct >= 70 { return "Good Focus" }
        if pct >= 50 { return "Room to Improve" }
        return "Needs Work"
    }

    private var focusGradeIcon: String {
        let pct = currentFocusPercentage
        if pct >= 90 { return "bolt.circle.fill" }
        if pct >= 70 { return "target" }
        if pct >= 50 { return "arrow.up.circle.fill" }
        return "exclamationmark.triangle.fill"
    }

    private var distractionTrend: (label: String, isGood: Bool) {
        let data = viewModel.weeklyDistractionData()
        let recent = data.suffix(3).map { Double($0.count) }.reduce(0, +) / 3.0
        let earlier = data.prefix(3).map { Double($0.count) }.reduce(0, +) / max(Double(data.prefix(3).count), 1)
        if recent < earlier { return ("Improving", true) }
        if recent > earlier { return ("Increasing", false) }
        return ("Steady", true)
    }

    private func iconForType(_ type: DistractionEvent.DistractionType) -> String {
        switch type {
        case .appLeft: return "iphone.and.arrow.forward"
        case .sessionPaused: return "pause.circle.fill"
        case .focusBroken: return "exclamationmark.triangle.fill"
        }
    }

    private func colorForType(_ type: DistractionEvent.DistractionType) -> Color {
        switch type {
        case .appLeft: return .red
        case .sessionPaused: return .orange
        case .focusBroken: return .purple
        }
    }

    private func formatDuration(_ seconds: Int) -> String {
        if seconds < 60 { return "\(seconds)s" }
        let minutes = seconds / 60
        let secs = seconds % 60
        if minutes < 60 { return "\(minutes)m \(secs)s" }
        return "\(minutes / 60)h \(minutes % 60)m"
    }
}

private struct StatCard: View {
    let icon: String
    let iconColor: Color
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(iconColor)
                    .frame(width: 28, height: 28)
                    .background(iconColor.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 7))
                Spacer()
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(value)
                        .font(.title2.weight(.bold).monospacedDigit())
                    Text(label)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct BreakdownRow: View {
    let icon: String
    let label: String
    let count: Int
    let total: Int
    let color: Color
    @State private var appeared: Bool = false

    private var progress: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(color)
                    .frame(width: 28, height: 28)
                    .background(color.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 7))

                Text(label)
                    .font(.subheadline.weight(.medium))

                Spacer()

                Text("\(count)")
                    .font(.headline.bold().monospacedDigit())
                    .foregroundStyle(color)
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
            .frame(height: 6)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .onAppear { appeared = true }
    }
}
