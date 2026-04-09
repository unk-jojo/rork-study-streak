import SwiftUI
import Combine

struct ExamCountdownView: View {
    @State private var viewModel = ExamCountdownViewModel()
    @State private var showAddExam: Bool = false
    @State private var selectedExam: Exam?
    @State private var editingExam: Exam?
    @State private var appeared: Bool = false
    @State private var tick: Int = 0
    @State private var showImportSheet: Bool = false

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.upcomingExams.isEmpty && viewModel.pastExams.isEmpty {
                        emptyState
                    } else {
                        if !viewModel.upcomingExams.isEmpty {
                            statsBar
                        }

                        if let next = viewModel.nextExam {
                            heroCountdownCard(next)
                        }

                        if !viewModel.upcomingExams.isEmpty {
                            weeklyActivityChart
                        }

                        if viewModel.upcomingExams.count > 1 {
                            filterSortBar
                            examTimelineSection
                        }

                        if viewModel.urgentExams.count > 1 {
                            urgentExamsSection
                        }

                        if !viewModel.filteredUpcomingExams.isEmpty {
                            allUpcomingSection
                        }

                        if !viewModel.pastExams.isEmpty {
                            pastExamsSection
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Exam Countdown")
            .searchable(text: $viewModel.searchText, prompt: "Search exams...")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Menu {
                            Button {
                                showImportSheet = true
                            } label: {
                                Label("Import from Platforms", systemImage: "square.and.arrow.down")
                            }
                        } label: {
                            Image(systemName: "square.and.arrow.down")
                                .font(.subheadline.weight(.semibold))
                        }
                        Button {
                            showAddExam = true
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .font(.title3)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddExam) {
                AddExamCountdownView(viewModel: viewModel)
            }
            .sheet(item: $selectedExam) { exam in
                ExamDetailSheet(viewModel: viewModel, exam: exam)
                    .presentationDetents([.large])
            }
            .sheet(item: $editingExam) { exam in
                AddExamCountdownView(viewModel: viewModel, editingExam: exam)
            }
            .sheet(isPresented: $showImportSheet) {
                ImportExamsView(examViewModel: viewModel)
            }
            .onAppear {
                withAnimation(.spring(response: 0.5)) {
                    appeared = true
                }
            }
            .onReceive(timer) { _ in
                tick += 1
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 140, height: 140)
                Circle()
                    .fill(Color.orange.opacity(0.05))
                    .frame(width: 100, height: 100)
                Image(systemName: "calendar.badge.clock")
                    .font(.system(size: 44))
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse)
            }

