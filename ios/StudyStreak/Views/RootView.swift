import SwiftUI

struct RootView: View {
    let authService: AuthenticationService
    @State private var authViewModel: AuthenticationViewModel

    init(authService: AuthenticationService) {
        self.authService = authService
        self._authViewModel = State(initialValue: AuthenticationViewModel(authService: authService))
    }

    var body: some View {
        Group {
            if authService.isAuthenticated {
                if authService.isAppLocked {
                    AppLockView(authService: authService)
                        .transition(.opacity)
                } else {
                    ContentView(authService: authService)
                        .transition(.opacity)
                }
            } else {
                AuthenticationView(viewModel: authViewModel)
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.35), value: authService.isAuthenticated)
        .animation(.smooth(duration: 0.35), value: authService.isAppLocked)
    }
}
