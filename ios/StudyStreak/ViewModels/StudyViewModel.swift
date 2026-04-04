import SwiftUI

enum TimerMode: String, CaseIterable {
    case stopwatch = "Stopwatch"
    case timer = "Timer"
    case pomodoro = "Pomodoro"
}

enum PomodoroPhase: String {
    case focus = "Focus"
    case shortBreak = "Break"
    case longBreak = "Long Break"
    case idle = "Ready"
}

@Observable
class StudyViewModel {
    var subjects: [Subject] = []
    var sessions: [StudySession] = []
    var friends: [Friend] = Friend.sampleFriends

    var timerSubject: Subject?
    var timerSeconds: Int = 0
    var isTimerRunning: Bool = false
    var timerStartDate: Date?

    var timerMode: TimerMode = .pomodoro
    var pomodoroPhase: PomodoroPhase = .idle
    var pomodoroFocusMinutes: Int = 25
    var pomodoroBreakMinutes: Int = 5
    var pomodoroLongBreakMinutes: Int = 15
    var pomodoroRemainingSeconds: Int = 25 * 60
    var completedPomodoros: Int = 0
    var pomodorosBeforeLongBreak: Int = 4
    var isDeepFocusEnabled: Bool = false
    var totalFocusSecondsToday: Int = 0
    var breakDisciplineRecords: [BreakDisciplineRecord] = []

    var distractionEvents: [DistractionEvent] = []
    var isSessionPaused: Bool = false
    var currentSessionId: UUID?
    var appLeftDate: Date?
    var pauseStartDate: Date?

    var longestStreak: Int = 0
    var bestStudyDayMinutes: Double = 0
    var bestStudyDayDate: Date?

    private let subjectsKey = "study_subjects"
    private let sessionsKey = "study_sessions"
    private let breakDisciplineKey = "break_discipline"
    private let distractionsKey = "distraction_events"
    private let longestStreakKey = "longest_streak"
    private let bestDayKey = "best_study_day"

    private let database = DatabaseService.shared

    init() {
        loadData()
        if subjects.isEmpty {
            subjects = Subject.samples
            saveSubjects()
        }
        updateRecords()
    }