            VStack(spacing: 8) {
                Text("No Exams Yet")
                    .font(.title2.bold())
                Text("Add your upcoming exams to track preparation\nand get smart study suggestions.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                showAddExam = true
            } label: {
                Label("Add Your First Exam", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)

            Button {
                showImportSheet = true
            } label: {
                Label("Import from Classroom / Brightspace", systemImage: "square.and.arrow.down")
                    .font(.subheadline.weight(.medium))
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
            .tint(.blue)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    // MARK: - Stats Bar

    private var statsBar: some View {
        HStack(spacing: 0) {
            statItem(
                value: "\(viewModel.upcomingExams.count)",
                label: "Exams",
                icon: "doc.text.fill",
                color: .blue
            )
            statDivider
            statItem(
                value: "\(Int(viewModel.overallPreparation * 100))%",
                label: "Prepared",
                icon: "chart.bar.fill",
                color: viewModel.overallPreparation >= 0.7 ? .green : viewModel.overallPreparation >= 0.4 ? .orange : .red
            )
            statDivider
            statItem(
                value: "\(viewModel.longestStudyStreak)",
                label: "Day Streak",
                icon: "flame.fill",
                color: .orange
            )
            statDivider
            statItem(
                value: String(format: "%.1f", viewModel.averageConfidence),
                label: "Confidence",
                icon: "star.fill",
                color: .yellow
            )
        }
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .animation(.spring(response: 0.4).delay(0.05), value: appeared)
    }

    private func statItem(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var statDivider: some View {
        Rectangle()
            .fill(Color(.separator))
            .frame(width: 0.5, height: 36)
    }

    // MARK: - Hero Countdown

    private func heroCountdownCard(_ exam: Exam) -> some View {
        let urgency = exam.urgencyLevel
        let urgencyColor = Color.fromName(urgency.color)
        let examColor = Color.fromName(exam.colorName)
        let cd = exam.countdownComponents

        return Button {
            selectedExam = exam
        } label: {
            VStack(spacing: 0) {
                VStack(spacing: 14) {
                    HStack {
                        HStack(spacing: 6) {
                            Image(systemName: exam.examType.icon)
                                .font(.caption.weight(.semibold))
                            Text(exam.examType.displayName.uppercased())
                                .font(.caption2.weight(.heavy))
                                .tracking(0.5)
                        }
                        .foregroundStyle(examColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(examColor.opacity(0.12))
                        .clipShape(Capsule())

                        Spacer()

                        HStack(spacing: 4) {
                            Circle()
                                .fill(urgencyColor)
                                .frame(width: 6, height: 6)
                            Text(urgency.label.uppercased())
                                .font(.caption2.weight(.heavy))
                                .tracking(0.3)
                        }
                        .foregroundStyle(urgencyColor)
                    }

                    VStack(spacing: 4) {
                        Text(exam.title)
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.center)
                        if !exam.subjectName.isEmpty {
                            Text(exam.subjectName)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 4) {
                        countdownUnit(value: cd.days, label: "DAYS", color: urgencyColor)
                        colonSeparator(color: urgencyColor)
                        countdownUnit(value: cd.hours, label: "HRS", color: urgencyColor)
                        colonSeparator(color: urgencyColor)
                        countdownUnit(value: cd.minutes, label: "MIN", color: urgencyColor)
                        colonSeparator(color: urgencyColor)
                        countdownUnit(value: cd.seconds, label: "SEC", color: urgencyColor, isSeconds: true)
                    }
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(urgencyColor.opacity(0.06))
                    )
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
                .padding(.bottom, 16)

                VStack(spacing: 10) {
                    timeProgressBar(exam: exam, examColor: examColor)

                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                            Text("\(Int(exam.studiedMinutes))m studied")
                        }
                        if !exam.topics.isEmpty {
                            HStack(spacing: 4) {
                                Image(systemName: "checklist")
                                    .font(.system(size: 10))
                                Text("\(exam.topicsCompletedCount)/\(exam.topics.count) topics")
                            }
                        }
                        if exam.studyStreakDays > 0 {
                            HStack(spacing: 4) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.orange)
                                Text("\(exam.studyStreakDays)d streak")
                            }
                        }
                        Spacer()
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 18)

                HStack(spacing: 8) {
                    motivationalBadge(for: exam)
                    Spacer()
                    HStack(spacing: 4) {
                        Text("Tap for details")
                            .font(.caption2.weight(.medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                    .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
            }
            .background(
                LinearGradient(
                    colors: [examColor.opacity(0.08), examColor.opacity(0.02)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 22))
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .strokeBorder(examColor.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: selectedExam?.id)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 15)
        .animation(.spring(response: 0.5).delay(0.1), value: appeared)
    }

    private func timeProgressBar(exam: Exam, examColor: Color) -> some View {
        VStack(spacing: 6) {
            HStack {
                Text("Time Remaining")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(Int((1 - exam.timeElapsedFraction) * 100))%")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(examColor)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [examColor, examColor.opacity(0.6)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(geo.size.width * (1 - exam.timeElapsedFraction), 0))
                }
            }
            .frame(height: 6)
        }
    }

    private func countdownUnit(value: Int, label: String, color: Color, isSeconds: Bool = false) -> some View {
        VStack(spacing: 2) {
            Text(String(format: "%02d", max(value, 0)))
                .font(.system(size: isSeconds ? 26 : 30, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(color)
                .animation(.snappy(duration: 0.3), value: tick)
            Text(label)
                .font(.system(size: 9, weight: .bold))
                .tracking(0.5)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func colonSeparator(color: Color) -> some View {
        Text(":")
            .font(.system(size: 22, weight: .bold, design: .rounded))
            .foregroundStyle(color.opacity(0.3))
            .offset(y: -4)
    }

    private func motivationalBadge(for exam: Exam) -> some View {
        let days = exam.daysUntil
        let prep = exam.preparationProgress
        let message: String
        let icon: String
        let badgeColor: Color

        if days == 0 {
            message = "Exam day! You got this!"
            icon = "bolt.fill"
            badgeColor = .red
        } else if days == 1 && prep >= 0.7 {
            message = "Well prepared!"
            icon = "star.fill"
            badgeColor = .green
        } else if days == 1 {
            message = "Last push!"
            icon = "flame.fill"
            badgeColor = .orange
        } else if days <= 3 && prep < 0.3 {
            message = "Time to focus"
            icon = "exclamationmark.triangle.fill"
            badgeColor = .red
        } else if prep >= 0.8 {
            message = "On track"
            icon = "checkmark.seal.fill"
            badgeColor = .green
        } else if exam.studyStreakDays >= 3 {
            message = "\(exam.studyStreakDays)d streak!"
            icon = "flame.fill"
            badgeColor = .orange
        } else {
            message = "Keep going"
            icon = "arrow.up.right"
            badgeColor = .blue
        }

        return HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .bold))
            Text(message)
                .font(.caption2.weight(.bold))
        }
        .foregroundStyle(badgeColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.1))
        .clipShape(Capsule())
    }

    // MARK: - Weekly Activity Chart

    private var weeklyActivityChart: some View {
        let data = viewModel.weeklyStudyData()
        let maxVal = max(data.map(\.minutes).max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .foregroundStyle(.blue)
                    Text("This Week")
                        .font(.headline)
                }
                Spacer()
                Text(String(format: "%.0fm total", data.reduce(0) { $0 + $1.minutes }))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 6) {
                        if item.minutes > 0 {
                            Text("\(Int(item.minutes))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.secondary)
                        }

                        RoundedRectangle(cornerRadius: 5)
                            .fill(
                                item.minutes > 0
                                    ? LinearGradient(colors: [.blue, .blue.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                                    : LinearGradient(colors: [Color(.tertiarySystemFill), Color(.tertiarySystemFill)], startPoint: .top, endPoint: .bottom)
                            )
                            .frame(height: max(CGFloat(item.minutes / maxVal) * 80, 4))

                        Text(item.day)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(index == data.count - 1 ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 110)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .animation(.spring(response: 0.4).delay(0.15), value: appeared)
    }

    // MARK: - Exam Timeline

    private var examTimelineSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "timeline.selection")
                    .foregroundStyle(.purple)
                Text("Timeline")
                    .font(.headline)
            }

            VStack(spacing: 0) {
                ForEach(Array(viewModel.upcomingExams.prefix(5).enumerated()), id: \.element.id) { index, exam in
                    let examColor = Color.fromName(exam.colorName)
                    HStack(spacing: 14) {
                        VStack(spacing: 0) {
                            Circle()
                                .fill(examColor.gradient)
                                .frame(width: 12, height: 12)
                            if index < min(viewModel.upcomingExams.count, 5) - 1 {
                                Rectangle()
                                    .fill(Color(.separator))
                                    .frame(width: 2)
                                    .frame(maxHeight: .infinity)
                            }
                        }
                        .frame(width: 12)

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(exam.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(1)
                                HStack(spacing: 6) {
                                    Text(exam.date.formatted(.dateTime.month(.abbreviated).day()))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if exam.daysUntil <= 7 {
                                        Text(exam.daysUntil == 0 ? "Today" : exam.daysUntil == 1 ? "Tomorrow" : "\(exam.daysUntil) days")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(Color.fromName(exam.urgencyLevel.color))
                                    }
                                }
                            }

                            Spacer()

                            ZStack {
                                Circle()
                                    .stroke(Color(.tertiarySystemFill), lineWidth: 3)
                                Circle()
                                    .trim(from: 0, to: exam.preparationProgress)
                                    .stroke(examColor, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text("\(Int(exam.preparationProgress * 100))")
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(.secondary)
                            }
                            .frame(width: 30, height: 30)
                        }
                        .padding(.vertical, 10)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    // MARK: - Filter / Sort

    private var filterSortBar: some View {
        HStack(spacing: 12) {
            Menu {
                ForEach(ExamFilterOption.allCases, id: \.self) { option in
                    Button {
                        withAnimation(.snappy) { viewModel.filterOption = option }
                    } label: {
                        HStack {
                            Text(option.rawValue)
                            if viewModel.filterOption == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.caption)
                    Text(viewModel.filterOption.rawValue)
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(.tertiarySystemFill))
                .clipShape(Capsule())
            }

            Menu {
                ForEach(ExamSortOption.allCases, id: \.self) { option in
                    Button {
                        withAnimation(.snappy) { viewModel.sortOption = option }
                    } label: {
                        HStack {
                            Text(option.rawValue)
                            if viewModel.sortOption == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.caption)
                    Text(viewModel.sortOption.rawValue)
                        .font(.caption.weight(.semibold))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(Color(.tertiarySystemFill))
                .clipShape(Capsule())
            }

            Spacer()
        }
    }

    // MARK: - Urgent Exams

    private var urgentExamsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse)
                Text("This Week")
                    .font(.title3.bold())
            }

            ForEach(Array(viewModel.urgentExams.dropFirst().enumerated()), id: \.element.id) { index, exam in
                Button {
                    selectedExam = exam
                } label: {
                    examCompactRow(exam)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    examContextMenu(exam)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 10)
                .animation(.spring(response: 0.4).delay(Double(index) * 0.05 + 0.2), value: appeared)
            }
        }
    }

    // MARK: - All Upcoming

    private var allUpcomingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("All Upcoming")
                .font(.title3.bold())

            ForEach(Array(viewModel.filteredUpcomingExams.enumerated()), id: \.element.id) { index, exam in
                Button {
                    selectedExam = exam
                } label: {
                    examCompactRow(exam)
                }
                .buttonStyle(.plain)
                .contextMenu {
                    examContextMenu(exam)
                }
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 10)
                .animation(.spring(response: 0.4).delay(Double(index) * 0.04 + 0.25), value: appeared)
            }
        }
    }

    @ViewBuilder
    private func examContextMenu(_ exam: Exam) -> some View {
        Button {
            editingExam = exam
        } label: {
            Label("Edit", systemImage: "pencil")
        }

        Button {
            viewModel.duplicateExam(exam)
        } label: {
            Label("Duplicate", systemImage: "doc.on.doc")
        }

        Divider()

        Button(role: .destructive) {
            withAnimation(.snappy) {
                viewModel.deleteExam(exam)
            }
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    // MARK: - Past Exams

    private var pastExamsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Past Exams")
                    .font(.title3.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(viewModel.pastExams.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
            }

            ForEach(viewModel.pastExams.prefix(5)) { exam in
                examCompactRow(exam, isPast: true)
                    .contextMenu {
                        Button {
                            viewModel.duplicateExam(exam)
                        } label: {
                            Label("Duplicate for Next Exam", systemImage: "doc.on.doc")
                        }
                        Button(role: .destructive) {
                            viewModel.deleteExam(exam)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
    }

    // MARK: - Compact Row

    private func examCompactRow(_ exam: Exam, isPast: Bool = false) -> some View {
        let examColor = isPast ? Color.secondary : Color.fromName(exam.colorName)
        let urgencyColor = isPast ? Color.secondary : Color.fromName(exam.urgencyLevel.color)

        return HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(exam.date.formatted(.dateTime.day()))
                    .font(.title3.weight(.bold))
                    .foregroundStyle(isPast ? .secondary : .primary)
                Text(exam.date.formatted(.dateTime.month(.abbreviated)).uppercased())
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 44)
            .padding(.vertical, 6)
            .background(examColor.opacity(isPast ? 0.05 : 0.08))
            .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: exam.examType.icon)
                            .font(.system(size: 10))
                            .foregroundStyle(examColor)
                        Text(exam.title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(isPast ? .secondary : .primary)
                            .lineLimit(1)
                    }

                    Spacer()

                    if !isPast {
                        let cd = exam.countdownComponents
                        if cd.days == 0 {
                            Text(String(format: "%dh %dm", cd.hours, cd.minutes))
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(urgencyColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(urgencyColor.opacity(0.1))
                                .clipShape(Capsule())
                        } else {
                            Text(cd.days == 1 ? "Tomorrow" : "\(cd.days)d")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(urgencyColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(urgencyColor.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                }

                if !isPast {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.quaternarySystemFill))
                            Capsule()
                                .fill(examColor.gradient)
                                .frame(width: max(geo.size.width * exam.preparationProgress, 0))
                        }
                    }
                    .frame(height: 4)
                }

                HStack(spacing: 8) {
                    if !exam.subjectName.isEmpty {
                        Text(exam.subjectName)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if !isPast && !exam.topics.isEmpty {
                        Text("\(exam.topicsCompletedCount)/\(exam.topics.count) topics")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    if !isPast && exam.studyStreakDays > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(.orange)
                            Text("\(exam.studyStreakDays)d")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                    }
                    if isPast {
                        Text("\(Int(exam.studiedMinutes))m studied")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .opacity(isPast ? 0.75 : 1)
    }
}

// MARK: - Exam Detail Sheet

struct ExamDetailSheet: View {
    @Bindable var viewModel: ExamCountdownViewModel
    let exam: Exam
    @Environment(\.dismiss) private var dismiss
    @State private var newTopicName: String = ""
    @State private var logMinutes: String = ""
    @State private var showLogTime: Bool = false
    @State private var showStudyHistory: Bool = false
    @State private var logNote: String = ""
    @State private var tick: Int = 0

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var currentExam: Exam {
        viewModel.exams.first(where: { $0.id == exam.id }) ?? exam
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    liveCountdownHeader
                    quickActions
                    preparationSection
                    weeklyChartSection
                    confidenceSection
                    topicsSection
                    notesSection
                    suggestionsSection
                    studyLogSection

                    if !currentExam.studyLogs.isEmpty {
                        studyHistorySection
                    }

                    deleteButton
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(currentExam.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onReceive(timer) { _ in
                tick += 1
            }
        }
    }

    // MARK: - Live Countdown Header

    private var liveCountdownHeader: some View {
        let urgency = currentExam.urgencyLevel
        let urgencyColor = Color.fromName(urgency.color)
        let examColor = Color.fromName(currentExam.colorName)
        let cd = currentExam.countdownComponents

        return VStack(spacing: 16) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: currentExam.examType.icon)
                        .font(.caption)
                    Text(currentExam.examType.displayName)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(examColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(examColor.opacity(0.12))
                .clipShape(Capsule())

                Spacer()

                HStack(spacing: 4) {
                    Circle().fill(urgencyColor).frame(width: 6, height: 6)
                    Text(urgency.label)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(urgencyColor)
                }
            }

            HStack(spacing: 4) {
                detailCountdownBlock(value: cd.days, label: "Days", color: urgencyColor)
                Text(":").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(urgencyColor.opacity(0.3)).offset(y: -6)
                detailCountdownBlock(value: cd.hours, label: "Hours", color: urgencyColor)
                Text(":").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(urgencyColor.opacity(0.3)).offset(y: -6)
                detailCountdownBlock(value: cd.minutes, label: "Min", color: urgencyColor)
                Text(":").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundStyle(urgencyColor.opacity(0.3)).offset(y: -6)
                detailCountdownBlock(value: cd.seconds, label: "Sec", color: urgencyColor)
            }

            VStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(urgencyColor.gradient)
                            .frame(width: max(geo.size.width * (1 - currentExam.timeElapsedFraction), 0))
                    }
                }
                .frame(height: 6)

                HStack(spacing: 16) {
                    Label(currentExam.date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                    if !currentExam.location.isEmpty {
                        Label(currentExam.location, systemImage: "mappin")
                    }
                    if currentExam.studyStreakDays > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill")
                                .foregroundStyle(.orange)
                            Text("\(currentExam.studyStreakDays)d streak")
                        }
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [urgencyColor.opacity(0.1), urgencyColor.opacity(0.03)],
                startPoint: .top,
                endPoint: .bottom
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private func detailCountdownBlock(value: Int, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(String(format: "%02d", max(value, 0)))
                .font(.system(size: 32, weight: .black, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .foregroundStyle(color)
                .animation(.snappy(duration: 0.3), value: tick)
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Quick Actions

    private var quickActions: some View {
        HStack(spacing: 10) {
            quickActionButton(icon: "clock.badge.checkmark.fill", label: "Log Time", color: .orange) {
                withAnimation(.snappy) { showLogTime.toggle() }
            }
            quickActionButton(icon: "checklist", label: "Topics", color: .blue) {}
            quickActionButton(icon: "chart.line.uptrend.xyaxis", label: "History", color: .purple) {
                withAnimation(.snappy) { showStudyHistory.toggle() }
            }
        }
    }

    private func quickActionButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.body)
                    .foregroundStyle(color)
                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(color.opacity(0.08))
            .clipShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Preparation

    private var preparationSection: some View {
        let progress = currentExam.preparationProgress
        let studied = currentExam.studiedMinutes
        let target = currentExam.targetStudyHours
        let examColor = Color.fromName(currentExam.colorName)

        return VStack(spacing: 14) {
            HStack {
                Text("Study Progress")
                    .font(.headline)
                Spacer()
                Text("\(Int(progress * 100))%")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(examColor)
            }

            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 10)
                    .frame(width: 120, height: 120)
                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(
                        AngularGradient(colors: [examColor.opacity(0.6), examColor], center: .center),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.6), value: progress)
                VStack(spacing: 2) {
                    Text(String(format: "%.1f", studied / 60))
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                    Text("of \(String(format: "%.0f", target))h")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 0) {
                VStack(spacing: 2) {
                    Text("\(Int(studied))")
                        .font(.subheadline.weight(.bold))
                    Text("min studied")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                Rectangle().fill(Color(.separator)).frame(width: 0.5, height: 28)

                VStack(spacing: 2) {
                    Text("\(currentExam.suggestedDailyMinutes)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.blue)
                    Text("min/day goal")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                Rectangle().fill(Color(.separator)).frame(width: 0.5, height: 28)

                VStack(spacing: 2) {
                    Text("\(currentExam.daysUntil)")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.orange)
                    Text("days left")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.top, 4)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    // MARK: - Weekly Chart

    private var weeklyChartSection: some View {
        let data = viewModel.weeklyStudyData(for: currentExam)
        let maxVal = max(data.map(\.minutes).max() ?? 1, 1)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .foregroundStyle(.blue)
                    Text("Weekly Activity")
                        .font(.headline)
                }
                Spacer()
                Text(String(format: "%.0fm", data.reduce(0) { $0 + $1.minutes }))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(Array(data.enumerated()), id: \.offset) { index, item in
                    VStack(spacing: 4) {
                        if item.minutes > 0 {
                            Text("\(Int(item.minutes))")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                item.minutes > 0
                                    ? Color.fromName(currentExam.colorName).gradient
                                    : Color(.tertiarySystemFill).gradient
                            )
                            .frame(height: max(CGFloat(item.minutes / maxVal) * 60, 4))
                        Text(item.day)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(index == data.count - 1 ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 90)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    // MARK: - Confidence

    private var confidenceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Confidence Level")
                .font(.headline)

            HStack(spacing: 6) {
                ForEach(1...5, id: \.self) { level in
                    Button {
                        viewModel.updateConfidence(examId: exam.id, level: level)
                    } label: {
                        let isActive = level <= currentExam.confidenceLevel
                        VStack(spacing: 4) {
                            Image(systemName: confidenceIcon(level))
                                .font(.title3)
                                .foregroundStyle(isActive ? confidenceColor(level) : Color(.tertiaryLabel))
                                .symbolEffect(.bounce, value: currentExam.confidenceLevel)
                            Text(confidenceLabel(level))
                                .font(.system(size: 9, weight: .medium))
                                .foregroundStyle(isActive ? .primary : .tertiary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(isActive ? confidenceColor(level).opacity(0.12) : Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .sensoryFeedback(.selection, trigger: currentExam.confidenceLevel)
    }

    private func confidenceIcon(_ level: Int) -> String {
        switch level {
        case 1: return "face.dashed"
        case 2: return "face.smiling"
        case 3: return "hand.thumbsup.fill"
        case 4: return "star.fill"
        case 5: return "crown.fill"
        default: return "circle"
        }
    }

    private func confidenceColor(_ level: Int) -> Color {
        switch level {
        case 1: return .red
        case 2: return .orange
        case 3: return .yellow
        case 4: return .blue
        case 5: return .green
        default: return .secondary
        }
    }

    private func confidenceLabel(_ level: Int) -> String {
        switch level {
        case 1: return "Lost"
        case 2: return "Shaky"
        case 3: return "OK"
        case 4: return "Good"
        case 5: return "Ready"
        default: return ""
        }
    }

    // MARK: - Topics

    private var topicsSection: some View {
        let topicProgress = currentExam.topics.isEmpty ? 0.0 : currentExam.topicsProgress

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Study Topics")
                    .font(.headline)
                Spacer()
                if !currentExam.topics.isEmpty {
                    HStack(spacing: 4) {
                        Text("\(currentExam.topicsCompletedCount)/\(currentExam.topics.count)")
                            .font(.caption.weight(.bold))
                        CircularProgressView(progress: topicProgress, lineWidth: 3, size: 16)
                    }
                    .foregroundStyle(.secondary)
                }
            }

            if currentExam.topics.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 6) {
                        Image(systemName: "checklist")
                            .font(.title3)
                            .foregroundStyle(.tertiary)
                        Text("Add topics to track your study")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 16)
                    Spacer()
                }
            } else {
                ForEach(currentExam.topics) { topic in
                    HStack(spacing: 12) {
                        Button {
                            withAnimation(.snappy) {
                                viewModel.toggleTopic(examId: exam.id, topicId: topic.id)
                            }
                        } label: {
                            Image(systemName: topic.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(topic.isCompleted ? .green : Color(.tertiaryLabel))
                                .contentTransition(.symbolEffect(.replace))
                        }

                        Text(topic.name)
                            .font(.subheadline)
                            .strikethrough(topic.isCompleted)
                            .foregroundStyle(topic.isCompleted ? .secondary : .primary)

                        Spacer()

                        Button {
                            withAnimation(.snappy) {
                                viewModel.removeTopic(from: exam.id, topicId: topic.id)
                            }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }

            HStack(spacing: 10) {
                TextField("Add a topic...", text: $newTopicName)
                    .font(.subheadline)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { addTopic() }

                Button {
                    addTopic()
                } label: {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                }
                .disabled(newTopicName.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private func addTopic() {
        let trimmed = newTopicName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        withAnimation(.snappy) {
            viewModel.addTopic(to: exam.id, name: trimmed)
        }
        newTopicName = ""
    }

    // MARK: - Notes

    @ViewBuilder
    private var notesSection: some View {
        if !currentExam.notes.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Image(systemName: "note.text")
                        .foregroundStyle(.secondary)
                    Text("Notes")
                        .font(.headline)
                }
                Text(currentExam.notes)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 18))
        }
    }

    // MARK: - Suggestions

    private var suggestionsSection: some View {
        let suggestions = viewModel.studySuggestions(for: currentExam)

        return Group {
            if !suggestions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundStyle(.yellow)
                        Text("Study Tips")
                            .font(.headline)
                    }

                    ForEach(suggestions) { suggestion in
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: suggestion.icon)
                                .font(.body)
                                .foregroundStyle(Color.fromName(suggestion.color))
                                .frame(width: 32, height: 32)
                                .background(Color.fromName(suggestion.color).opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(suggestion.title)
                                    .font(.subheadline.weight(.semibold))
                                Text(suggestion.message)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(Color(.tertiarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 12))
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 18))
            }
        }
    }

    // MARK: - Study Log

    private var studyLogSection: some View {
        VStack(spacing: 12) {
            Button {
                withAnimation(.snappy) { showLogTime.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "clock.badge.checkmark.fill")
                        .font(.body)
                    Text("Log Study Time")
                        .font(.subheadline.weight(.semibold))
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(Color.orange.gradient)
                .foregroundStyle(.white)
                .clipShape(.rect(cornerRadius: 14))
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: showLogTime)

            if showLogTime {
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        ForEach([15, 30, 45, 60, 90], id: \.self) { min in
                            Button {
                                withAnimation(.snappy) {
                                    viewModel.logStudyTime(examId: exam.id, minutes: Double(min))
                                    showLogTime = false
                                }
                            } label: {
                                Text("\(min)m")
                                    .font(.subheadline.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    HStack(spacing: 10) {
                        TextField("Custom min", text: $logMinutes)
                            .font(.subheadline)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.numberPad)
                            .frame(width: 100)

                        TextField("Note (optional)", text: $logNote)
                            .font(.subheadline)
                            .textFieldStyle(.roundedBorder)

                        Button {
                            if let mins = Double(logMinutes), mins > 0 {
                                withAnimation(.snappy) {
                                    viewModel.logStudyTime(examId: exam.id, minutes: mins, note: logNote)
                                    logMinutes = ""
                                    logNote = ""
                                    showLogTime = false
                                }
                            }
                        } label: {
                            Text("Log")
                                .font(.subheadline.weight(.semibold))
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color.orange)
                                .foregroundStyle(.white)
                                .clipShape(.rect(cornerRadius: 10))
                        }
                    }
                }
                .transition(.scale.combined(with: .opacity))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    // MARK: - Study History

    private var studyHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .foregroundStyle(.purple)
                    Text("Study History")
                        .font(.headline)
                }
                Spacer()
                Text("\(currentExam.studyLogs.count) sessions")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            ForEach(currentExam.studyLogs.sorted(by: { $0.date > $1.date }).prefix(showStudyHistory ? 20 : 5)) { log in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color.fromName(currentExam.colorName).gradient)
                        .frame(width: 8, height: 8)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(Int(log.minutes)) minutes")
                            .font(.subheadline.weight(.medium))
                        if !log.note.isEmpty {
                            Text(log.note)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    Text(log.date.formatted(.relative(presentation: .named)))
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                .padding(.vertical, 4)
            }

            if currentExam.studyLogs.count > 5 {
                Button {
                    withAnimation(.snappy) { showStudyHistory.toggle() }
                } label: {
                    Text(showStudyHistory ? "Show Less" : "Show All (\(currentExam.studyLogs.count))")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    // MARK: - Delete

    private var deleteButton: some View {
        Button(role: .destructive) {
            viewModel.deleteExam(exam)
            dismiss()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "trash")
                Text("Delete Exam")
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.red)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.red.opacity(0.08))
            .clipShape(.rect(cornerRadius: 14))
        }
    }
}

// MARK: - Circular Progress

struct CircularProgressView: View {
    let progress: Double
    let lineWidth: CGFloat
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(Color(.tertiarySystemFill), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.green, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Add Exam View

struct AddExamCountdownView: View {
    let viewModel: ExamCountdownViewModel
    let editingExam: Exam?
    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var subjectName: String = ""
    @State private var date: Date = Date().addingTimeInterval(86400 * 7)
    @State private var location: String = ""
    @State private var notes: String = ""
    @State private var targetHours: Double = 10
    @State private var topicsText: String = ""
    @State private var examType: ExamType = .test
    @State private var colorName: String = "blue"

    private let colorOptions: [(name: String, color: Color)] = [
        ("blue", .blue), ("purple", .purple), ("orange", .orange),
        ("green", .green), ("red", .red), ("pink", .pink),
        ("teal", .teal), ("indigo", .indigo), ("mint", .mint), ("cyan", .cyan)
    ]

    init(viewModel: ExamCountdownViewModel, editingExam: Exam? = nil) {
        self.viewModel = viewModel
        self.editingExam = editingExam
        if let e = editingExam {
            _title = State(initialValue: e.title)
            _subjectName = State(initialValue: e.subjectName)
            _date = State(initialValue: e.date)
            _location = State(initialValue: e.location)
            _notes = State(initialValue: e.notes)
            _targetHours = State(initialValue: e.targetStudyHours)
            _examType = State(initialValue: e.examType)
            _colorName = State(initialValue: e.colorName)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Exam Details") {
                    TextField("Exam Title", text: $title)
                    TextField("Subject (optional)", text: $subjectName)
                    TextField("Location (optional)", text: $location)
                }

                Section("Type") {
                    Picker("Exam Type", selection: $examType) {
                        ForEach(ExamType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.icon)
                                .tag(type)
                        }
                    }
                }

                Section("Color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(colorOptions, id: \.name) { option in
                                Button {
                                    colorName = option.name
                                } label: {
                                    Circle()
                                        .fill(option.color.gradient)
                                        .frame(width: 32, height: 32)
                                        .overlay {
                                            if colorName == option.name {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }

                Section("Date & Time") {
                    DatePicker("Exam Date", selection: $date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                }

                Section {
                    HStack {
                        Text("Target Study Hours")
                        Spacer()
                        Text("\(Int(targetHours))h")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.orange)
                            .monospacedDigit()
                    }
                    Slider(value: $targetHours, in: 1...100, step: 1)
                        .tint(.orange)
                } header: {
                    Text("Preparation Goal")
                } footer: {
                    Text("How many total hours you plan to study for this exam.")
                }

                if editingExam == nil {
                    Section {
                        TextField("Enter topics (one per line)", text: $topicsText, axis: .vertical)
                            .lineLimit(3...8)
                    } header: {
                        Text("Study Topics")
                    } footer: {
                        Text("Add topics you need to study, one per line.")
                    }
                }

                Section("Notes") {
                    TextField("Additional notes...", text: $notes, axis: .vertical)
                        .lineLimit(2...5)
                }
            }
            .navigationTitle(editingExam != nil ? "Edit Exam" : "New Exam")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editingExam != nil ? "Save" : "Add") {
                        save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        if let existing = editingExam {
            var updated = existing
            updated.title = title
            updated.subjectName = subjectName
            updated.date = date
            updated.location = location
            updated.notes = notes
            updated.targetStudyHours = targetHours
            updated.examType = examType
            updated.colorName = colorName
            viewModel.updateExam(updated)
        } else {
            let topics = topicsText
                .split(separator: "\n")
                .map { String($0).trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
                .map { ExamTopic(name: $0) }

            let exam = Exam(
                title: title,
                subjectName: subjectName,
                date: date,
                location: location,
                notes: notes,
                topics: topics,
                targetStudyHours: targetHours,
                examType: examType,
                colorName: colorName
            )
            viewModel.addExam(exam)
        }
    }
}
