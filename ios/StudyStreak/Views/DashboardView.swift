import SwiftUI

struct DashboardView: View {
    @Bindable var viewModel: StudyViewModel
    var onQuickStart: (UUID) -> Void = { _ in }
    @State private var streakBounce: Int = 0
    @State private var showFocusScore: Bool = false
    @State private var showCoach: Bool = false
    @State private var showQuickStart: Bool = false
    @State private var appearTrigger: Bool = false
    @State private var showStreakMilestone: Bool = false
    @State private var milestoneStreak: Int = 0
    @State private var showSessionHistory: Bool = false
    @State private var examCountdownVM = ExamCountdownViewModel()
    @State private var showStreakCelebration: Bool = false
    @State private var cardsAppeared: Bool = false
    @Environment(LocalizationManager.self) private var localization

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return localization.localized("greeting.morning")
        case 12..<17: return localization.localized("greeting.afternoon")
        case 17..<22: return localization.localized("greeting.evening")
        default: return localization.localized("greeting.lateNight")
        }
    }

    private var greetingIcon: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "sun.max.fill"
        case 12..<17: return "sun.min.fill"
        case 17..<22: return "moon.haze.fill"
        default: return "moon.stars.fill"
        }
    }

    private var greetingColor: Color {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return .orange
        case 12..<17: return .yellow
        case 17..<22: return .indigo
        default: return .purple
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    greetingHeader

                    if viewModel.isTimerRunning {
                        activeSessionBanner
                            .transition(.asymmetric(insertion: .push(from: .top), removal: .push(from: .bottom)))
                    } else {
                        quickStartSection
                    }

                    if viewModel.sessions.isEmpty && viewModel.subjects.count <= 3 {
                        welcomeCard
                    }

                    streakHeroCard

                    if isDailyGoalReached {
                        goalReachedCard
                            .transition(.asymmetric(insertion: .scale(scale: 0.92).combined(with: .opacity), removal: .opacity))
                    }

                    if let milestone = streakMilestoneMessage {
                        streakMilestoneCard(milestone)
                    }

                    if let nextExam = examCountdownVM.nextExam {
                        examCountdownCard(nextExam)
                    }

                    if let badge = viewModel.nextBadge {
                        nextBadgeCard(badge)
                    }

                    bestStudyTimeCard
                    focusScoreCard
                    aiCoachCard
                    studyMusicCard
                    todayProgressSection

                    if !viewModel.studySuggestions.isEmpty {
                        suggestionsSection
                    }

                    streakHeatmapSection
                    weeklyOverview
                    recentSessionsSection
                    quoteCard
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .refreshable {
                try? await Task.sleep(for: .milliseconds(600))
            }
            .navigationTitle(localization.localized("tab.dashboard"))
            .navigationBarTitleDisplayMode(.large)
            .sheet(isPresented: $showFocusScore) {
                FocusScoreView(viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showCoach) {
                StudyCoachView(viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showSessionHistory) {
                SessionHistoryView(viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6)) {
                    appearTrigger = true
                }
                withAnimation(.spring(duration: 0.8).delay(0.15)) {
                    cardsAppeared = true
                }
            }
            .overlay {
                if showStreakCelebration {
                    StreakCelebrationOverlay(streak: viewModel.currentStreak, isPresented: $showStreakCelebration)
                        .transition(.opacity)
                }
            }
            .animation(.spring, value: showStreakCelebration)
        }
    }

    // MARK: - Greeting

    private var greetingHeader: some View {
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Text(greeting)
                    .font(.system(.title, design: .rounded, weight: .bold))

                let todayMin = Int(viewModel.todayTotalMinutes)
                if todayMin > 0 {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text(localization.localized("greeting.studiedToday").replacingOccurrences(of: "%@", with: "\(todayMin)"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle")
                            .font(.caption)
                            .foregroundStyle(greetingColor)
                            .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.5))
                        Text(localization.localized("greeting.readyToStudy"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Text(Date(), format: .dateTime.weekday(.wide).month(.wide).day())
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            ZStack {
                Circle()
                    .fill(greetingColor.opacity(0.12))
                    .frame(width: 56, height: 56)
                Image(systemName: greetingIcon)
                    .font(.system(size: 26))
                    .foregroundStyle(greetingColor.gradient)
                    .symbolEffect(.breathe.pulse, options: .repeating.speed(0.3))
            }
        }
        .padding(.top, 4)
    }

    // MARK: - Welcome

    private var welcomeCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.title2)
                    .foregroundStyle(.orange)
                    .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.5))
                VStack(alignment: .leading, spacing: 3) {
                    Text(localization.localized("welcome.title"))
                        .font(.headline)
                    Text(localization.localized("welcome.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 10) {
                WelcomeTip(icon: "timer", text: localization.localized("welcome.tip.timer"))
                WelcomeTip(icon: "books.vertical.fill", text: localization.localized("welcome.tip.subjects"))
                WelcomeTip(icon: "flame.fill", text: localization.localized("welcome.tip.streak"))
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [.orange.opacity(0.08), .yellow.opacity(0.04)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.orange.opacity(0.15), lineWidth: 1)
        )
    }

    // MARK: - Streak Milestones

    private var streakMilestoneMessage: (icon: String, message: String, colors: [Color])? {
        let streak = viewModel.currentStreak
        switch streak {
        case 7: return ("🔥", "1 week streak! You're on fire!", [.orange, .red])
        case 14: return ("⚡", "2 weeks strong! Incredible discipline!", [.yellow, .orange])
        case 30: return ("🏆", "30-day streak! You're a study champion!", [.yellow, .orange])
        case 50: return ("💎", "50 days! Legendary commitment!", [.purple, .blue])
        case 100: return ("👑", "100-day streak! Absolute scholar royalty!", [.yellow, .orange])
        default: return nil
        }
    }

    private func streakMilestoneCard(_ milestone: (icon: String, message: String, colors: [Color])) -> some View {
        HStack(spacing: 14) {
            Text(milestone.icon)
                .font(.system(size: 32))

            VStack(alignment: .leading, spacing: 3) {
                Text(localization.localized("streak.milestone"))
                    .font(.caption.weight(.bold))
                    .foregroundStyle(
                        LinearGradient(colors: milestone.colors, startPoint: .leading, endPoint: .trailing)
                    )
                Text(milestone.message)
                    .font(.subheadline.weight(.medium))
            }

            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [milestone.colors[0].opacity(0.1), milestone.colors[1].opacity(0.05)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(milestone.colors[0].opacity(0.2), lineWidth: 1)
        )
    }

    // MARK: - Active Session

    private var activeSessionBanner: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(.orange.opacity(0.15))
                    .frame(width: 48, height: 48)
                Circle()
                    .stroke(.orange.opacity(0.3), lineWidth: 2)
                    .frame(width: 48, height: 48)
                    .scaleEffect(1.1)
                Image(systemName: "timer")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse, options: .repeating)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(localization.localized("dashboard.sessionActive"))
                    .font(.headline)
                if let subject = viewModel.timerSubject {
                    Text(localization.localized("dashboard.studying").replacingOccurrences(of: "%@", with: subject.name))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            let mins = viewModel.timerSeconds / 60
            let secs = viewModel.timerSeconds % 60
            Text(String(format: "%02d:%02d", mins, secs))
                .font(.system(.title2, design: .rounded).bold())
                .monospacedDigit()
                .foregroundStyle(.orange)
                .contentTransition(.numericText())
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [.orange.opacity(0.1), .orange.opacity(0.03)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.orange.opacity(0.25), lineWidth: 1)
        )
    }

    // MARK: - Quick Start

    private var quickStartSection: some View {
        Group {
            if !viewModel.activeSubjects.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(localization.localized("dashboard.quickStart"))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    ScrollView(.horizontal) {
                        HStack(spacing: 12) {
                            ForEach(viewModel.activeSubjects.prefix(5)) { subject in
                                QuickStartChip(subject: subject, viewModel: viewModel) {
                                    onQuickStart(subject.id)
                                }
                            }
                        }
                    }
                    .contentMargins(.horizontal, 0)
                    .scrollIndicators(.hidden)
                }
            }
        }
    }

    // MARK: - Streak Hero

    private var streakHeroCard: some View {
        let streak = viewModel.currentStreak
        let nextMilestone = nextStreakMilestone(for: streak)
        let milestoneProgress = nextMilestone > 0 ? Double(streak) / Double(nextMilestone) : 1.0

        return VStack(spacing: 16) {
            HStack(spacing: 20) {
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemFill), lineWidth: 6)
                        .frame(width: 100, height: 100)

                    Circle()
                        .trim(from: 0, to: cardsAppeared ? milestoneProgress : 0)
                        .stroke(
                            AngularGradient(
                                colors: [.orange, .red, .orange],
                                center: .center
                            ),
                            style: StrokeStyle(lineWidth: 6, lineCap: .round)
                        )
                        .frame(width: 100, height: 100)
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 1.0).delay(0.2), value: cardsAppeared)

                    VStack(spacing: 0) {
                        StreakFlameAnimation(streak: streak)
                            .scaleEffect(0.55)
                            .frame(width: 44, height: 44)
                            .onTapGesture {
                                showStreakCelebration = true
                            }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(streak)")
                            .font(.system(size: 42, weight: .black, design: .rounded))
                            .contentTransition(.numericText())
                        Text(localization.localized("dashboard.dayStreak"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                    }

                    if nextMilestone > streak {
                        HStack(spacing: 4) {
                            Image(systemName: "flag.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.orange)
                            Text("\(nextMilestone - streak) days to \(nextMilestone)-day milestone")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()
            }

            Divider()

            HStack(spacing: 0) {
                DashboardStatPill(icon: "clock.fill", value: String(format: "%.0f", viewModel.todayTotalMinutes), label: localization.localized("dashboard.minToday"), color: .blue)
                Spacer()
                DashboardStatPill(icon: "checkmark.circle.fill", value: "\(viewModel.totalSessions)", label: localization.localized("dashboard.sessions"), color: .green)
                Spacer()
                DashboardStatPill(icon: "trophy.fill", value: "\(viewModel.earnedBadges.count)", label: localization.localized("dashboard.badges"), color: .yellow)
            }
        }
        .padding(18)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 22))
        .onAppear { streakBounce += 1 }
    }

    // MARK: - Daily Goal Reached

    private var totalDailyGoalMinutes: Int {
        viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
    }

    private var isDailyGoalReached: Bool {
        totalDailyGoalMinutes > 0 && Int(viewModel.todayTotalMinutes) >= totalDailyGoalMinutes
    }

    private var goalReachedCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [.green.opacity(0.25), .mint.opacity(0.15)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                Image(systemName: "checkmark.seal.fill")
                    .font(.title2)
                    .foregroundStyle(.green.gradient)
                    .symbolEffect(.bounce, options: .repeating.speed(0.35))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Daily Goal Reached!")
                    .font(.headline)
                    .foregroundStyle(
                        LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
                    )
                Text("\(Int(viewModel.todayTotalMinutes)) of \(totalDailyGoalMinutes) min — keep the streak alive")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "sparkles")
                .font(.title3)
                .foregroundStyle(.green.opacity(0.6))
                .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.5))
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [.green.opacity(0.10), .mint.opacity(0.04)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(.green.opacity(0.2), lineWidth: 1)
        )
        .sensoryFeedback(.success, trigger: isDailyGoalReached)
    }

    private func nextStreakMilestone(for streak: Int) -> Int {
        let milestones = [3, 7, 14, 30, 50, 100, 200, 365]
        return milestones.first(where: { $0 > streak }) ?? streak
    }

    // MARK: - Next Badge

    private func nextBadgeCard(_ badge: Badge) -> some View {
        let progress = badgeProgress(for: badge)
        let badgeColor = badgeAccentColor(for: badge.type)

        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                    .frame(width: 50, height: 50)

                Circle()
                    .trim(from: 0, to: cardsAppeared ? progress : 0)
                    .stroke(badgeColor.gradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(duration: 0.8).delay(0.3), value: cardsAppeared)

                Image(systemName: badge.iconName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(badgeColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text("Next Badge")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(badgeColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(badgeColor.opacity(0.12))
                        .clipShape(Capsule())
                }
                Text(badge.name)
                    .font(.subheadline.weight(.semibold))
                Text(badge.description)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private func badgeProgress(for badge: Badge) -> Double {
        let current: Double
        switch badge.type {
        case .streak: current = Double(viewModel.currentStreak)
        case .totalHours: current = viewModel.totalStudyHours
        case .sessions: current = Double(viewModel.totalSessions)
        case .subjects: current = Double(viewModel.uniqueSubjectsStudied)
        }
        return min(current / Double(badge.requirement), 1.0)
    }

    private func badgeAccentColor(for type: Badge.BadgeType) -> Color {
        switch type {
        case .streak: return .orange
        case .totalHours: return .blue
        case .sessions: return .green
        case .subjects: return .purple
        }
    }

    // MARK: - Focus Score

    private var focusScoreCard: some View {
        let score = viewModel.focusScore
        return Button {
            showFocusScore = true
        } label: {
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemFill), lineWidth: 5)
                        .frame(width: 56, height: 56)

                    Circle()
                        .trim(from: 0, to: Double(score.totalScore) / 100.0)
                        .stroke(
                            focusScoreAccent(for: score.grade).gradient,
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .frame(width: 56, height: 56)
                        .rotationEffect(.degrees(-90))

                    Text("\(score.totalScore)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(localization.localized("dashboard.focusScore"))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    HStack(spacing: 4) {
                        Image(systemName: score.grade.iconName)
                            .font(.caption2)
                            .foregroundStyle(focusScoreAccent(for: score.grade))
                        Text(score.grade.label)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                HStack(spacing: 6) {
                    FocusScoreDot(label: "S", value: score.dailyStudyScore, max: 40, color: .orange)
                    FocusScoreDot(label: "C", value: score.consistencyScore, max: 35, color: .blue)
                    FocusScoreDot(label: "B", value: score.breakDisciplineScore, max: 25, color: .green)
                }

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: showFocusScore)
    }

    // MARK: - Exam Countdown

    private func examCountdownCard(_ exam: Exam) -> some View {
        let urgency = exam.urgencyLevel
        let urgencyColor = Color.fromName(urgency.color)

        return NavigationLink {
            ExamCountdownView()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                        .frame(width: 50, height: 50)

                    Circle()
                        .trim(from: 0, to: exam.preparationProgress)
                        .stroke(urgencyColor.gradient, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 50, height: 50)
                        .rotationEffect(.degrees(-90))

                    VStack(spacing: 0) {
                        Text("\(exam.daysUntil)")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        Text("days")
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: urgency.icon)
                            .font(.caption2)
                            .foregroundStyle(urgencyColor)
                        Text(exam.title)
                            .font(.headline)
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                    }

                    HStack(spacing: 8) {
                        Text(exam.date.formatted(date: .abbreviated, time: .omitted))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        if !exam.subjectName.isEmpty {
                            Text("•")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                            Text(exam.subjectName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(urgency.label)
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(urgencyColor)
                        .clipShape(Capsule())

                    Text("\(Int(exam.preparationProgress * 100))% prep")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(14)
            .background(
                LinearGradient(
                    colors: [urgencyColor.opacity(0.06), .clear],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(urgencyColor.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Best Study Time

    private var bestStudyTimeCard: some View {
        let hasData = viewModel.bestStudyTimeWindow != nil

        return VStack(spacing: 0) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: hasData ? [.indigo.opacity(0.2), .purple.opacity(0.15)] : [Color(.tertiarySystemFill), Color(.tertiarySystemFill)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)

                    Image(systemName: viewModel.bestStudyTimeIcon)
                        .font(.title3)
                        .foregroundStyle(
                            hasData
                            ? AnyShapeStyle(LinearGradient(colors: [.indigo, .purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                            : AnyShapeStyle(.tertiary)
                        )
                        .symbolEffect(.pulse, options: .repeating.speed(0.3), isActive: hasData)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Best Study Time")
                        .font(.headline)

                    if hasData {
                        Text("You focus best around \(viewModel.bestStudyTimeFormatted)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Complete more sessions to discover your peak time")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    }
                }

                Spacer()
            }
            .padding(16)

            if hasData {
                Divider().padding(.horizontal, 16)

                HStack(spacing: 0) {
                    BestTimeStatPill(
                        icon: "clock.fill",
                        label: "Peak Window",
                        value: viewModel.bestStudyTimeFormatted,
                        color: .indigo
                    )

                    Divider().frame(height: 36)

                    BestTimeStatPill(
                        icon: "sparkles",
                        label: "Period",
                        value: viewModel.bestStudyTimePeriod,
                        color: .purple
                    )

                    Divider().frame(height: 36)

                    BestTimeStatPill(
                        icon: "timer",
                        label: "Avg Session",
                        value: String(format: "%.0fm", viewModel.bestStudyTimeWindow?.avgMinutes ?? 0),
                        color: .orange
                    )
                }
                .padding(.vertical, 12)
            }

            if hasData {
                Divider().padding(.horizontal, 16)
                StudyTimeHeatstrip(viewModel: viewModel)
                    .padding(16)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private func focusScoreAccent(for grade: FocusScore.Grade) -> Color {
        switch grade {
        case .elite: return .orange
        case .strong: return .blue
        case .building: return .green
        case .developing: return .teal
        case .starting: return .secondary
        }
    }

    // MARK: - AI Coach

    private var aiCoachCard: some View {
        Button {
            showCoach = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange.opacity(0.2), .purple.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)

                    Image(systemName: "brain.head.profile.fill")
                        .font(.title3)
                        .foregroundStyle(
                            LinearGradient(colors: [.orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(localization.localized("dashboard.aiCoach"))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(coachSubtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var coachSubtitle: String {
        if let weak = viewModel.weakestSubject, viewModel.totalHoursThisWeek(for: weak) < 0.5 {
            return localization.localized("coach.needsAttention").replacingOccurrences(of: "%@", with: weak.name)
        } else if viewModel.focusScore.totalScore < 50 {
            return localization.localized("coach.boostFocus")
        } else {
            return localization.localized("coach.getAdvice")
        }
    }

    // MARK: - Study Music

    private var studyMusicCard: some View {
        NavigationLink {
            MusicView()
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.pink.opacity(0.2), .indigo.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 48, height: 48)

                    Image(systemName: "headphones")
                        .font(.title3)
                        .foregroundStyle(
                            LinearGradient(colors: [.pink, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.3))
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(localization.localized("more.music"))
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("Focus sounds & playlists")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Today Progress

    private var todayProgressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(localization.localized("dashboard.todayProgress"))
                    .font(.title3.bold())
                Spacer()
                let totalGoal = viewModel.subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
                if totalGoal > 0 {
                    let pct = min(viewModel.todayTotalMinutes / Double(totalGoal), 1.0) * 100
                    Text(String(format: "%.0f%%", pct))
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(pct >= 100 ? Color.green : Color.orange)
                        .clipShape(Capsule())
                }
            }

            if viewModel.subjects.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "books.vertical")
                            .font(.title2)
                            .foregroundStyle(.tertiary)
                        Text(localization.localized("dashboard.addSubjects"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 24)
                    Spacer()
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            } else {
                VStack(spacing: 2) {
                    ForEach(viewModel.subjects) { subject in
                        DashboardSubjectRow(
                            subject: subject,
                            minutes: viewModel.todayMinutes(for: subject),
                            progress: viewModel.todayProgress(for: subject)
                        )
                    }
                }
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    // MARK: - Suggestions

    private var suggestionsSection: some View {
        let suggestions = viewModel.studySuggestions
        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "lightbulb.fill")
                    .foregroundStyle(.yellow)
                Text(localization.localized("dashboard.smartSuggestions"))
                    .font(.title3.bold())
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(Array(suggestions.prefix(5))) { suggestion in
                        DashboardSuggestionCard(suggestion: suggestion)
                    }
                }
            }
            .contentMargins(.horizontal, 0)
        }
    }

    // MARK: - Streak Heatmap

    private var streakHeatmapSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(localization.localized("dashboard.studyActivity"))
                    .font(.title3.bold())
                Spacer()
                NavigationLink {
                    StudyHeatmapView(viewModel: viewModel)
                } label: {
                    HStack(spacing: 4) {
                        Text(localization.localized("dashboard.consistency").replacingOccurrences(of: "%@", with: "\(Int(viewModel.consistencyPercentage))%"))
                            .font(.caption)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
                }
            }

            NavigationLink {
                StudyHeatmapView(viewModel: viewModel)
            } label: {
                StreakHeatmapGrid(viewModel: viewModel)
                    .padding(16)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Weekly Overview

    private var weeklyOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(localization.localized("dashboard.thisWeek"))
                    .font(.title3.bold())
                Spacer()
                let weekHours = viewModel.weekData().reduce(0.0) { $0 + $1.minutes } / 60.0
                Text(localization.localized("dashboard.totalHours").replacingOccurrences(of: "%@", with: String(format: "%.1fh", weekHours)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
            }

            let data = viewModel.weekData()
            let maxMinutes = max(data.map(\.minutes).max() ?? 1, 1)

            HStack(alignment: .bottom, spacing: 8) {
                ForEach(data, id: \.date) { item in
                    let isToday = Calendar.current.isDateInToday(item.date)
                    VStack(spacing: 6) {
                        Text(String(format: "%.0f", item.minutes))
                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                            .foregroundStyle(isToday ? .orange : .secondary)

                        RoundedRectangle(cornerRadius: 6)
                            .fill(
                                item.minutes > 0
                                ? LinearGradient(colors: isToday ? [.orange, .red.opacity(0.8)] : [.orange.opacity(0.4), .orange.opacity(0.65)], startPoint: .bottom, endPoint: .top)
                                : LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .bottom, endPoint: .top)
                            )
                            .frame(height: cardsAppeared ? max(CGFloat(item.minutes / maxMinutes) * 90, 6) : 6)
                            .animation(.spring(duration: 0.6).delay(0.05 * Double(data.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: item.date) }) ?? 0)), value: cardsAppeared)

                        Text(dayAbbreviation(item.date))
                            .font(.caption2)
                            .foregroundStyle(isToday ? .orange : .secondary)
                            .fontWeight(isToday ? .bold : .regular)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 130)
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }

    // MARK: - Recent Sessions

    private var recentSessionsSection: some View {
        let recentSessions = viewModel.sessions
            .sorted { $0.date > $1.date }
            .prefix(3)

        return Group {
            if !recentSessions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(localization.localized("dashboard.recentSessions"))
                            .font(.title3.bold())
                        Spacer()
                        Button {
                            showSessionHistory = true
                        } label: {
                            Text(localization.localized("dashboard.seeAll"))
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.orange)
                        }
                    }

                    VStack(spacing: 0) {
                        ForEach(Array(recentSessions.enumerated()), id: \.element.id) { index, session in
                            if index > 0 {
                                Divider().padding(.leading, 56)
                            }
                            RecentSessionRow(session: session, viewModel: viewModel)
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                }
            }
        }
    }

    // MARK: - Quote

    private var quoteCard: some View {
        let quote = MotivationalQuote.dailyQuote
        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "quote.opening")
                    .font(.title3)
                    .foregroundStyle(.orange.opacity(0.5))

                Text(quote.text)
                    .font(.subheadline)
                    .italic()
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("— \(quote.author)")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [.orange.opacity(0.04), .clear],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private func dayAbbreviation(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return String(formatter.string(from: date).prefix(2))
    }
}

// MARK: - Quick Start Chip

private struct QuickStartChip: View {
    let subject: Subject
    let viewModel: StudyViewModel
    let onTap: () -> Void

    private var color: Color { Color.fromName(subject.colorName) }
    private var progress: Double { viewModel.todayProgress(for: subject) }

    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .stroke(Color(.quaternarySystemFill), lineWidth: 3)
                        .frame(width: 52, height: 52)

                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(color.gradient, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .frame(width: 52, height: 52)
                        .rotationEffect(.degrees(-90))

                    Image(systemName: subject.iconName)
                        .font(.body.weight(.medium))
                        .foregroundStyle(color)
                }

                Text(subject.name)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 76)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: progress)
    }
}

// MARK: - Streak Heatmap

private struct StreakHeatmapGrid: View {
    @Environment(LocalizationManager.self) private var localization
    let viewModel: StudyViewModel

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)

    private var last28Days: [(date: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<28).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (date: date, minutes: viewModel.minutesForDate(date))
        }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(["M", "T", "W", "T", "F", "S", "S"], id: \.self) { day in
                    Text(day)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(last28Days, id: \.date) { item in
                    let intensity = heatmapIntensity(minutes: item.minutes)
                    let isToday = Calendar.current.isDateInToday(item.date)
                    RoundedRectangle(cornerRadius: 4)
                        .fill(intensity > 0 ? Color.orange.opacity(intensity) : Color(.quaternarySystemFill))
                        .frame(height: 24)
                        .overlay {
                            if isToday {
                                RoundedRectangle(cornerRadius: 4)
                                    .strokeBorder(.orange, lineWidth: 1.5)
                            }
                        }
                }
            }

            HStack(spacing: 4) {
                Text(localization.localized("dashboard.less"))
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                ForEach([0.0, 0.2, 0.4, 0.7, 1.0], id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(level > 0 ? Color.orange.opacity(level) : Color(.quaternarySystemFill))
                        .frame(width: 12, height: 12)
                }
                Text(localization.localized("dashboard.more"))
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                Spacer()
            }
        }
    }

    private func heatmapIntensity(minutes: Double) -> Double {
        if minutes <= 0 { return 0 }
        if minutes < 15 { return 0.2 }
        if minutes < 30 { return 0.4 }
        if minutes < 60 { return 0.7 }
        return 1.0
    }
}

// MARK: - Recent Session Row

private struct RecentSessionRow: View {
    let session: StudySession
    let viewModel: StudyViewModel

    var body: some View {
        HStack(spacing: 12) {
            if let subject = viewModel.subject(for: session.subjectId) {
                Image(systemName: subject.iconName)
                    .font(.caption)
                    .foregroundStyle(Color.fromName(subject.colorName))
                    .frame(width: 34, height: 34)
                    .background(Color.fromName(subject.colorName).opacity(0.12))
                    .clipShape(.rect(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 2) {
                    Text(subject.name)
                        .font(.subheadline.weight(.medium))
                    Text(session.date, style: .relative)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            Text("\(Int(session.durationMinutes))m")
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.orange)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

// MARK: - Stat Pill

private struct DashboardStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Focus Score Dot

private struct FocusScoreDot: View {
    let label: String
    let value: Double
    let max: Double
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 3)
                    .frame(width: 28, height: 28)
                Circle()
                    .trim(from: 0, to: value / max)
                    .stroke(color.gradient, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .frame(width: 28, height: 28)
                    .rotationEffect(.degrees(-90))
            }
            Text(label)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.tertiary)
        }
    }
}

// MARK: - Suggestion Card

private struct DashboardSuggestionCard: View {
    let suggestion: StudySuggestion

    private var accentColor: Color {
        Color.fromName(suggestion.colorName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: suggestion.iconName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 28, height: 28)
                    .background(accentColor.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 7))

                Text(suggestion.title)
                    .font(.subheadline.bold())
                    .foregroundStyle(accentColor)
            }

            Text(suggestion.message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(width: 210, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Best Time Stat Pill

private struct BestTimeStatPill: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.weight(.bold))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Study Time Heatstrip

private struct StudyTimeHeatstrip: View {
    let viewModel: StudyViewModel

    var body: some View {
        let data = viewModel.hourlyProductivityData
        let maxMinutes = data.map(\.totalMinutes).max() ?? 1
        let peakHour = viewModel.bestStudyTimeWindow?.startHour

        VStack(alignment: .leading, spacing: 8) {
            Text("Activity by Hour")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 2) {
                ForEach(0..<24, id: \.self) { hour in
                    let minutesForHour = data.first(where: { $0.hour == hour })?.totalMinutes ?? 0
                    let intensity = maxMinutes > 0 ? minutesForHour / maxMinutes : 0
                    let isPeak = peakHour != nil && (hour == peakHour! || hour == (peakHour! + 1) % 24)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(
                            isPeak
                            ? Color.indigo.opacity(max(intensity, 0.4))
                            : (intensity > 0 ? Color.purple.opacity(intensity * 0.7) : Color(.quaternarySystemFill))
                        )
                        .frame(height: 20)
                        .overlay {
                            if isPeak && intensity > 0 {
                                RoundedRectangle(cornerRadius: 2)
                                    .strokeBorder(.indigo, lineWidth: 1)
                            }
                        }
                }
            }

            HStack {
                Text("12 AM")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                Spacer()
                Text("6 AM")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                Spacer()
                Text("12 PM")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                Spacer()
                Text("6 PM")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
                Spacer()
                Text("12 AM")
                    .font(.system(size: 8))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

// MARK: - Welcome Tip

private struct WelcomeTip: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.orange)
                .frame(width: 24, height: 24)
                .background(.orange.opacity(0.12))
                .clipShape(.rect(cornerRadius: 6))
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}

// MARK: - Subject Row

private struct DashboardSubjectRow: View {
    let subject: Subject
    let minutes: Double
    let progress: Double

    private var subjectColor: Color { Color.fromName(subject.colorName) }

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 2.5)
                    .frame(width: 36, height: 36)

                Circle()
                    .trim(from: 0, to: progress)
                    .stroke(subjectColor.gradient, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .frame(width: 36, height: 36)
                    .rotationEffect(.degrees(-90))

                Image(systemName: subject.iconName)
                    .font(.system(size: 12))
                    .foregroundStyle(subjectColor)
            }

            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(subject.name)
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Text("\(Int(minutes))/\(subject.dailyGoalMinutes)m")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(subjectColor.gradient)
                            .frame(width: geo.size.width * min(progress, 1.0))
                            .animation(.spring(duration: 0.5), value: progress)
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