    func updateRecords() {
        let streak = currentStreak
        if streak > longestStreak {
            longestStreak = streak
            database.setInt(longestStreak, forKey: longestStreakKey)
        }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        for dayOffset in 0..<90 {
            guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: today) else { continue }
            let dayMinutes = minutesForDate(date)
            if dayMinutes > bestStudyDayMinutes {
                bestStudyDayMinutes = dayMinutes
                bestStudyDayDate = date
                database.setDouble(bestStudyDayMinutes, forKey: bestDayKey + "_minutes")
                database.setDouble(date.timeIntervalSince1970, forKey: bestDayKey + "_date")
            }
        }
    }

    var focusScore: FocusScore {
        FocusScore(
            dailyStudyScore: calculateDailyStudyScore(),
            consistencyScore: calculateConsistencyScore(),
            breakDisciplineScore: calculateBreakDisciplineScore()
        )
    }

    private func calculateDailyStudyScore() -> Double {
        let totalGoalMinutes = subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
        guard totalGoalMinutes > 0 else { return 0 }
        let ratio = todayTotalMinutes / Double(totalGoalMinutes)
        return min(ratio, 1.0) * 40.0
    }

    private func calculateConsistencyScore() -> Double {
        let data = streakConsistencyData()
        guard !data.isEmpty else { return 0 }
        let studiedDays = data.filter(\.studied).count
        let ratio = Double(studiedDays) / Double(data.count)
        return ratio * 35.0
    }

    private func calculateBreakDisciplineScore() -> Double {
        let calendar = Calendar.current
        let cutoff = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let recentRecords = breakDisciplineRecords.filter { $0.date >= cutoff }
        let totalCompleted = recentRecords.reduce(0) { $0 + $1.breaksCompleted }
        let totalSkipped = recentRecords.reduce(0) { $0 + $1.breaksSkipped }
        let total = totalCompleted + totalSkipped
        guard total > 0 else {
            return completedPomodoros > 0 ? 18.0 : 0
        }
        let ratio = Double(totalCompleted) / Double(total)
        return ratio * 25.0
    }

    func recordBreakCompleted() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if let index = breakDisciplineRecords.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            breakDisciplineRecords[index].breaksCompleted += 1
        } else {
            breakDisciplineRecords.append(BreakDisciplineRecord(date: today, breaksCompleted: 1, breaksSkipped: 0))
        }
        saveBreakDiscipline()
    }

    func recordBreakSkipped() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        if let index = breakDisciplineRecords.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: today) }) {
            breakDisciplineRecords[index].breaksSkipped += 1
        } else {
            breakDisciplineRecords.append(BreakDisciplineRecord(date: today, breaksCompleted: 0, breaksSkipped: 1))
        }
        saveBreakDiscipline()
    }

    var currentStreak: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var checkDate = today

        let hasSessionToday = sessions.contains { calendar.isDate($0.date, inSameDayAs: today) }
        if !hasSessionToday {
            checkDate = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        }

        while true {
            let hasSession = sessions.contains { calendar.isDate($0.date, inSameDayAs: checkDate) }
            if hasSession {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate) ?? checkDate
            } else {
                break
            }
        }
        return streak
    }

    var todayTotalMinutes: Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return sessions
            .filter { calendar.isDate($0.date, inSameDayAs: today) }
            .reduce(0.0) { $0 + $1.durationMinutes }
    }

    var totalStudyHours: Double {
        sessions.reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    var totalSessions: Int {
        sessions.count
    }

    var uniqueSubjectsStudied: Int {
        Set(sessions.map { $0.subjectId }).count
    }

    var earnedBadges: [Badge] {
        Badge.allBadges.filter { badge in
            switch badge.type {
            case .streak: return currentStreak >= badge.requirement
            case .totalHours: return totalStudyHours >= Double(badge.requirement)
            case .sessions: return totalSessions >= badge.requirement
            case .subjects: return uniqueSubjectsStudied >= badge.requirement
            }
        }
    }

    var nextBadge: Badge? {
        Badge.allBadges.first { badge in
            switch badge.type {
            case .streak: return currentStreak < badge.requirement
            case .totalHours: return totalStudyHours < Double(badge.requirement)
            case .sessions: return totalSessions < badge.requirement
            case .subjects: return uniqueSubjectsStudied < badge.requirement
            }
        }
    }

    func todayMinutes(for subject: Subject) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return sessions
            .filter { $0.subjectId == subject.id && calendar.isDate($0.date, inSameDayAs: today) }
            .reduce(0.0) { $0 + $1.durationMinutes }
    }

    func todayProgress(for subject: Subject) -> Double {
        guard subject.dailyGoalMinutes > 0 else { return 0 }
        return min(todayMinutes(for: subject) / Double(subject.dailyGoalMinutes), 1.0)
    }

    func sessionsForDate(_ date: Date) -> [StudySession] {
        let calendar = Calendar.current
        return sessions.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    func hasStudied(on date: Date) -> Bool {
        !sessionsForDate(date).isEmpty
    }

    func minutesForDate(_ date: Date) -> Double {
        sessionsForDate(date).reduce(0.0) { $0 + $1.durationMinutes }
    }

    func weekData() -> [(date: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (date: date, minutes: minutesForDate(date))
        }
    }

    var pomodoroTotalSeconds: Int {
        switch pomodoroPhase {
        case .focus: return pomodoroFocusMinutes * 60
        case .shortBreak: return pomodoroBreakMinutes * 60
        case .longBreak: return pomodoroLongBreakMinutes * 60
        case .idle: return pomodoroFocusMinutes * 60
        }
    }

    var pomodoroProgress: Double {
        let total = Double(pomodoroTotalSeconds)
        guard total > 0 else { return 0 }
        return 1.0 - (Double(pomodoroRemainingSeconds) / total)
    }

    var isAppBlockingEnabled: Bool = true

    var customTimerMinutes: Int = 25
    var customTimerRemainingSeconds: Int = 25 * 60
    var savedPresets: [TimerPreset] = []
    var selectedPreset: TimerPreset?
    var sessionExtensionsUsed: Int = 0
    var totalPauseDurationSeconds: Int = 0
    private let presetsKey = "timer_presets"
    

    func startTimer(for subject: Subject) {
        timerSubject = subject
        timerSeconds = 0
        isTimerRunning = true
        timerStartDate = Date()
        currentSessionId = UUID()
        isSessionPaused = false

        if timerMode == .pomodoro {
            pomodoroPhase = .focus
            pomodoroRemainingSeconds = pomodoroFocusMinutes * 60
        } else if timerMode == .timer {
            customTimerRemainingSeconds = customTimerMinutes * 60
        }

        if isAppBlockingEnabled {
            AppBlockerService.shared.shieldApps()
        }
    }

    func stopTimer() {
        guard let subject = timerSubject else {
            resetTimerState()
            return
        }

        let focusSeconds: Int
        if timerMode == .pomodoro {
            if pomodoroPhase == .focus {
                focusSeconds = (pomodoroFocusMinutes * 60) - pomodoroRemainingSeconds
            } else {
                focusSeconds = 0
            }
        } else if timerMode == .timer {
            focusSeconds = (customTimerMinutes * 60) - customTimerRemainingSeconds
        } else {
            focusSeconds = timerSeconds
        }

        if focusSeconds > 0 {
            let session = StudySession(subjectId: subject.id, durationSeconds: focusSeconds)
            sessions.append(session)
            saveSessions()
        }

        resetTimerState()
        updateRecords()
    }

    func skipPomodoroPhase() {
        guard timerMode == .pomodoro, isTimerRunning else { return }
        if pomodoroPhase == .shortBreak || pomodoroPhase == .longBreak {
            recordBreakSkipped()
        }
        advancePomodoroPhase()
    }

    func tickTimer() {
        guard isTimerRunning, !isSessionPaused else { return }

        if timerMode == .stopwatch {
            timerSeconds += 1
        } else if timerMode == .timer {
            timerSeconds += 1
            customTimerRemainingSeconds -= 1
            if customTimerRemainingSeconds <= 0 {
                handleCustomTimerComplete()
            }
        } else {
            pomodoroRemainingSeconds -= 1
            if pomodoroPhase == .focus {
                timerSeconds += 1
            }
            if pomodoroRemainingSeconds <= 0 {
                handlePomodoroPhaseComplete()
            }
        }
    }

    private func handleCustomTimerComplete() {
        guard let subject = timerSubject else {
            resetTimerState()
            return
        }
        let session = StudySession(subjectId: subject.id, durationSeconds: customTimerMinutes * 60)
        sessions.append(session)
        saveSessions()
        resetTimerState()
    }

    private func handlePomodoroPhaseComplete() {
        if pomodoroPhase == .focus {
            if let subject = timerSubject {
                let session = StudySession(subjectId: subject.id, durationSeconds: pomodoroFocusMinutes * 60)
                sessions.append(session)
                saveSessions()
            }
            completedPomodoros += 1
        } else if pomodoroPhase == .shortBreak || pomodoroPhase == .longBreak {
            recordBreakCompleted()
        }
        advancePomodoroPhase()
    }

    private func advancePomodoroPhase() {
        switch pomodoroPhase {
        case .focus:
            if completedPomodoros > 0, completedPomodoros % pomodorosBeforeLongBreak == 0 {
                pomodoroPhase = .longBreak
                pomodoroRemainingSeconds = pomodoroLongBreakMinutes * 60
            } else {
                pomodoroPhase = .shortBreak
                pomodoroRemainingSeconds = pomodoroBreakMinutes * 60
            }
        case .shortBreak, .longBreak:
            pomodoroPhase = .focus
            pomodoroRemainingSeconds = pomodoroFocusMinutes * 60
        case .idle:
            pomodoroPhase = .focus
            pomodoroRemainingSeconds = pomodoroFocusMinutes * 60
        }
    }

    private func resetTimerState() {
        isTimerRunning = false
        timerSubject = nil
        timerSeconds = 0
        timerStartDate = nil
        pomodoroPhase = .idle
        pomodoroRemainingSeconds = pomodoroFocusMinutes * 60
        customTimerRemainingSeconds = customTimerMinutes * 60
        isDeepFocusEnabled = false
        currentSessionId = nil
        isSessionPaused = false
        appLeftDate = nil
        pauseStartDate = nil
        sessionExtensionsUsed = 0
        totalPauseDurationSeconds = 0

        AppBlockerService.shared.unshieldApps()
    }

    var activeSubjects: [Subject] {
        subjects.filter { !$0.isArchived }
    }

    var archivedSubjects: [Subject] {
        subjects.filter { $0.isArchived }
    }

    var favoriteSubjects: [Subject] {
        subjects.filter { $0.isFavorite && !$0.isArchived }
    }

    func toggleFavorite(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].isFavorite.toggle()
            saveSubjects()
        }
    }

    func lastStudiedDate(for subject: Subject) -> Date? {
        sessions
            .filter { $0.subjectId == subject.id }
            .max(by: { $0.date < $1.date })?
            .date
    }

    func daysSinceLastStudied(for subject: Subject) -> Int? {
        guard let lastDate = lastStudiedDate(for: subject) else { return nil }
        return Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: lastDate), to: Calendar.current.startOfDay(for: Date())).day
    }

    func monthlyStudyData(for subject: Subject, days: Int = 30) -> [(date: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<days).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let mins = sessions
                .filter { $0.subjectId == subject.id && calendar.isDate($0.date, inSameDayAs: date) }
                .reduce(0.0) { $0 + $1.durationMinutes }
            return (date: date, minutes: mins)
        }
    }

    func bestStudyDay(for subject: Subject) -> (day: String, minutes: Double)? {
        let calendar = Calendar.current
        var dayBuckets: [Int: Double] = [:]
        for session in sessions where session.subjectId == subject.id {
            let weekday = calendar.component(.weekday, from: session.date)
            dayBuckets[weekday, default: 0] += session.durationMinutes
        }
        guard let best = dayBuckets.max(by: { $0.value < $1.value }) else { return nil }
        let formatter = DateFormatter()
        let dayName = formatter.weekdaySymbols[best.key - 1]
        return (day: dayName, minutes: best.value)
    }

    func addSubject(_ subject: Subject) {
        subjects.append(subject)
        saveSubjects()
    }

    func updateSubject(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index] = subject
            saveSubjects()
        }
    }

    func deleteSubject(_ subject: Subject) {
        subjects.removeAll { $0.id == subject.id }
        sessions.removeAll { $0.subjectId == subject.id }
        saveSubjects()
        saveSessions()
    }

    func toggleArchiveSubject(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].isArchived.toggle()
            saveSubjects()
        }
    }

    func linkSubjectToClassroom(_ subject: Subject, courseId: String, courseName: String) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].googleClassroomCourseId = courseId
            subjects[index].googleClassroomCourseName = courseName
            saveSubjects()
        }
    }

    func unlinkSubjectFromClassroom(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].googleClassroomCourseId = nil
            subjects[index].googleClassroomCourseName = nil
            saveSubjects()
        }
    }

    func subjectLinkedToCourse(_ courseId: String) -> Subject? {
        subjects.first { $0.googleClassroomCourseId == courseId }
    }

    func importCourseAsSubject(courseId: String, courseName: String, teacherName: String, roomNumber: String) {
        let colorIndex = subjects.count % Subject.availableColors.count
        let subject = Subject(
            name: courseName,
            iconName: "building.columns.fill",
            colorName: Subject.availableColors[colorIndex],
            teacherName: teacherName,
            roomNumber: roomNumber,
            googleClassroomCourseId: courseId,
            googleClassroomCourseName: courseName
        )
        subjects.append(subject)
        saveSubjects()
    }

    func linkSubjectToBrightspace(_ subject: Subject, courseId: String, courseName: String) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].brightspaceCourseId = courseId
            subjects[index].brightspaceCourseName = courseName
            saveSubjects()
        }
    }

    func unlinkSubjectFromBrightspace(_ subject: Subject) {
        if let index = subjects.firstIndex(where: { $0.id == subject.id }) {
            subjects[index].brightspaceCourseId = nil
            subjects[index].brightspaceCourseName = nil
            saveSubjects()
        }
    }

    func subjectLinkedToBrightspaceCourse(_ courseId: String) -> Subject? {
        subjects.first { $0.brightspaceCourseId == courseId }
    }

    func importBrightspaceCourseAsSubject(courseId: String, courseName: String) {
        let colorIndex = subjects.count % Subject.availableColors.count
        let subject = Subject(
            name: courseName,
            iconName: "building.columns.fill",
            colorName: Subject.availableColors[colorIndex],
            brightspaceCourseId: courseId,
            brightspaceCourseName: courseName
        )
        subjects.append(subject)
        saveSubjects()
    }

    func subjectName(for id: UUID) -> String {
        subjects.first { $0.id == id }?.name ?? "Unknown"
    }

    func subject(for id: UUID) -> Subject? {
        subjects.first { $0.id == id }
    }

    func totalStudyHours(for subject: Subject) -> Double {
        sessions.filter { $0.subjectId == subject.id }.reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    func totalSessions(for subject: Subject) -> Int {
        sessions.filter { $0.subjectId == subject.id }.count
    }

    func averageSessionLength(for subject: Subject) -> Double {
        let subjectSessions = sessions.filter { $0.subjectId == subject.id }
        guard !subjectSessions.isEmpty else { return 0 }
        return subjectSessions.reduce(0.0) { $0 + $1.durationMinutes } / Double(subjectSessions.count)
    }

    func streak(for subject: Subject) -> Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var streak = 0
        var checkDate = today
        let subjectSessions = sessions.filter { $0.subjectId == subject.id }
        let hasToday = subjectSessions.contains { calendar.isDate($0.date, inSameDayAs: today) }
        if !hasToday {
            checkDate = calendar.date(byAdding: .day, value: -1, to: today) ?? today
        }
        while true {
            let hasSession = subjectSessions.contains { calendar.isDate($0.date, inSameDayAs: checkDate) }
            if hasSession {
                streak += 1
                checkDate = calendar.date(byAdding: .day, value: -1, to: checkDate) ?? checkDate
            } else {
                break
            }
        }
        return streak
    }

    func recentSessions(for subject: Subject, limit: Int = 10) -> [StudySession] {
        sessions
            .filter { $0.subjectId == subject.id }
            .sorted { $0.date > $1.date }
            .prefix(limit)
            .map { $0 }
    }

    func weeklyStudyData(for subject: Subject) -> [(date: Date, minutes: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let mins = sessions
                .filter { $0.subjectId == subject.id && calendar.isDate($0.date, inSameDayAs: date) }
                .reduce(0.0) { $0 + $1.durationMinutes }
            return (date: date, minutes: mins)
        }
    }

    func daysStudiedThisWeek(for subject: Subject) -> Int {
        weeklyStudyData(for: subject).filter { $0.minutes > 0 }.count
    }

    func goalCompletionRate(for subject: Subject) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        var daysChecked = 0
        var goalsMet = 0
        for offset in 0..<30 {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
            let mins = sessions
                .filter { $0.subjectId == subject.id && calendar.isDate($0.date, inSameDayAs: date) }
                .reduce(0.0) { $0 + $1.durationMinutes }
            if mins > 0 || offset < 7 {
                daysChecked += 1
                if mins >= Double(subject.dailyGoalMinutes) {
                    goalsMet += 1
                }
            }
        }
        guard daysChecked > 0 else { return 0 }
        return Double(goalsMet) / Double(daysChecked)
    }

    var customTimerProgress: Double {
        let total = Double(customTimerMinutes * 60)
        guard total > 0 else { return 0 }
        return 1.0 - (Double(customTimerRemainingSeconds) / total)
    }

    var customTimerCompleted: Bool {
        customTimerRemainingSeconds <= 0
    }

    func selectPreset(_ preset: TimerPreset) {
        selectedPreset = preset
        customTimerMinutes = preset.minutes
        customTimerRemainingSeconds = preset.minutes * 60
    }

    func saveCustomPreset(name: String, minutes: Int, iconName: String) {
        let preset = TimerPreset(name: name, minutes: minutes, iconName: iconName, isFavorite: true)
        savedPresets.append(preset)
        savePresets()
    }

    func deletePreset(_ preset: TimerPreset) {
        savedPresets.removeAll { $0.id == preset.id }
        savePresets()
    }

    func togglePresetFavorite(_ preset: TimerPreset) {
        if let index = savedPresets.firstIndex(where: { $0.id == preset.id }) {
            savedPresets[index].isFavorite.toggle()
            savePresets()
        }
    }

    private func savePresets() {
        database.saveCollection(savedPresets, forKey: presetsKey)
    }

    private func loadData() {
        if let decoded: [Subject] = database.loadCollection(forKey: subjectsKey, as: [Subject].self) {
            subjects = decoded
        }
        if let decoded: [StudySession] = database.loadCollection(forKey: sessionsKey, as: [StudySession].self) {
            sessions = decoded
        }
        if let decoded: [BreakDisciplineRecord] = database.loadCollection(forKey: breakDisciplineKey, as: [BreakDisciplineRecord].self) {
            breakDisciplineRecords = decoded
        }
        if let decoded: [DistractionEvent] = database.loadCollection(forKey: distractionsKey, as: [DistractionEvent].self) {
            distractionEvents = decoded
        }
        if let decoded: [TimerPreset] = database.loadCollection(forKey: presetsKey, as: [TimerPreset].self) {
            savedPresets = decoded
        }
        longestStreak = database.getInt(forKey: longestStreakKey)
        bestStudyDayMinutes = database.getDouble(forKey: bestDayKey + "_minutes")
        let bestDayTimestamp = database.getDouble(forKey: bestDayKey + "_date")
        if bestDayTimestamp > 0 {
            bestStudyDayDate = Date(timeIntervalSince1970: bestDayTimestamp)
        }
    }

    func weeklyHours(for subject: Subject) -> [(weekLabel: String, hours: Double)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<4).reversed().map { weekOffset in
            let weekEnd = calendar.date(byAdding: .day, value: -(weekOffset * 7), to: today)!
            let weekStart = calendar.date(byAdding: .day, value: -6, to: weekEnd)!
            let hours = sessions
                .filter { $0.subjectId == subject.id && $0.date >= weekStart && $0.date <= calendar.date(byAdding: .day, value: 1, to: weekEnd)! }
                .reduce(0.0) { $0 + $1.durationMinutes } / 60.0
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            let label = weekOffset == 0 ? "This Week" : "\(formatter.string(from: weekStart))"
            return (weekLabel: label, hours: hours)
        }
    }

    func totalHoursThisWeek(for subject: Subject) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let weekStart = calendar.date(byAdding: .day, value: -6, to: today)!
        return sessions
            .filter { $0.subjectId == subject.id && $0.date >= weekStart }
            .reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    func totalHoursPreviousWeek(for subject: Subject) -> Double {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let prevWeekEnd = calendar.date(byAdding: .day, value: -7, to: today)!
        let prevWeekStart = calendar.date(byAdding: .day, value: -6, to: prevWeekEnd)!
        return sessions
            .filter { $0.subjectId == subject.id && $0.date >= prevWeekStart && $0.date < calendar.date(byAdding: .day, value: 1, to: prevWeekEnd)! }
            .reduce(0.0) { $0 + $1.durationMinutes } / 60.0
    }

    func improvementPercentage(for subject: Subject) -> Double? {
        let prev = totalHoursPreviousWeek(for: subject)
        let curr = totalHoursThisWeek(for: subject)
        guard prev > 0 else { return curr > 0 ? 100 : nil }
        return ((curr - prev) / prev) * 100
    }

    var mostImprovedSubject: Subject? {
        subjects
            .compactMap { subject -> (Subject, Double)? in
                guard let pct = improvementPercentage(for: subject) else { return nil }
                return (subject, pct)
            }
            .max(by: { $0.1 < $1.1 })?
            .0
    }

    var weakestSubject: Subject? {
        let studied = subjects.filter { totalHoursThisWeek(for: $0) > 0 || totalHoursPreviousWeek(for: $0) > 0 }
        guard !studied.isEmpty else { return subjects.first }
        return studied.min(by: { totalHoursThisWeek(for: $0) < totalHoursThisWeek(for: $1) })
    }

    func streakConsistencyData(days: Int = 30) -> [(date: Date, studied: Bool)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return (0..<days).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return (date: date, studied: hasStudied(on: date))
        }
    }

    var consistencyPercentage: Double {
        let data = streakConsistencyData()
        guard !data.isEmpty else { return 0 }
        let studiedDays = data.filter(\.studied).count
        return Double(studiedDays) / Double(data.count) * 100
    }

    var studySuggestions: [StudySuggestion] {
        var suggestions: [StudySuggestion] = []
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())

        for subject in subjects {
            let lastSession = sessions
                .filter { $0.subjectId == subject.id }
                .sorted { $0.date > $1.date }
                .first

            if let lastSession {
                let daysSince = calendar.dateComponents([.day], from: calendar.startOfDay(for: lastSession.date), to: today).day ?? 0
                if daysSince >= 2 {
                    suggestions.append(StudySuggestion(
                        type: .neglectedSubject,
                        title: "Time to revisit",
                        message: "You haven't studied \(subject.name) in \(daysSince) days.",
                        iconName: "exclamationmark.triangle.fill",
                        colorName: "orange",
                        priority: daysSince >= 5 ? 0 : 1
                    ))
                }
            } else if !sessions.isEmpty {
                suggestions.append(StudySuggestion(
                    type: .neglectedSubject,
                    title: "Get started",
                    message: "You haven't studied \(subject.name) yet. Give it a try!",
                    iconName: "sparkles",
                    colorName: "purple",
                    priority: 2
                ))
            }

            let weeklyMinutes = totalHoursThisWeek(for: subject) * 60
            let weeklyGoal = Double(subject.dailyGoalMinutes) * 7
            if weeklyGoal > 0 {
                let progress = weeklyMinutes / weeklyGoal
                if progress >= 0.7 && progress < 1.0 {
                    let remaining = Int(weeklyGoal - weeklyMinutes)
                    suggestions.append(StudySuggestion(
                        type: .nearGoal,
                        title: "Almost there!",
                        message: "You're close to your weekly \(subject.name) goal \u{2014} just \(remaining) min to go.",
                        iconName: "target",
                        colorName: "green",
                        priority: 0
                    ))
                } else if progress >= 1.0 {
                    suggestions.append(StudySuggestion(
                        type: .nearGoal,
                        title: "Goal crushed!",
                        message: "You hit your weekly \(subject.name) goal. Keep the momentum!",
                        iconName: "checkmark.seal.fill",
                        colorName: "green",
                        priority: 3
                    ))
                }
            }

            if let pct = improvementPercentage(for: subject), pct > 20 {
                suggestions.append(StudySuggestion(
                    type: .improvement,
                    title: "On fire",
                    message: "\(subject.name) is up \(Int(pct))% from last week. Great progress!",
                    iconName: "arrow.up.right",
                    colorName: "blue",
                    priority: 2
                ))
            }
        }

        if currentStreak > 0 {
            let hasSessionToday = sessions.contains { calendar.isDate($0.date, inSameDayAs: today) }
            if !hasSessionToday {
                suggestions.append(StudySuggestion(
                    type: .streakRisk,
                    title: "Don't break it!",
                    message: "Study today to keep your \(currentStreak)-day streak alive.",
                    iconName: "flame.fill",
                    colorName: "red",
                    priority: 0
                ))
            }
        }

        let consistency = consistencyPercentage
        if consistency < 50 && consistency > 0 {
            suggestions.append(StudySuggestion(
                type: .consistency,
                title: "Build the habit",
                message: "You studied \(Int(consistency))% of the last 30 days. Aim for consistency!",
                iconName: "chart.line.uptrend.xyaxis",
                colorName: "teal",
                priority: 1
            ))
        }

        return suggestions.sorted { $0.priority < $1.priority }
    }

    private func saveSubjects() {
        database.saveCollection(subjects, forKey: subjectsKey)
    }

    private func saveSessions() {
        database.saveCollection(sessions, forKey: sessionsKey)
    }

    private func saveBreakDiscipline() {
        database.saveCollection(breakDisciplineRecords, forKey: breakDisciplineKey)
    }

    private func saveDistractions() {
        database.saveCollection(distractionEvents, forKey: distractionsKey)
    }

    func extendTimer(byMinutes minutes: Int = 5) {
        guard isTimerRunning else { return }
        sessionExtensionsUsed += 1
        if timerMode == .pomodoro && pomodoroPhase == .focus {
            pomodoroRemainingSeconds += minutes * 60
        } else if timerMode == .timer {
            customTimerMinutes += minutes
            customTimerRemainingSeconds += minutes * 60
        }
    }

    var sessionElapsedFormatted: String {
        let h = timerSeconds / 3600
        let m = (timerSeconds % 3600) / 60
        let s = timerSeconds % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    var dailyGoalProgress: Double {
        let totalGoal = subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
        guard totalGoal > 0 else { return 0 }
        let currentMinutes = todayTotalMinutes + Double(timerSeconds) / 60.0
        return min(currentMinutes / Double(totalGoal), 1.0)
    }

    var dailyGoalRemainingMinutes: Int {
        let totalGoal = subjects.reduce(0) { $0 + $1.dailyGoalMinutes }
        let studied = Int(todayTotalMinutes) + (timerSeconds / 60)
        return max(totalGoal - studied, 0)
    }

    func pauseSession() {
        guard isTimerRunning, !isSessionPaused else { return }
        isSessionPaused = true
        pauseStartDate = Date()
    }

    func resumeSession() {
        guard isTimerRunning, isSessionPaused, let sessionId = currentSessionId else { return }
        let duration = Int(Date().timeIntervalSince(pauseStartDate ?? Date()))
        totalPauseDurationSeconds += duration
        distractionEvents.append(DistractionEvent(
            sessionId: sessionId,
            type: .sessionPaused,
            durationSeconds: duration
        ))
        isSessionPaused = false
        pauseStartDate = nil
        saveDistractions()
    }

    func recordAppLeft() {
        guard isTimerRunning, let sessionId = currentSessionId else { return }
        appLeftDate = Date()
        distractionEvents.append(DistractionEvent(
            sessionId: sessionId,
            type: .appLeft,
            durationSeconds: 0
        ))
        saveDistractions()
    }

    func recordAppReturned() {
        guard isTimerRunning, let leftDate = appLeftDate else { return }
        if let last = distractionEvents.last, last.type == .appLeft {
            let duration = Int(Date().timeIntervalSince(leftDate))
            distractionEvents[distractionEvents.count - 1] = DistractionEvent(
                id: last.id,
                sessionId: last.sessionId,
                date: last.date,
                type: .appLeft,
                durationSeconds: duration
            )
            saveDistractions()
        }
        appLeftDate = nil
    }

    func recordFocusBroken() {
        guard isTimerRunning, let sessionId = currentSessionId else { return }
        distractionEvents.append(DistractionEvent(
            sessionId: sessionId,
            type: .focusBroken,
            durationSeconds: 0
        ))
        saveDistractions()
    }

    var todayDistractions: [DistractionEvent] {
        let calendar = Calendar.current
        return distractionEvents.filter { calendar.isDateInToday($0.date) }
    }

    var weeklyDistractions: [DistractionEvent] {
        let calendar = Calendar.current
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        return distractionEvents.filter { $0.date >= weekAgo }
    }

    func distractionsForDate(_ date: Date) -> [DistractionEvent] {
        let calendar = Calendar.current
        return distractionEvents.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }

    // MARK: - Best Study Time Analysis

    struct HourlyProductivity {
        let hour: Int
        let totalMinutes: Double
        let sessionCount: Int
        let averageMinutes: Double
    }

    var hourlyProductivityData: [HourlyProductivity] {
        let calendar = Calendar.current
        var hourBuckets: [Int: (totalMinutes: Double, count: Int)] = [:]

        for session in sessions {
            let hour = calendar.component(.hour, from: session.date)
            let existing = hourBuckets[hour] ?? (0, 0)
            hourBuckets[hour] = (existing.totalMinutes + session.durationMinutes, existing.count + 1)
        }

        return (0..<24).compactMap { hour in
            guard let bucket = hourBuckets[hour], bucket.count > 0 else { return nil }
            return HourlyProductivity(
                hour: hour,
                totalMinutes: bucket.totalMinutes,
                sessionCount: bucket.count,
                averageMinutes: bucket.totalMinutes / Double(bucket.count)
            )
        }
    }

    var bestStudyTimeWindow: (startHour: Int, endHour: Int, avgMinutes: Double)? {
        guard sessions.count >= 3 else { return nil }

        let calendar = Calendar.current
        var hourBuckets: [Int: (totalMinutes: Double, count: Int)] = [:]

        for session in sessions {
            let hour = calendar.component(.hour, from: session.date)
            let existing = hourBuckets[hour] ?? (0, 0)
            hourBuckets[hour] = (existing.totalMinutes + session.durationMinutes, existing.count + 1)
        }

        var bestWindowStart = 0
        var bestWindowScore: Double = 0

        for startHour in 0..<24 {
            var windowScore: Double = 0
            for offset in 0..<2 {
                let h = (startHour + offset) % 24
                if let bucket = hourBuckets[h] {
                    windowScore += bucket.totalMinutes
                }
            }
            if windowScore > bestWindowScore {
                bestWindowScore = windowScore
                bestWindowStart = startHour
            }
        }

        guard bestWindowScore > 0 else { return nil }

        let endHour = (bestWindowStart + 2) % 24
        var totalMin: Double = 0
        var totalCount: Int = 0
        for offset in 0..<2 {
            let h = (bestWindowStart + offset) % 24
            if let bucket = hourBuckets[h] {
                totalMin += bucket.totalMinutes
                totalCount += bucket.count
            }
        }
        let avg = totalCount > 0 ? totalMin / Double(totalCount) : 0

        return (startHour: bestWindowStart, endHour: endHour, avgMinutes: avg)
    }

    var bestStudyTimeFormatted: String {
        guard let window = bestStudyTimeWindow else { return "Not enough data" }
        return "\(formatHour(window.startHour))–\(formatHour(window.endHour))"
    }

    var bestStudyTimePeriod: String {
        guard let window = bestStudyTimeWindow else { return "Study more to find out" }
        let h = window.startHour
        if h >= 5 && h < 9 { return "Early Morning" }
        if h >= 9 && h < 12 { return "Morning" }
        if h >= 12 && h < 14 { return "Midday" }
        if h >= 14 && h < 17 { return "Afternoon" }
        if h >= 17 && h < 20 { return "Evening" }
        if h >= 20 && h < 23 { return "Night" }
        return "Late Night"
    }

    var bestStudyTimeIcon: String {
        guard let window = bestStudyTimeWindow else { return "clock" }
        let h = window.startHour
        if h >= 5 && h < 12 { return "sunrise.fill" }
        if h >= 12 && h < 17 { return "sun.max.fill" }
        if h >= 17 && h < 21 { return "sunset.fill" }
        return "moon.stars.fill"
    }

    private func formatHour(_ hour: Int) -> String {
        let h = hour % 12 == 0 ? 12 : hour % 12
        let ampm = hour < 12 ? "AM" : "PM"
        return "\(h) \(ampm)"
    }

    var bestStudyDayFormatted: String {
        guard let date = bestStudyDayDate else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: date)
    }

    var totalStudyDays: Int {
        let calendar = Calendar.current
        let uniqueDays = Set(sessions.map { calendar.startOfDay(for: $0.date) })
        return uniqueDays.count
    }

    var focusPercentageToday: Double {
        let totalStudySeconds = todayTotalMinutes * 60
        guard totalStudySeconds > 0 else { return 100 }
        let distractionSeconds = Double(todayDistractions.reduce(0) { $0 + $1.durationSeconds })
        let focusSeconds = max(totalStudySeconds - distractionSeconds, 0)
        return (focusSeconds / totalStudySeconds) * 100
    }

    var focusPercentageWeekly: Double {
        let calendar = Calendar.current
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: Date()) ?? Date()
        let weeklySessions = sessions.filter { $0.date >= weekAgo }
        let totalStudySeconds = weeklySessions.reduce(0.0) { $0 + Double($1.durationSeconds) }
        guard totalStudySeconds > 0 else { return 100 }
        let distractionSeconds = Double(weeklyDistractions.reduce(0) { $0 + $1.durationSeconds })
        let focusSeconds = max(totalStudySeconds - distractionSeconds, 0)
        return (focusSeconds / totalStudySeconds) * 100
    }

    var averageSessionLengthMinutes: Double {
        guard !sessions.isEmpty else { return 0 }
        let totalMinutes = sessions.reduce(0.0) { $0 + $1.durationMinutes }
        return totalMinutes / Double(sessions.count)
    }

    var averageDistractionsPerSession: Double {
        guard !sessions.isEmpty else { return 0 }
        let sessionIds = Set(distractionEvents.map { $0.sessionId })
        guard !sessionIds.isEmpty else { return 0 }
        return Double(distractionEvents.count) / Double(sessions.count)
    }

    // MARK: - Heatmap Data

    struct HeatmapDay: Identifiable {
        let id = UUID()
        let date: Date
        let minutes: Double
        let sessionCount: Int
        var studied: Bool { minutes > 0 }
    }

    func heatmapData(months: Int = 6) -> [HeatmapDay] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let totalDays = months * 30
        guard let startDate = calendar.date(byAdding: .day, value: -totalDays + 1, to: today) else { return [] }

        let sessionsByDay: [Date: (minutes: Double, count: Int)] = {
            var dict: [Date: (Double, Int)] = [:]
            for session in sessions {
                let day = calendar.startOfDay(for: session.date)
                let existing = dict[day] ?? (0, 0)
                dict[day] = (existing.0 + session.durationMinutes, existing.1 + 1)
            }
            return dict
        }()

        var days: [HeatmapDay] = []
        var current = startDate
        while current <= today {
            let data = sessionsByDay[current]
            days.append(HeatmapDay(
                date: current,
                minutes: data?.minutes ?? 0,
                sessionCount: data?.count ?? 0
            ))
            current = calendar.date(byAdding: .day, value: 1, to: current) ?? today.addingTimeInterval(86400)
        }
        return days
    }

    func longestStreakEver() -> (length: Int, startDate: Date?, endDate: Date?) {
        let calendar = Calendar.current
        let studiedDays = Set(sessions.map { calendar.startOfDay(for: $0.date) }).sorted()
        guard !studiedDays.isEmpty else { return (0, nil, nil) }

        var best = 1
        var bestStart = studiedDays[0]
        var bestEnd = studiedDays[0]
        var current = 1
        var currentStart = studiedDays[0]

        for i in 1..<studiedDays.count {
            let diff = calendar.dateComponents([.day], from: studiedDays[i - 1], to: studiedDays[i]).day ?? 0
            if diff == 1 {
                current += 1
            } else {
                if current > best {
                    best = current
                    bestStart = currentStart
                    bestEnd = studiedDays[i - 1]
                }
                current = 1
                currentStart = studiedDays[i]
            }
        }
        if current > best {
            best = current
            bestStart = currentStart
            bestEnd = studiedDays.last ?? currentStart
        }
        return (best, bestStart, bestEnd)
    }

    var totalMissedDays: Int {
        let calendar = Calendar.current
        guard let firstSession = sessions.min(by: { $0.date < $1.date }) else { return 0 }
        let start = calendar.startOfDay(for: firstSession.date)
        let today = calendar.startOfDay(for: Date())
        let totalDays = (calendar.dateComponents([.day], from: start, to: today).day ?? 0) + 1
        return max(totalDays - totalStudyDays, 0)
    }

    func weeklyDistractionData() -> [(label: String, count: Int, isToday: Bool)] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        return (0..<7).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let count = distractionsForDate(date).count
            let label = String(formatter.string(from: date).prefix(2))
            return (label: label, count: count, isToday: offset == 0)
        }
    }
}
