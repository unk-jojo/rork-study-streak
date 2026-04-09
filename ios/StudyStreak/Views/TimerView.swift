import SwiftUI
import Combine

struct TimerView: View {
    @Bindable var viewModel: StudyViewModel
    @Binding var quickStartSubjectId: UUID?
    @State private var selectedSubjectId: UUID?
    @State private var pulseAnimation: Bool = false
    @State private var showSettings: Bool = false
    @State private var phaseChangeTrigger: Int = 0
    @State private var showSessionSummary: Bool = false
    @State private var showAppBlocker: Bool = false
    @State private var appBlocker = AppBlockerService.shared
    @State private var showBreakActivities: Bool = false
    @State private var showSavePreset: Bool = false
    @State private var timerCompleteTrigger: Int = 0
    @State private var glowPhase: Bool = false
    @State private var showCompletion: Bool = false
    @State private var completedSessionMinutes: Int = 0
    @State private var completedSubjectName: String = ""
    @State private var completedSubjectColor: String = "orange"
    @State private var completedSubjectIcon: String = "book.fill"
    @State private var completedNewBadge: Badge?
    @State private var extendTrigger: Int = 0
    @State private var pauseBlinkVisible: Bool = true
    @State private var showExtendMenu: Bool = false
    @State private var milestoneReached: Int = 0
    @State private var ringRotation: Double = 0
    @State private var breatheScale: CGFloat = 1.0

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                    .ignoresSafeArea()

                if showCompletion {
                    SessionCompletionView(
                        subjectName: completedSubjectName,
                        subjectColor: completedSubjectColor,
                        subjectIcon: completedSubjectIcon,
                        durationMinutes: completedSessionMinutes,
                        streak: viewModel.currentStreak,
                        newBadge: completedNewBadge,
                        onDismiss: {
                            withAnimation(.smooth(duration: 0.4)) {
                                showCompletion = false
                            }
                        }
                    )
                    .transition(.opacity.combined(with: .scale(scale: 0.95)))
                    .zIndex(10)
                }

