import SwiftUI

@Observable
class WeeklyStudyPlanViewModel {
    var entries: [StudyPlanEntry] = []
    var subjects: [Subject] = []

    private let entriesKey = "weekly_study_plan_entries"
    private let subjectsKey = "study_subjects"
    private let database = DatabaseService.shared

    init() {
        loadSubjects()
        loadEntries()
    }

    func entriesFor(_ weekday: Weekday) -> [StudyPlanEntry] {
        entries
            .filter { $0.weekday == weekday }
            .sorted { $0.startTime < $1.startTime }
    }

    func subject(for entry: StudyPlanEntry) -> Subject? {
        subjects.first { $0.id == entry.subjectId }
    }

    func addEntry(_ entry: StudyPlanEntry) {
        entries.append(entry)
        saveEntries()
    }

    func deleteEntry(_ entry: StudyPlanEntry) {
        entries.removeAll { $0.id == entry.id }
        saveEntries()
    }

    func toggleCompletion(for entry: StudyPlanEntry) {
        guard let index = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        entries[index].isCompleted.toggle()
        saveEntries()
    }

    func resetWeeklyCompletions() {
        for i in entries.indices {
            entries[i].isCompleted = false
        }
        saveEntries()
    }

    var todayEntries: [StudyPlanEntry] {
        entriesFor(Weekday.current())
    }

    var completionRate: Double {
        guard !entries.isEmpty else { return 0 }
        let completed = entries.filter(\.isCompleted).count
        return Double(completed) / Double(entries.count)
    }

    var totalWeeklyMinutes: Int {
        entries.reduce(0) { $0 + $1.durationMinutes }
    }

    func dayCompletionRate(_ weekday: Weekday) -> Double {
        let dayEntries = entriesFor(weekday)
        guard !dayEntries.isEmpty else { return 0 }
        let completed = dayEntries.filter(\.isCompleted).count
        return Double(completed) / Double(dayEntries.count)
    }

    private func loadEntries() {
        guard let decoded = database.loadCollection(forKey: entriesKey, as: [StudyPlanEntry].self) else { return }
        entries = decoded
    }

    private func saveEntries() {
        database.saveCollection(entries, forKey: entriesKey)
    }

    private func loadSubjects() {
        guard let decoded = database.loadCollection(forKey: subjectsKey, as: [Subject].self) else { return }
        subjects = decoded
    }
}
