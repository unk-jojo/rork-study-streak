import SwiftUI
import GoogleSignIn
import UserNotifications

class AppNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        return [.banner, .sound, .badge]
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse) async {
    }
}

@main
struct StudyStreakTrackerApp: App {
    @State private var authService = AuthenticationService()
    @State private var themeManager = ThemeManager()
    @State private var localizationManager = LocalizationManager()
    @State private var securityService = SecurityService.shared
    @Environment(\.scenePhase) private var scenePhase

    private let notificationDelegate = AppNotificationDelegate()

    init() {
        UNUserNotificationCenter.current().delegate = notificationDelegate
        NotificationService.shared.registerCategories()
    }

    var body: some Scene {
        WindowGroup {
            RootView(authService: authService)
                .environment(themeManager)
                .environment(localizationManager)
                .environment(securityService)
                .preferredColorScheme(themeManager.colorScheme)
                .onOpenURL { url in
                    GIDSignIn.sharedInstance.handle(url)
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .background:
                        authService.lockApp()
                    case .inactive:
                        break
                    case .active:
                        authService.lockAppIfNeeded()
                        authService.recordInteraction()
                    @unknown default:
                        break
                    }
                }
                .task {
                    await AsyncStorageService.shared.clearExpired()
                    let _ = await NotificationService.shared.requestPermission()
                    NotificationService.shared.setupAllNotifications()
                }
        }
    }
}
