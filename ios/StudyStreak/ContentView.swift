import SwiftUI

struct ContentView: View {
    let authService: AuthenticationService
    @State private var viewModel = StudyViewModel()
    @State private var selectedTab: Int = 0
    @State private var quickStartSubjectId: UUID?
    @Environment(\.scenePhase) private var scenePhase
    @Environment(LocalizationManager.self) private var localization

    var body: some View {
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

}
