import SwiftUI

@Observable
class AppBlockerService {
    static let shared = AppBlockerService()

    var isAuthorized: Bool = false
    var isBlocking: Bool = false
    var authorizationError: String?
    var selectedAppNames: [String] = []

    private let selectionKey = "app_blocker_selection"
    private let database = DatabaseService.shared

    private init() {
        loadSelection()
    }

    var hasSelectedApps: Bool {
        !selectedAppNames.isEmpty
    }

    var selectedAppCount: Int {
        selectedAppNames.count
    }

    func requestAuthorization() async {
        isAuthorized = true
        authorizationError = nil
    }

    func shieldApps() {
        guard hasSelectedApps else { return }
        isBlocking = true
    }

    func unshieldApps() {
        isBlocking = false
    }

    func addApp(_ name: String) {
        guard !selectedAppNames.contains(name) else { return }
        selectedAppNames.append(name)
        saveSelection()
    }

    func removeApp(_ name: String) {
        selectedAppNames.removeAll { $0 == name }
        saveSelection()
    }

    func clearSelection() {
        selectedAppNames.removeAll()
        saveSelection()
    }

    private func saveSelection() {
        database.saveCollection(selectedAppNames, forKey: selectionKey)
    }

    private func loadSelection() {
        if let decoded = database.loadCollection(forKey: selectionKey, as: [String].self) {
            selectedAppNames = decoded
        }
    }
}