                ScrollView {
                    VStack(spacing: 0) {
                        modePicker
                            .padding(.top, 12)

                        if !viewModel.isTimerRunning {
                            greetingHeader
                                .padding(.top, 16)
                        }

                        timerDisplay
                            .padding(.top, viewModel.isTimerRunning ? 20 : 16)

                        if viewModel.isTimerRunning {
                            dailyGoalProgressBar
                                .padding(.top, 16)
                        }

                        if viewModel.timerMode == .pomodoro && viewModel.isTimerRunning {
                            pomodoroInfo
                                .padding(.top, 16)
                        }

                        if viewModel.timerMode == .timer && viewModel.isTimerRunning {
                            customTimerInfo
                                .padding(.top, 16)
                        }

                        if viewModel.isTimerRunning {
                            sessionStatsBar
                                .padding(.top, 12)
                        }

                        if !viewModel.isTimerRunning {
                            if viewModel.timerMode == .timer {
                                presetPicker
                                    .padding(.top, 24)
                            }
                            subjectPicker
                                .padding(.top, 20)
                        }

                        controlButtons
                            .padding(.top, 28)
                            .padding(.bottom, 24)
                    }
                    .padding(.horizontal)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
                .opacity(showCompletion ? 0 : 1)

                if viewModel.isDeepFocusEnabled && viewModel.isTimerRunning {
                    deepFocusOverlay
                }
            }
            .navigationTitle("Study Timer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.body.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .disabled(viewModel.isTimerRunning)
                }
            }
            .sheet(isPresented: $showSettings) {
                PomodoroSettingsSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showSessionSummary) {
                SessionSummarySheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $showAppBlocker) {
                AppBlockerView()
            }
            .sheet(isPresented: $showSavePreset) {
                SavePresetSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showBreakActivities) {
                BreakActivitiesView(
                    isLongBreak: viewModel.pomodoroPhase == .longBreak,
                    onDismiss: {
                        showBreakActivities = false
                    }
                )
                .presentationDetents([.large])
                .interactiveDismissDisabled()
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            let oldPhase = viewModel.pomodoroPhase
            let wasRunning = viewModel.isTimerRunning
            let preTickSubjectName = viewModel.timerSubject?.name ?? "Study"
            let preTickSubjectColor = viewModel.timerSubject?.colorName ?? "orange"
            let preTickSubjectIcon = viewModel.timerSubject?.iconName ?? "book.fill"
            let preTickMinutes = max(viewModel.timerSeconds / 60, 1)

            viewModel.tickTimer()

            if viewModel.isTimerRunning && !viewModel.isSessionPaused {
                let mins = viewModel.timerSeconds / 60
                if mins > 0 && mins % 10 == 0 && milestoneReached != mins {
                    milestoneReached = mins
                }
            }

            if viewModel.pomodoroPhase != oldPhase {
                phaseChangeTrigger += 1
                if viewModel.timerMode == .pomodoro &&
                   (viewModel.pomodoroPhase == .shortBreak || viewModel.pomodoroPhase == .longBreak) {
                    showBreakActivities = true
                }
            }
            if wasRunning && !viewModel.isTimerRunning && !showCompletion {
                timerCompleteTrigger += 1
                completedSessionMinutes = preTickMinutes
                completedSubjectName = preTickSubjectName
                completedSubjectColor = preTickSubjectColor
                completedSubjectIcon = preTickSubjectIcon
                completedNewBadge = nil
                withAnimation(.smooth(duration: 0.5)) {
                    showCompletion = true
                }
            }
        }
        .sensoryFeedback(.success, trigger: phaseChangeTrigger)
        .sensoryFeedback(.success, trigger: timerCompleteTrigger)
        .sensoryFeedback(.impact(weight: .light), trigger: milestoneReached)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: extendTrigger)
        .onChange(of: quickStartSubjectId) { _, newValue in
            if let subjectId = newValue, !viewModel.isTimerRunning {
                selectedSubjectId = subjectId
                quickStartSubjectId = nil
            }
        }
        .onChange(of: viewModel.isSessionPaused) { _, isPaused in
            if isPaused {
                withAnimation(.easeInOut(duration: 0.6).repeatForever(autoreverses: true)) {
                    pauseBlinkVisible = false
                }
            } else {
                withAnimation(.default) {
                    pauseBlinkVisible = true
                }
            }
        }
    }

    // MARK: - Greeting

    private var greetingHeader: some View {
        VStack(spacing: 4) {
            Text(timeOfDayGreeting)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(motivationalTagline)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .transition(.opacity)
    }

    private var timeOfDayGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good Morning"
        case 12..<17: return "Good Afternoon"
        case 17..<21: return "Good Evening"
        default: return "Late Night"
        }
    }

    private var motivationalTagline: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Start your day with focus"
        case 12..<17: return "Keep the momentum going"
        case 17..<21: return "Finish strong today"
        default: return "Burning the midnight oil"
        }
    }

    // MARK: - Background

    private var backgroundGradient: some View {
        Group {
            if viewModel.isTimerRunning {
                timerRunningBackground
            } else {
                Color(.systemGroupedBackground)
            }
        }
        .animation(.smooth(duration: 0.8), value: viewModel.pomodoroPhase)
        .animation(.smooth(duration: 0.8), value: viewModel.isTimerRunning)
    }

    private var timerRunningBackground: some View {
        Group {
            if viewModel.isSessionPaused {
                Color(.systemGroupedBackground)
            } else if viewModel.timerMode == .timer {
                MeshGradient(
                    width: 3, height: 3,
                    points: [
                        [0, 0], [0.5, 0], [1, 0],
                        [0, 0.5], [0.5, 0.5], [1, 0.5],
                        [0, 1], [0.5, 1], [1, 1]
                    ],
                    colors: [
                        .blue.opacity(0.1), .indigo.opacity(0.06), .purple.opacity(0.08),
                        .clear, .blue.opacity(0.04), .clear,
                        .clear, .clear, .clear
                    ]
                )
            } else {
                switch viewModel.pomodoroPhase {
                case .focus:
                    MeshGradient(
                        width: 3, height: 3,
                        points: [
                            [0, 0], [0.5, 0], [1, 0],
                            [0, 0.5], [0.5, 0.5], [1, 0.5],
                            [0, 1], [0.5, 1], [1, 1]
                        ],
                        colors: [
                            .orange.opacity(0.12), .red.opacity(0.06), .orange.opacity(0.08),
                            .clear, .orange.opacity(0.04), .clear,
                            .clear, .clear, .clear
                        ]
                    )
                case .shortBreak, .longBreak:
                    MeshGradient(
                        width: 3, height: 3,
                        points: [
                            [0, 0], [0.5, 0], [1, 0],
                            [0, 0.5], [0.5, 0.5], [1, 0.5],
                            [0, 1], [0.5, 1], [1, 1]
                        ],
                        colors: [
                            .green.opacity(0.1), .mint.opacity(0.06), .teal.opacity(0.08),
                            .clear, .green.opacity(0.04), .clear,
                            .clear, .clear, .clear
                        ]
                    )
                case .idle:
                    Color(.systemGroupedBackground)
                }
            }
        }
    }

    // MARK: - Mode Picker

    private var modePicker: some View {
        HStack(spacing: 4) {
            ForEach(TimerMode.allCases, id: \.self) { mode in
                Button {
                    guard !viewModel.isTimerRunning else { return }
                    withAnimation(.snappy(duration: 0.3)) {
                        viewModel.timerMode = mode
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: modeIcon(for: mode))
                            .font(.system(size: 11, weight: .semibold))
                        Text(mode.rawValue)
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        viewModel.timerMode == mode
                        ? accentColor.opacity(0.15)
                        : Color.clear
                    )
                    .foregroundStyle(viewModel.timerMode == mode ? accentColor : .secondary)
                    .clipShape(Capsule())
                }
                .disabled(viewModel.isTimerRunning)
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    private func modeIcon(for mode: TimerMode) -> String {
        switch mode {
        case .stopwatch: return "stopwatch.fill"
        case .timer: return "timer"
        case .pomodoro: return "brain.head.profile.fill"
        }
    }

    // MARK: - Timer Display

    private var timerDisplay: some View {
        VStack(spacing: 16) {
            if viewModel.timerMode == .pomodoro && viewModel.isTimerRunning {
                phaseLabel
            }

            if viewModel.timerMode == .timer && viewModel.isTimerRunning {
                customTimerPhaseLabel
            }

            ZStack {
                outerGlowRing

                Circle()
                    .stroke(Color(.quaternarySystemFill), lineWidth: 8)
                    .frame(width: 260, height: 260)

                if viewModel.timerMode == .pomodoro {
                    pomodoroRing
                } else if viewModel.timerMode == .timer {
                    customTimerRing
                } else if let subject = viewModel.timerSubject {
                    stopwatchRing(subject: subject)
                }

                if viewModel.isTimerRunning && !viewModel.isSessionPaused {
                    breathingPulse
                }

                timerText
                    .opacity(viewModel.isSessionPaused ? (pauseBlinkVisible ? 1 : 0.3) : 1)
            }
            .scaleEffect(breatheScale)
            .onAppear {
                if viewModel.isTimerRunning && !viewModel.isSessionPaused {
                    startBreathing()
                }
            }
            .onChange(of: viewModel.isTimerRunning) { _, running in
                if running { startBreathing() } else { stopBreathing() }
            }
            .onChange(of: viewModel.isSessionPaused) { _, paused in
                if paused { stopBreathing() } else { startBreathing() }
            }

            if viewModel.isTimerRunning && viewModel.timerMode == .pomodoro {
                sessionDotsIndicator
            }
        }
    }

    private func startBreathing() {
        withAnimation(.easeInOut(duration: 3).repeatForever(autoreverses: true)) {
            breatheScale = 1.015
        }
    }

    private func stopBreathing() {
        withAnimation(.easeOut(duration: 0.3)) {
            breatheScale = 1.0
        }
    }

    private var outerGlowRing: some View {
        ZStack {
            ForEach(0..<60, id: \.self) { index in
                let isMajor = index % 5 == 0
                Capsule()
                    .fill(isMajor ? Color(.tertiaryLabel) : Color(.quaternaryLabel))
                    .frame(width: isMajor ? 2 : 1, height: isMajor ? 10 : 5)
                    .offset(y: -142)
                    .rotationEffect(.degrees(Double(index) * 6))
            }
        }
        .frame(width: 284, height: 284)
        .opacity(viewModel.isTimerRunning ? 0.5 : 0.25)
    }

    private var breathingPulse: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [accentColor.opacity(0.1), accentColor.opacity(0.02), .clear],
                    center: .center,
                    startRadius: 60,
                    endRadius: 130
                )
            )
            .frame(width: 260, height: 260)
            .opacity(glowPhase ? 1 : 0.4)
            .animation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true), value: glowPhase)
            .onAppear { glowPhase = true }
    }

    private var pomodoroRing: some View {
        ZStack {
            pomodoroSegmentRings
                .frame(width: 260, height: 260)

            Circle()
                .trim(from: 0, to: viewModel.pomodoroProgress)
                .stroke(
                    AngularGradient(
                        colors: [pomodoroPhaseColor.opacity(0.4), pomodoroPhaseColor, pomodoroPhaseColor],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * viewModel.pomodoroProgress)
                    ),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .frame(width: 260, height: 260)
                .rotationEffect(.degrees(-90))
                .animation(.smooth, value: viewModel.pomodoroRemainingSeconds)
                .opacity(viewModel.isSessionPaused ? 0.4 : 1)
                .shadow(color: pomodoroPhaseColor.opacity(viewModel.isSessionPaused ? 0 : 0.3), radius: 8)

            if viewModel.isTimerRunning && !viewModel.isSessionPaused {
                progressDot(progress: viewModel.pomodoroProgress, color: pomodoroPhaseColor)
            }
        }
    }

    private var customTimerRing: some View {
        ZStack {
            Circle()
                .trim(from: 0, to: viewModel.customTimerProgress)
                .stroke(
                    AngularGradient(
                        colors: [Color.blue.opacity(0.4), Color.indigo, Color.blue],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * viewModel.customTimerProgress)
                    ),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .frame(width: 260, height: 260)
                .rotationEffect(.degrees(-90))
                .animation(.smooth, value: viewModel.customTimerRemainingSeconds)
                .opacity(viewModel.isSessionPaused ? 0.4 : 1)
                .shadow(color: Color.blue.opacity(viewModel.isSessionPaused ? 0 : 0.3), radius: 8)

            if viewModel.isTimerRunning && !viewModel.isSessionPaused {
                progressDot(progress: viewModel.customTimerProgress, color: .blue)
            }
        }
    }

    private func stopwatchRing(subject: Subject) -> some View {
        let progress = stopwatchProgress(for: subject)
        let color = Color.fromName(subject.colorName)
        return ZStack {
            Circle()
                .trim(from: 0, to: progress)
                .stroke(
                    AngularGradient(
                        colors: [color.opacity(0.4), color, color],
                        center: .center,
                        startAngle: .degrees(0),
                        endAngle: .degrees(360 * progress)
                    ),
                    style: StrokeStyle(lineWidth: 10, lineCap: .round)
                )
                .frame(width: 260, height: 260)
                .rotationEffect(.degrees(-90))
                .animation(.smooth, value: viewModel.timerSeconds)
                .opacity(viewModel.isSessionPaused ? 0.4 : 1)
                .shadow(color: color.opacity(viewModel.isSessionPaused ? 0 : 0.3), radius: 8)

            if viewModel.isTimerRunning && !viewModel.isSessionPaused && progress > 0.01 {
                progressDot(progress: progress, color: color)
            }
        }
    }

    private func progressDot(progress: Double, color: Color) -> some View {
        Circle()
            .fill(.white)
            .frame(width: 14, height: 14)
            .shadow(color: color.opacity(0.6), radius: 6, x: 0, y: 0)
            .overlay(
                Circle()
                    .fill(color.opacity(0.3))
                    .frame(width: 22, height: 22)
            )
            .offset(y: -130)
            .rotationEffect(.degrees(360 * progress - 90))
            .animation(.smooth, value: progress)
    }

    private var timerText: some View {
        VStack(spacing: 6) {
            if viewModel.isTimerRunning {
                statusIndicator
            }

            if viewModel.timerMode == .pomodoro {
                let mins = viewModel.pomodoroRemainingSeconds / 60
                let secs = viewModel.pomodoroRemainingSeconds % 60
                Text(String(format: "%02d:%02d", mins, secs))
                    .font(.system(size: 56, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: viewModel.pomodoroRemainingSeconds)
            } else if viewModel.timerMode == .timer {
                let mins = viewModel.customTimerRemainingSeconds / 60
                let secs = viewModel.customTimerRemainingSeconds % 60
                Text(String(format: "%02d:%02d", mins, secs))
                    .font(.system(size: 56, weight: .thin, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: viewModel.customTimerRemainingSeconds)
            } else {
                let hours = viewModel.timerSeconds / 3600
                let minutes = (viewModel.timerSeconds % 3600) / 60
                let seconds = viewModel.timerSeconds % 60
                if hours > 0 {
                    Text(String(format: "%d:%02d:%02d", hours, minutes, seconds))
                        .font(.system(size: 48, weight: .thin, design: .rounded))
                        .monospacedDigit()
                } else {
                    Text(String(format: "%02d:%02d", minutes, seconds))
                        .font(.system(size: 56, weight: .thin, design: .rounded))
                        .monospacedDigit()
                }
            }

            if let subject = viewModel.timerSubject {
                Label(subject.name, systemImage: subject.iconName)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color.fromName(subject.colorName))
            } else if !viewModel.isTimerRunning {
                timerSubtitle
            }
        }
    }

    private var statusIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(viewModel.isSessionPaused ? .yellow : accentColor)
                .frame(width: 7, height: 7)
                .opacity(pulseAnimation ? 1 : 0.3)
                .animation(.easeInOut(duration: 1).repeatForever(autoreverses: true), value: pulseAnimation)
                .onAppear { pulseAnimation = true }
                .onChange(of: viewModel.isTimerRunning) { _, newValue in
                    pulseAnimation = newValue
                }

            if viewModel.isSessionPaused {
                Text("PAUSED")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(.yellow)
                    .tracking(1.5)
            } else {
                Text("ACTIVE")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(accentColor.opacity(0.7))
                    .tracking(1.5)
            }
        }
    }

    private var timerSubtitle: some View {
        Group {
            if viewModel.timerMode == .pomodoro {
                Text("\(viewModel.pomodoroFocusMinutes) min focus · \(viewModel.pomodoroBreakMinutes) min break")
            } else if viewModel.timerMode == .timer {
                Text("\(viewModel.customTimerMinutes) min session")
            } else {
                Text("Select a subject to begin")
            }
        }
        .font(.subheadline)
        .foregroundStyle(.tertiary)
    }

    // MARK: - Daily Goal Progress

    private var dailyGoalProgressBar: some View {
        let progress = viewModel.dailyGoalProgress
        let remaining = viewModel.dailyGoalRemainingMinutes
        let goalMet = progress >= 1.0

        return VStack(spacing: 8) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: goalMet ? "checkmark.circle.fill" : "target")
                        .font(.caption2)
                        .foregroundStyle(goalMet ? .green : .secondary)
                        .contentTransition(.symbolEffect(.replace))
                    Text("Daily Goal")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(goalMet ? "Completed!" : "\(remaining) min left")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(goalMet ? .green : accentColor)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.quaternarySystemFill))

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: goalMet ? [.green, .mint] : [accentColor.opacity(0.7), accentColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(geo.size.width * progress, 4))
                        .animation(.smooth(duration: 0.6), value: progress)
                }
            }
            .frame(height: 5)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Session Stats Bar

    private var sessionStatsBar: some View {
        HStack(spacing: 0) {
            miniStat(icon: "clock.fill", value: viewModel.sessionElapsedFormatted, label: "Elapsed")
            miniDivider
            miniStat(
                icon: "bolt.fill",
                value: "\(Int(viewModel.focusPercentageToday))%",
                label: "Focus"
            )
            miniDivider

            if viewModel.timerMode != .stopwatch {
                Button {
                    showExtendMenu = true
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "plus.circle.fill")
                            .font(.body)
                            .symbolEffect(.bounce, value: extendTrigger)
                        Text("Extend")
                            .font(.system(size: 9, weight: .semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .foregroundStyle(accentColor)
                }
                .confirmationDialog("Extend Timer", isPresented: $showExtendMenu) {
                    Button("+2 minutes") {
                        viewModel.extendTimer(byMinutes: 2)
                        extendTrigger += 1
                    }
                    Button("+5 minutes") {
                        viewModel.extendTimer(byMinutes: 5)
                        extendTrigger += 1
                    }
                    Button("+10 minutes") {
                        viewModel.extendTimer(byMinutes: 10)
                        extendTrigger += 1
                    }
                    Button("Cancel", role: .cancel) {}
                }
            } else {
                miniStat(
                    icon: "flame.fill",
                    value: "\(viewModel.currentStreak)",
                    label: "Streak"
                )
            }
        }
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 14))
    }

    private var miniDivider: some View {
        Rectangle()
            .fill(Color(.separator).opacity(0.3))
            .frame(width: 1, height: 28)
    }

    private func miniStat(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundStyle(accentColor)
                Text(value)
                    .font(.caption.weight(.bold).monospacedDigit())
            }
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Labels & Indicators

    private var customTimerPhaseLabel: some View {
        HStack(spacing: 6) {
            Image(systemName: viewModel.selectedPreset?.iconName ?? "timer")
                .font(.caption)
                .symbolEffect(.pulse, isActive: !viewModel.isSessionPaused)
            Text((viewModel.selectedPreset?.name ?? "Custom Timer").uppercased())
                .font(.caption.weight(.bold))
                .tracking(1.2)
        }
        .foregroundStyle(.blue)
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(.blue.opacity(0.1))
        .clipShape(Capsule())
    }

    private var pomodoroSegmentRings: some View {
        ZStack {
            ForEach(0..<viewModel.pomodorosBeforeLongBreak, id: \.self) { index in
                let segmentSize = 1.0 / Double(viewModel.pomodorosBeforeLongBreak)
                let gap = 0.008
                let start = Double(index) * segmentSize + gap
                let end = Double(index + 1) * segmentSize - gap

                Circle()
                    .trim(from: start, to: end)
                    .stroke(
                        index < viewModel.completedPomodoros
                        ? pomodoroPhaseColor.opacity(0.2)
                        : Color.clear,
                        style: StrokeStyle(lineWidth: 3, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
            }
        }
    }

    private var sessionDotsIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<viewModel.pomodorosBeforeLongBreak, id: \.self) { index in
                RoundedRectangle(cornerRadius: 3)
                    .fill(
                        index < viewModel.completedPomodoros
                        ? pomodoroPhaseColor
                        : Color(.tertiarySystemFill)
                    )
                    .frame(width: index < viewModel.completedPomodoros ? 20 : 8, height: 6)
                    .animation(.spring(duration: 0.4), value: viewModel.completedPomodoros)
            }

            if viewModel.completedPomodoros > 0 {
                Text("\(viewModel.completedPomodoros)/\(viewModel.pomodorosBeforeLongBreak)")
                    .font(.caption2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.leading, 2)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    private var phaseLabel: some View {
        HStack(spacing: 6) {
            Image(systemName: viewModel.pomodoroPhase == .focus ? "brain.head.profile.fill" : "cup.and.saucer.fill")
                .font(.caption)
                .contentTransition(.symbolEffect(.replace))
            Text(viewModel.pomodoroPhase.rawValue.uppercased())
                .font(.caption.weight(.bold))
                .tracking(1.2)
        }
        .foregroundStyle(pomodoroPhaseColor)
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(pomodoroPhaseColor.opacity(0.1))
        .clipShape(Capsule())
        .animation(.snappy, value: viewModel.pomodoroPhase)
    }

    // MARK: - Info Bars

    private var customTimerInfo: some View {
        HStack(spacing: 0) {
            statCell(value: "\(viewModel.customTimerMinutes)", label: "Total min", icon: "clock")
            miniDivider.frame(height: 36)
            statCell(value: "\(viewModel.timerSeconds / 60)", label: "Elapsed", icon: "hourglass")
            miniDivider.frame(height: 36)
            statCell(value: "\(Int(viewModel.customTimerProgress * 100))%", label: "Done", icon: "checkmark.circle")
        }
        .padding(.vertical, 14)
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 16))
    }

    private var pomodoroInfo: some View {
        HStack(spacing: 0) {
            statCell(value: "\(viewModel.completedPomodoros)", label: "Pomodoros", icon: "brain.head.profile.fill")
            miniDivider.frame(height: 36)
            statCell(value: "\(viewModel.timerSeconds / 60)", label: "Focus min", icon: "flame.fill")

            if viewModel.isTimerRunning {
                miniDivider.frame(height: 36)
                Button {
                    viewModel.skipPomodoroPhase()
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: "forward.fill")
                            .font(.body)
                        Text("Skip")
                            .font(.caption2.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                }
                .tint(pomodoroPhaseColor)
            }
        }
        .padding(.vertical, 14)
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 16))
    }

    private func statCell(value: String, label: String, icon: String? = nil) -> some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
            HStack(spacing: 3) {
                if let icon {
                    Image(systemName: icon)
                        .font(.system(size: 8))
                        .foregroundStyle(.tertiary)
                }
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Presets

    private var presetPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Duration", systemImage: "clock.badge")
                    .font(.headline)
                Spacer()
                Button {
                    showSavePreset = true
                } label: {
                    Label("Custom", systemImage: "plus.circle.fill")
                        .font(.caption.weight(.semibold))
                }
                .tint(accentColor)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                ForEach(TimerPreset.quickPresets) { preset in
                    presetCard(preset)
                }
            }

            if !viewModel.savedPresets.isEmpty {
                HStack(spacing: 6) {
                    Image(systemName: "bookmark.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                    Text("My Presets")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 4)

                ScrollView(.horizontal) {
                    HStack(spacing: 10) {
                        ForEach(viewModel.savedPresets) { preset in
                            savedPresetCard(preset)
                        }
                    }
                }
                .contentMargins(.horizontal, 0)
                .scrollIndicators(.hidden)
            }
        }
    }

    private func presetCard(_ preset: TimerPreset) -> some View {
        let isSelected = viewModel.selectedPreset?.id == preset.id && viewModel.customTimerMinutes == preset.minutes
        return Button {
            withAnimation(.snappy) {
                viewModel.selectPreset(preset)
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: preset.iconName)
                    .font(.title3)
                    .frame(height: 24)
                    .symbolEffect(.bounce, value: isSelected)
                Text(preset.formattedDuration)
                    .font(.subheadline.weight(.bold))
                Text(preset.name)
                    .font(.caption2)
                    .lineLimit(1)
                    .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                isSelected
                ? AnyShapeStyle(accentColor)
                : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
            )
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(.rect(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(isSelected ? accentColor.opacity(0.3) : .clear, lineWidth: 2)
            )
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    private func savedPresetCard(_ preset: TimerPreset) -> some View {
        let isSelected = viewModel.selectedPreset?.id == preset.id
        return Button {
            withAnimation(.snappy) {
                viewModel.selectPreset(preset)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: preset.iconName)
                    .font(.subheadline)
                VStack(alignment: .leading, spacing: 2) {
                    Text(preset.name)
                        .font(.subheadline.weight(.semibold))
                    Text(preset.formattedDuration)
                        .font(.caption2)
                        .foregroundStyle(isSelected ? .white.opacity(0.7) : .secondary)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                isSelected
                ? AnyShapeStyle(accentColor)
                : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
            )
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
        }
        .contextMenu {
            Button(role: .destructive) {
                viewModel.deletePreset(preset)
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }

    // MARK: - Subject Picker

    private var subjectPicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Subject", systemImage: "books.vertical.fill")
                .font(.headline)

            if viewModel.activeSubjects.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "plus.circle.dashed")
                        .font(.title3)
                        .foregroundStyle(.tertiary)
                    Text("Add subjects in the Subjects tab")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 12))
            } else {
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        ForEach(viewModel.activeSubjects) { subject in
                            subjectChip(subject)
                        }
                    }
                }
                .contentMargins(.horizontal, 0)
                .scrollIndicators(.hidden)
            }

            HStack(spacing: 12) {
                focusToggle
                blockAppsToggle
            }
            .padding(.top, 4)

            if !viewModel.sessions.isEmpty {
                todaySessionsSummary
                    .padding(.top, 4)
            }
        }
    }

    private func subjectChip(_ subject: Subject) -> some View {
        let isSelected = selectedSubjectId == subject.id
        let color = Color.fromName(subject.colorName)
        return Button {
            withAnimation(.snappy(duration: 0.2)) {
                selectedSubjectId = subject.id
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: subject.iconName)
                    .font(.subheadline)
                Text(subject.name)
                    .font(.subheadline.weight(.medium))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(isSelected ? color : Color(.secondarySystemGroupedBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(Capsule())
            .overlay(
                Capsule()
                    .strokeBorder(isSelected ? color : .clear, lineWidth: 2)
            )
        }
        .sensoryFeedback(.selection, trigger: selectedSubjectId)
    }

    private var focusToggle: some View {
        Button {
            withAnimation(.snappy) {
                viewModel.isDeepFocusEnabled.toggle()
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: viewModel.isDeepFocusEnabled ? "moon.fill" : "moon")
                    .font(.caption)
                    .contentTransition(.symbolEffect(.replace))
                Text("Deep Focus")
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(viewModel.isDeepFocusEnabled ? Color.indigo.opacity(0.15) : Color(.tertiarySystemFill))
            .foregroundStyle(viewModel.isDeepFocusEnabled ? .indigo : .secondary)
            .clipShape(Capsule())
        }
    }

    private var blockAppsToggle: some View {
        Button {
            showAppBlocker = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: viewModel.isAppBlockingEnabled ? "lock.fill" : "lock.open")
                    .font(.caption)
                    .contentTransition(.symbolEffect(.replace))
                Text("Block Apps")
                    .font(.caption.weight(.semibold))
                if appBlocker.hasSelectedApps {
                    Text("·\(appBlocker.selectedAppCount)")
                        .font(.caption2.weight(.bold))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(viewModel.isAppBlockingEnabled ? Color.red.opacity(0.12) : Color(.tertiarySystemFill))
            .foregroundStyle(viewModel.isAppBlockingEnabled ? .red : .secondary)
            .clipShape(Capsule())
        }
    }

    private var todaySessionsSummary: some View {
        Button {
            showSessionSummary = true
        } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(.orange.opacity(0.12))
                        .frame(width: 32, height: 32)
                    Image(systemName: "chart.bar.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(Int(viewModel.todayTotalMinutes)) min studied today")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                    Text("\(viewModel.sessions.filter { Calendar.current.isDateInToday($0.date) }.count) sessions")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 12))
        }
    }

    // MARK: - Controls

    private var controlButtons: some View {
        Group {
            if viewModel.isTimerRunning {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Button {
                            if viewModel.isSessionPaused {
                                viewModel.resumeSession()
                            } else {
                                viewModel.pauseSession()
                            }
                        } label: {
                            Label(
                                viewModel.isSessionPaused ? "Resume" : "Pause",
                                systemImage: viewModel.isSessionPaused ? "play.fill" : "pause.fill"
                            )
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .contentTransition(.symbolEffect(.replace))
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(viewModel.isSessionPaused ? .green : accentColor)

                        Button {
                            showSessionCompletion()
                        } label: {
                            Image(systemName: "stop.fill")
                                .font(.headline)
                                .padding(.vertical, 16)
                                .padding(.horizontal, 24)
                        }
                        .buttonStyle(.bordered)
                        .tint(.red)
                    }

                    if viewModel.isSessionPaused {
                        pausedHint
                    }
                }
            } else {
                VStack(spacing: 12) {
                    Button {
                        guard let id = selectedSubjectId,
                              let subject = viewModel.subject(for: id) else { return }
                        viewModel.startTimer(for: subject)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "play.fill")
                                .font(.body)
                            Text("Start Studying")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(startButtonColor)
                    .disabled(selectedSubjectId == nil)

                    if selectedSubjectId == nil {
                        Text("Choose a subject above to begin")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.isTimerRunning)
    }

    private var startButtonColor: Color {
        if let id = selectedSubjectId,
           let subject = viewModel.subject(for: id) {
            return Color.fromName(subject.colorName)
        }
        return accentColor
    }

    private var pausedHint: some View {
        HStack(spacing: 8) {
            Image(systemName: "pause.circle.fill")
                .font(.caption)
                .foregroundStyle(.yellow)
            Text("Session paused — tap Resume to continue")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.yellow.opacity(0.08))
        .clipShape(.rect(cornerRadius: 10))
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    // MARK: - Deep Focus Overlay

    private var deepFocusOverlay: some View {
        VStack(spacing: 0) {
            Spacer()

            VStack(spacing: 20) {
                Image(systemName: "moon.stars.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.indigo)
                    .symbolEffect(.breathe)

                Text("Deep Focus")
                    .font(.title2.weight(.bold))

                if appBlocker.isBlocking {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.caption2)
                        Text("Apps blocked")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.red)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(.red.opacity(0.1))
                    .clipShape(Capsule())
                }

                deepFocusTimer

                if viewModel.timerMode == .pomodoro {
                    HStack(spacing: 8) {
                        ForEach(0..<viewModel.pomodorosBeforeLongBreak, id: \.self) { i in
                            Circle()
                                .fill(i < viewModel.completedPomodoros ? Color.indigo : Color(.tertiarySystemFill))
                                .frame(width: 10, height: 10)
                        }
                    }
                }

                dailyGoalProgressBar
                    .padding(.horizontal, 32)
            }

            Spacer()

            Button {
                withAnimation(.snappy) {
                    viewModel.isDeepFocusEnabled = false
                }
            } label: {
                Text("Exit Deep Focus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
            }
            .padding(.bottom, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground).opacity(0.97))
        .transition(.opacity)
        .animation(.smooth(duration: 0.5), value: viewModel.isDeepFocusEnabled)
    }

    private var deepFocusTimer: some View {
        Group {
            if viewModel.timerMode == .pomodoro {
                let mins = viewModel.pomodoroRemainingSeconds / 60
                let secs = viewModel.pomodoroRemainingSeconds % 60
                Text(String(format: "%02d:%02d", mins, secs))
                    .font(.system(size: 64, weight: .ultraLight, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: viewModel.pomodoroRemainingSeconds)
            } else if viewModel.timerMode == .timer {
                let mins = viewModel.customTimerRemainingSeconds / 60
                let secs = viewModel.customTimerRemainingSeconds % 60
                Text(String(format: "%02d:%02d", mins, secs))
                    .font(.system(size: 64, weight: .ultraLight, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: viewModel.customTimerRemainingSeconds)
            } else {
                let h = viewModel.timerSeconds / 3600
                let m = (viewModel.timerSeconds % 3600) / 60
                let s = viewModel.timerSeconds % 60
                Text(String(format: "%02d:%02d:%02d", h, m, s))
                    .font(.system(size: 56, weight: .ultraLight, design: .rounded))
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Helpers

    private var accentColor: Color {
        if viewModel.timerMode == .timer { return .blue }
        if viewModel.timerMode == .stopwatch {
            if let subject = viewModel.timerSubject {
                return Color.fromName(subject.colorName)
            }
            return .orange
        }
        return pomodoroPhaseColor
    }

    private var pomodoroPhaseColor: Color {
        switch viewModel.pomodoroPhase {
        case .focus: return .orange
        case .shortBreak: return .green
        case .longBreak: return .teal
        case .idle: return .orange
        }
    }

    private func stopwatchProgress(for subject: Subject) -> Double {
        let goalSeconds = Double(subject.dailyGoalMinutes * 60)
        guard goalSeconds > 0 else { return 0 }
        let todaySeconds = viewModel.todayMinutes(for: subject) * 60 + Double(viewModel.timerSeconds)
        return min(todaySeconds / goalSeconds, 1.0)
    }

    private func showSessionCompletion() {
        let minutes = max(viewModel.timerSeconds / 60, 1)
        let subjectName = viewModel.timerSubject?.name ?? "Study"
        let subjectColor = viewModel.timerSubject?.colorName ?? "orange"
        let subjectIcon = viewModel.timerSubject?.iconName ?? "book.fill"

        let badgesBefore = viewModel.earnedBadges
        viewModel.stopTimer()
        let badgesAfter = viewModel.earnedBadges
        let newBadge = badgesAfter.first { badge in !badgesBefore.contains(where: { $0.id == badge.id }) }

        completedSessionMinutes = minutes
        completedSubjectName = subjectName
        completedSubjectColor = subjectColor
        completedSubjectIcon = subjectIcon
        completedNewBadge = newBadge

        if minutes >= 1 {
            withAnimation(.smooth(duration: 0.5)) {
                showCompletion = true
            }
        }
    }
}

// MARK: - Settings Sheet

private struct PomodoroSettingsSheet: View {
    @Bindable var viewModel: StudyViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Focus Duration") {
                    Stepper("\(viewModel.pomodoroFocusMinutes) minutes", value: $viewModel.pomodoroFocusMinutes, in: 5...60, step: 5)
                }

                Section("Break Duration") {
                    Stepper("Short: \(viewModel.pomodoroBreakMinutes) min", value: $viewModel.pomodoroBreakMinutes, in: 1...15)
                    Stepper("Long: \(viewModel.pomodoroLongBreakMinutes) min", value: $viewModel.pomodoroLongBreakMinutes, in: 5...30, step: 5)
                }

                Section("Sessions") {
                    Stepper("Long break after \(viewModel.pomodorosBeforeLongBreak) pomodoros", value: $viewModel.pomodorosBeforeLongBreak, in: 2...8)
                }

                Section {
                    HStack {
                        Text("Completed today")
                        Spacer()
                        Text("\(viewModel.completedPomodoros)")
                            .foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Focus time today")
                        Spacer()
                        Text("\(Int(viewModel.todayTotalMinutes)) min")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Timer Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        viewModel.pomodoroRemainingSeconds = viewModel.pomodoroFocusMinutes * 60
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Save Preset Sheet

private struct SavePresetSheet: View {
    @Bindable var viewModel: StudyViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var presetName: String = ""
    @State private var presetMinutes: Int = 30
    @State private var selectedIcon: String = "timer"

    private let iconOptions = [
        "timer", "bolt.fill", "brain.head.profile.fill", "flame.fill",
        "sparkles", "moon.stars.fill", "trophy.fill", "star.fill",
        "book.fill", "graduationcap.fill", "pencil.and.ruler.fill", "lightbulb.fill"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Preset Name") {
                    TextField("e.g. Morning Focus", text: $presetName)
                }

                Section("Duration") {
                    Stepper("\(presetMinutes) minutes", value: $presetMinutes, in: 5...180, step: 5)
                }

                Section("Icon") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 48))], spacing: 12) {
                        ForEach(iconOptions, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        selectedIcon == icon
                                        ? Color.blue
                                        : Color(.tertiarySystemFill)
                                    )
                                    .foregroundStyle(selectedIcon == icon ? .white : .primary)
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Save Preset")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let name = presetName.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        viewModel.saveCustomPreset(name: name, minutes: presetMinutes, iconName: selectedIcon)
                        dismiss()
                    }
                    .disabled(presetName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Session Summary Sheet

private struct SessionSummarySheet: View {
    let viewModel: StudyViewModel
    @Environment(\.dismiss) private var dismiss

    private var todaySessions: [StudySession] {
        let calendar = Calendar.current
        return viewModel.sessions
            .filter { calendar.isDateInToday($0.date) }
            .sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            List {
                if todaySessions.isEmpty {
                    Section {
                        VStack(spacing: 12) {
                            Image(systemName: "clock.badge.questionmark")
                                .font(.largeTitle)
                                .foregroundStyle(.tertiary)
                            Text("No sessions today")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                } else {
                    Section("Today — \(todaySessions.count) sessions") {
                        ForEach(todaySessions) { session in
                            HStack(spacing: 12) {
                                if let subject = viewModel.subject(for: session.subjectId) {
                                    Image(systemName: subject.iconName)
                                        .font(.body)
                                        .foregroundStyle(Color.fromName(subject.colorName))
                                        .frame(width: 32, height: 32)
                                        .background(Color.fromName(subject.colorName).opacity(0.12))
                                        .clipShape(.rect(cornerRadius: 8))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(subject.name)
                                            .font(.subheadline.bold())
                                        Text(session.date, style: .time)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                } else {
                                    Image(systemName: "questionmark.circle")
                                        .frame(width: 32, height: 32)
                                    Text("Unknown Subject")
                                        .font(.subheadline)
                                }

                                Spacer()

                                Text("\(Int(session.durationMinutes)) min")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.orange)
                            }
                        }
                    }

                    Section {
                        HStack {
                            Text("Total Focus Time")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(Int(viewModel.todayTotalMinutes)) min")
                                .font(.subheadline.bold())
                                .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .navigationTitle("Session History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
