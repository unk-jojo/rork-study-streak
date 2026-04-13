import SwiftUI

struct ContentView: View {
    let authService: AuthenticationService
    @State private var viewModel = StudyViewModel()
    @State private var selectedTab: Int = 0
    @State private var quickStartSubjectId: UUID?
    @State private var timerBarPulse: Bool = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(LocalizationManager.self) private var localization

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $selectedTab) {
                DashboardView(viewModel: viewModel, onQuickStart: { subjectId in
                    quickStartSubjectId = subjectId
                    selectedTab = 1
                })
                    .tabItem { Label(localization.localized("tab.dashboard"), systemImage: "flame.fill") }
                    .tag(0)

                TimerView(viewModel: viewModel, quickStartSubjectId: $quickStartSubjectId)
                    .tabItem { Label(localization.localized("tab.timer"), systemImage: viewModel.isTimerRunning ? "timer.circle.fill" : "timer") }
                    .tag(1)
                    .badge(viewModel.isTimerRunning ? "●" : nil)

                SubjectsView(viewModel: viewModel)
                    .tabItem { Label(localization.localized("tab.subjects"), systemImage: "books.vertical.fill") }
                    .tag(2)

                AnalyticsView(viewModel: viewModel)
                    .tabItem { Label(localization.localized("tab.analytics"), systemImage: "chart.bar.fill") }
                    .tag(3)

                MoreView(viewModel: viewModel, authService: authService)
                    .tabItem { Label(localization.localized("tab.more"), systemImage: "square.grid.2x2.fill") }
                    .tag(4)
            }
            .tint(.orange)

            if viewModel.isTimerRunning && selectedTab != 1 {
                floatingTimerBar
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.isTimerRunning && selectedTab != 1)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background, .inactive:
                if viewModel.isTimerRunning {
                    viewModel.recordAppLeft()
                }
            case .active:
                if viewModel.isTimerRunning {
                    viewModel.recordAppReturned()
                }
            @unknown default:
                break
            }
        }
    }

    private var floatingTimerBar: some View {
        Button {
            withAnimation(.snappy) { selectedTab = 1 }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(subjectColor.opacity(0.2))
                        .frame(width: 38, height: 38)
                    Image(systemName: viewModel.timerSubject?.iconName ?? "timer")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(subjectColor)
                        .symbolEffect(.pulse, isActive: !viewModel.isSessionPaused)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.timerSubject?.name ?? "Studying")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    HStack(spacing: 4) {
                        Circle()
                            .fill(viewModel.isSessionPaused ? .yellow : .green)
                            .frame(width: 5, height: 5)
                        Text(viewModel.isSessionPaused ? "Paused" : timerModeLabel)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(formattedTime)
                    .font(.system(.title3, design: .rounded).bold())
                    .monospacedDigit()
                    .foregroundStyle(subjectColor)
                    .contentTransition(.numericText(countsDown: viewModel.timerMode != .stopwatch))

                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(subjectColor.opacity(0.5))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(.ultraThinMaterial)
            .background(
                LinearGradient(
                    colors: [subjectColor.opacity(0.08), subjectColor.opacity(0.02)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .clipShape(.rect(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .strokeBorder(subjectColor.opacity(0.15), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 12)
        .padding(.bottom, 52)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: selectedTab)
    }

    private var subjectColor: Color {
        if let colorName = viewModel.timerSubject?.colorName {
            return Color.fromName(colorName)
        }
        return .orange
    }

    private var formattedTime: String {
        if viewModel.timerMode == .pomodoro {
            let mins = viewModel.pomodoroRemainingSeconds / 60
            let secs = viewModel.pomodoroRemainingSeconds % 60
            return String(format: "%02d:%02d", mins, secs)
        } else if viewModel.timerMode == .timer {
            let mins = viewModel.customTimerRemainingSeconds / 60
            let secs = viewModel.customTimerRemainingSeconds % 60
            return String(format: "%02d:%02d", mins, secs)
        } else {
            let mins = viewModel.timerSeconds / 60
            let secs = viewModel.timerSeconds % 60
            return String(format: "%02d:%02d", mins, secs)
        }
    }

    private var timerModeLabel: String {
        switch viewModel.timerMode {
        case .stopwatch: return "Stopwatch"
        case .timer: return "Timer"
        case .pomodoro:
            return viewModel.pomodoroPhase == .focus ? "Focus" : viewModel.pomodoroPhase.rawValue
        }
    }
}
