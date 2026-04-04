import SwiftUI

@Observable
class AccountabilityPartnerViewModel {
    var partners: [AccountabilityPartner] = []
    var reminders: [PartnerReminder] = []
    var pacts: [StudyPact] = []
    var availableFriends: [Friend] = Friend.sampleFriends
    var challenges: [PartnerChallenge] = []
    var milestones: [PartnerMilestone] = []
    var studySessions: [PartnerStudySession] = []
    var showPairSheet: Bool = false
    var showReminderSheet: Bool = false
    var showCreatePact: Bool = false
    var showCreateChallenge: Bool = false
    var showQuickMessage: Bool = false
    var showMoodPicker: Bool = false
    var showScheduleSession: Bool = false
    var selectedPartner: AccountabilityPartner?
    var quickMessagePartner: AccountabilityPartner?
    var reminderMessage: String = ""
    var searchText: String = ""
    var myMood: PartnerMood = .focused
    var myTodayMinutes: Int = 72
    var myCurrentStreak: Int = 14
    var myStreakFreezes: Int = 2
    var nudgedPartnerId: UUID?
    var encouragedPartnerId: UUID?
    var reactedPartnerId: UUID?
    var selectedLeaderboardMetric: LeaderboardMetric = .streak
    var customMessage: String = ""
    var showVoiceChat: Bool = false
    var voiceChatPartner: AccountabilityPartner?
    var showShareContent: Bool = false
    var sharedHomework: [SharedHomework] = []
    var sharedClasses: [SharedClass] = []
    var schedulePartner: AccountabilityPartner?

    enum LeaderboardMetric: String, CaseIterable {
        case streak = "Streak"
        case weekly = "Weekly"
        case today = "Today"
    }

    private let partnersKey = "accountability_partners"
    private let remindersKey = "accountability_reminders"
    private let pactsKey = "accountability_pacts"
    private let challengesKey = "accountability_challenges"
    private let sessionsKey = "accountability_sessions"
    private let database = DatabaseService.shared

    var unreadReminders: Int {
        reminders.filter { !$0.isRead }.count
    }

    var filteredAvailableFriends: [Friend] {
        let pairedIds = Set(partners.map(\.id))
        let available = availableFriends.filter { !pairedIds.contains($0.id) }
        if searchText.isEmpty { return available }
        return available.filter { $0.name.localizedStandardContains(searchText) }
    }

    var combinedWeeklyMinutes: Int {
        partners.reduce(0) { $0 + $1.weeklyMinutes } + 320
    }

    var activePacts: [StudyPact] {
        pacts.filter(\.isActive)
    }

    var totalPartnerHours: Double {
        Double(partners.reduce(0) { $0 + $1.weeklyMinutes }) / 60.0
    }

    var studyingNowPartners: [AccountabilityPartner] {
        partners.filter(\.isStudyingNow)
    }

    var upcomingSessions: [PartnerStudySession] {
        studySessions.filter(\.isUpcoming).sorted { $0.date < $1.date }
    }

    var recentSessions: [PartnerStudySession] {
        studySessions.filter(\.isCompleted).sorted { $0.date > $1.date }
    }

    var totalSessionMinutes: Int {
        studySessions.filter(\.isCompleted).reduce(0) { $0 + $1.durationMinutes }
    }

    struct LeaderboardEntry: Identifiable {
        let id: UUID
        let name: String
        let emoji: String
        let value: Int
        let isMe: Bool
    }

    func leaderboard(for metric: LeaderboardMetric) -> [LeaderboardEntry] {
        var entries: [LeaderboardEntry] = []

        let myEntry = LeaderboardEntry(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000000001")!,
            name: "You",
            emoji: "🙋",
            value: metric == .streak ? myCurrentStreak : (metric == .weekly ? 320 : myTodayMinutes),
            isMe: true
        )
        entries.append(myEntry)

        for partner in partners {
            let val: Int
            switch metric {
            case .streak: val = partner.partnerStreak
            case .weekly: val = partner.weeklyMinutes
            case .today: val = partner.todayMinutes
            }
            entries.append(LeaderboardEntry(id: partner.id, name: partner.firstName, emoji: partner.avatarEmoji, value: val, isMe: false))
        }

        return entries.sorted { $0.value > $1.value }
    }

    var topPartner: AccountabilityPartner? {
        partners.max(by: { $0.partnerStreak < $1.partnerStreak })
    }

    var avgCompatibility: Int {
        guard !partners.isEmpty else { return 0 }
        return partners.reduce(0) { $0 + $1.compatibilityScore } / partners.count
    }

    var activeChallenges: [PartnerChallenge] {
        challenges.filter { $0.isActive && !$0.isExpired }
    }

    var completedChallenges: [PartnerChallenge] {
        challenges.filter { !$0.isActive || $0.isExpired }
    }

    var weeklyInsight: WeeklyInsight {
        let totalPartnerMin = partners.reduce(0) { $0 + $1.weeklyMinutes }
        let avgPartnerMin = partners.isEmpty ? 0 : totalPartnerMin / partners.count
        let myWeeklyMin = 320
        let diff = myWeeklyMin - avgPartnerMin
        let trend: WeeklyInsight.Trend = diff > 30 ? .ahead : (diff < -30 ? .behind : .onPar)
        return WeeklyInsight(myMinutes: myWeeklyMin, avgPartnerMinutes: avgPartnerMin, trend: trend, activeChallenges: activeChallenges.count, completedPacts: pacts.filter { !$0.isActive }.count)
    }

    struct WeeklyInsight {
        let myMinutes: Int
        let avgPartnerMinutes: Int
        let trend: Trend
        let activeChallenges: Int
        let completedPacts: Int

        enum Trend {
            case ahead, behind, onPar

            var label: String {
                switch self {
                case .ahead: return "Ahead of your partners"
                case .behind: return "Your partners are ahead"
                case .onPar: return "Neck and neck"
                }
            }

            var icon: String {
                switch self {
                case .ahead: return "arrow.up.right"
                case .behind: return "arrow.down.right"
                case .onPar: return "equal"
                }
            }

            var color: Color {
                switch self {
                case .ahead: return .green
                case .behind: return .orange
                case .onPar: return .blue
                }
            }
        }
    }

    init() {
        loadPartners()
        loadReminders()
        loadPacts()
        loadChallenges()
        loadSessions()
        if partners.isEmpty {
            loadSamplePartners()
        }
        if pacts.isEmpty {
            loadSamplePacts()
        }
        if challenges.isEmpty {
            loadSampleChallenges()
        }
        if studySessions.isEmpty {
            loadSampleSessions()
        }
        buildMilestones()
        loadSampleSharedContent()
    }

    func pairWithFriend(_ friend: Friend) {
        let styles: [StudyStyle] = [.earlyBird, .nightOwl, .marathoner, .sprinter, .balanced, .weekendWarrior]
        let partner = AccountabilityPartner(
            id: friend.id,
            name: friend.name,
            avatarEmoji: friend.avatarEmoji,
            currentStreak: friend.currentStreak,
            partnerStreak: Int.random(in: 1...friend.currentStreak),
            todayMinutes: Int.random(in: 0...120),
            weeklyMinutes: friend.totalMinutes / 4,
            lastActiveDate: Date().addingTimeInterval(-Double.random(in: 0...86400)),
            isPaired: true,
            lastStudiedSubject: ["Calculus", "Physics", "Biology", "Literature", "CS"].randomElement(),
            isStudyingNow: friend.isStudying,
            currentSessionSubject: friend.currentSubject,
            studyStyle: styles.randomElement() ?? .balanced,
            streakFreezes: Int.random(in: 0...3),
            lastMessagePreview: "Hey, ready to study?"
        )
        partners.append(partner)
        savePartners()

        let reminder = PartnerReminder(
            fromPartnerName: friend.name,
            fromEmoji: friend.avatarEmoji,
            message: "You're now study partners! Let's crush it together! 🎉",
            type: .celebration
        )
        reminders.insert(reminder, at: 0)
        saveReminders()
    }

    func unpairPartner(_ partner: AccountabilityPartner) {
        partners.removeAll { $0.id == partner.id }
        pacts.removeAll { $0.partnerName == partner.name }
        savePartners()
        savePacts()
    }

    func sendReminder(to partner: AccountabilityPartner, message: String) {
        let reminder = PartnerReminder(
            fromPartnerName: "You",
            fromEmoji: "🙋",
            message: message,
            type: .nudge
        )
        reminders.insert(reminder, at: 0)
        saveReminders()
    }

    func markReminderRead(_ reminder: PartnerReminder) {
        guard let index = reminders.firstIndex(where: { $0.id == reminder.id }) else { return }
        reminders[index].isRead = true
        saveReminders()
    }

    func markAllRemindersRead() {
        for i in reminders.indices {
            reminders[i].isRead = true
        }
        saveReminders()
    }

    func nudgePartner(_ partner: AccountabilityPartner) {
        nudgedPartnerId = partner.id
        let nudges = [
            "Hey! Time to study! 📚",
            "Don't break the streak! 🔥",
            "Let's crush today's goal together! 💪",
            "Your study buddy misses you! 🤗",
            "Quick session? Even 15 mins counts! ⏱️"
        ]
        let message = nudges.randomElement() ?? nudges[0]
        sendReminder(to: partner, message: message)

        Task {
            try? await Task.sleep(for: .seconds(2))
            nudgedPartnerId = nil
        }
    }

    func createPact(with partner: AccountabilityPartner, dailyGoal: Int, days: Int) {
        let pact = StudyPact(
            partnerName: partner.name,
            partnerEmoji: partner.avatarEmoji,
            dailyGoalMinutes: dailyGoal,
            endDate: Date().addingTimeInterval(Double(days) * 86400),
            myCompletedDays: [Date()],
            partnerCompletedDays: [Date().addingTimeInterval(-86400)]
        )
        pacts.append(pact)
        savePacts()
    }

    func sendEncouragement(to partner: AccountabilityPartner) {
        encouragedPartnerId = partner.id
        let messages = [
            "You're doing amazing! Keep it up! ⭐",
            "So proud of your progress! 🌟",
            "That study streak is impressive! 🔥",
            "You inspire me to study harder! 💪",
            "Great work today, partner! 🎯"
        ]
        let message = messages.randomElement() ?? messages[0]
        let reminder = PartnerReminder(
            fromPartnerName: "You → \(partner.firstName)",
            fromEmoji: "💝",
            message: message,
            type: .celebration
        )
        reminders.insert(reminder, at: 0)
        saveReminders()

        Task {
            try? await Task.sleep(for: .seconds(2))
            encouragedPartnerId = nil
        }
    }

    func sendQuickMessage(_ template: QuickMessageTemplate, to partner: AccountabilityPartner) {
        let reminder = PartnerReminder(
            fromPartnerName: "You → \(partner.firstName)",
            fromEmoji: "💬",
            message: template.rawValue,
            type: .nudge
        )
        reminders.insert(reminder, at: 0)
        saveReminders()

        if let idx = partners.firstIndex(where: { $0.id == partner.id }) {
            partners[idx].lastMessagePreview = template.rawValue
            savePartners()
        }
    }

    func sendCustomMessage(_ text: String, to partner: AccountabilityPartner) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let reminder = PartnerReminder(
            fromPartnerName: "You → \(partner.firstName)",
            fromEmoji: "💬",
            message: text,
            type: .nudge
        )
        reminders.insert(reminder, at: 0)
        saveReminders()

        if let idx = partners.firstIndex(where: { $0.id == partner.id }) {
            partners[idx].lastMessagePreview = text
            savePartners()
        }
        customMessage = ""
    }

    func createChallenge(with partner: AccountabilityPartner, title: String, type: ChallengeType, target: Int, days: Int) {
        let challenge = PartnerChallenge(
            title: title,
            description: "\(type.rawValue) challenge with \(partner.firstName)",
            partnerName: partner.name,
            partnerEmoji: partner.avatarEmoji,
            type: type,
            targetValue: target,
            myProgress: Int.random(in: 0...target / 4),
            partnerProgress: Int.random(in: 0...target / 4),
            endDate: Date().addingTimeInterval(Double(days) * 86400)
        )
        challenges.append(challenge)
        saveChallenges()

        let reminder = PartnerReminder(
            fromPartnerName: "System",
            fromEmoji: "⚔️",
            message: "New challenge started with \(partner.firstName): \(title)!",
            type: .celebration
        )
        reminders.insert(reminder, at: 0)
        saveReminders()
    }

    func forfeitChallenge(_ challenge: PartnerChallenge) {
        guard let idx = challenges.firstIndex(where: { $0.id == challenge.id }) else { return }
        challenges[idx].isActive = false
        saveChallenges()
    }

    func sendReaction(_ emoji: String, to partner: AccountabilityPartner) {
        reactedPartnerId = partner.id
        if let idx = partners.firstIndex(where: { $0.id == partner.id }) {
            partners[idx].reactionEmoji = emoji
            savePartners()
        }

        let reminder = PartnerReminder(
            fromPartnerName: "You → \(partner.firstName)",
            fromEmoji: emoji,
            message: "Reacted with \(emoji)",
            type: .celebration
        )
        reminders.insert(reminder, at: 0)
        saveReminders()

        Task {
            try? await Task.sleep(for: .seconds(2))
            reactedPartnerId = nil
            if let idx = partners.firstIndex(where: { $0.id == partner.id }) {
                partners[idx].reactionEmoji = nil
                savePartners()
            }
        }
    }

    func useStreakFreeze() {
        guard myStreakFreezes > 0 else { return }
        myStreakFreezes -= 1
        let reminder = PartnerReminder(
            fromPartnerName: "System",
            fromEmoji: "🧊",
            message: "Streak freeze used! Your streak is safe for today.",
            type: .milestone
        )
        reminders.insert(reminder, at: 0)
        saveReminders()
    }

    func scheduleSession(with partner: AccountabilityPartner, subject: String, date: Date, duration: Int, type: PartnerStudySession.SessionType) {
        let session = PartnerStudySession(
            partnerName: partner.name,
            partnerEmoji: partner.avatarEmoji,
            subject: subject,
            durationMinutes: duration,
            date: date,
            type: type,
            isCompleted: false
        )
        studySessions.append(session)
        saveSessions()

        if let idx = partners.firstIndex(where: { $0.id == partner.id }) {
            partners[idx].nextScheduledSession = date
            savePartners()
        }

        let reminder = PartnerReminder(
            fromPartnerName: "System",
            fromEmoji: "📅",
            message: "Study session scheduled with \(partner.firstName): \(subject)",
            type: .pactReminder
        )
        reminders.insert(reminder, at: 0)
        saveReminders()
    }

    private func loadSamplePartners() {
        partners = [
            AccountabilityPartner(
                name: "Alex Chen",
                avatarEmoji: "🧑‍💻",
                currentStreak: 12,
                partnerStreak: 8,
                todayMinutes: 45,
                weeklyMinutes: 320,
                lastActiveDate: Date(),
                pactGoalMinutes: 60,
                pactCompletedDays: 5,
                pactTotalDays: 7,
                totalSessionsTogether: 18,
                lastStudiedSubject: "Calculus",
                mood: .focused,
                isStudyingNow: true,
                currentSessionSubject: "Calculus",
                sharedSubjects: ["Calculus", "Physics"],
                joinedDate: Date().addingTimeInterval(-14 * 86400),
                studyStyle: .earlyBird,
                streakFreezes: 2,
                lastMessagePreview: "Let's crush today's goal! 💪",
                nextScheduledSession: Date().addingTimeInterval(3 * 3600),
                totalMinutesTogether: 1440
            ),
            AccountabilityPartner(
                name: "Sarah Kim",
                avatarEmoji: "👩‍🔬",
                currentStreak: 8,
                partnerStreak: 5,
                todayMinutes: 0,
                weeklyMinutes: 210,
                lastActiveDate: Date().addingTimeInterval(-43200),
                pactGoalMinutes: 45,
                pactCompletedDays: 3,
                pactTotalDays: 7,
                totalSessionsTogether: 11,
                lastStudiedSubject: "Chemistry",
                mood: .resting,
                sharedSubjects: ["Chemistry"],
                joinedDate: Date().addingTimeInterval(-21 * 86400),
                studyStyle: .nightOwl,
                streakFreezes: 1,
                lastMessagePreview: "Good luck on the test tomorrow! 🍀",
                totalMinutesTogether: 720
            ),
            AccountabilityPartner(
                name: "Marcus Rivera",
                avatarEmoji: "📚",
                currentStreak: 21,
                partnerStreak: 15,
                todayMinutes: 90,
                weeklyMinutes: 480,
                lastActiveDate: Date().addingTimeInterval(-1800),
                pactGoalMinutes: 90,
                pactCompletedDays: 6,
                pactTotalDays: 7,
                bestStreak: 28,
                totalSessionsTogether: 24,
                lastStudiedSubject: "Literature",
                mood: .motivated,
                isStudyingNow: true,
                currentSessionSubject: "Literature",
                sharedSubjects: ["Literature", "History"],
                joinedDate: Date().addingTimeInterval(-30 * 86400),
                studyStyle: .marathoner,
                streakFreezes: 3,
                lastMessagePreview: "Just finished chapter 12! 📖",
                nextScheduledSession: Date().addingTimeInterval(24 * 3600),
                totalMinutesTogether: 2160
            ),
        ]

        reminders = [
            PartnerReminder(fromPartnerName: "Alex Chen", fromEmoji: "🧑‍💻", message: "Let's crush today's goal together! 💪", sentDate: Date().addingTimeInterval(-1800), type: .nudge),
            PartnerReminder(fromPartnerName: "Marcus Rivera", fromEmoji: "📚", message: "Hit a 15-day streak! 🎉", sentDate: Date().addingTimeInterval(-3600), type: .milestone),
            PartnerReminder(fromPartnerName: "Sarah Kim", fromEmoji: "👩‍🔬", message: "Don't break the streak! 🔥", sentDate: Date().addingTimeInterval(-7200), isRead: true, type: .streakWarning),
            PartnerReminder(fromPartnerName: "Alex Chen", fromEmoji: "🧑‍💻", message: "Scheduled a study session for tomorrow 📅", sentDate: Date().addingTimeInterval(-10800), isRead: true, type: .pactReminder),
            PartnerReminder(fromPartnerName: "System", fromEmoji: "🏆", message: "You and Marcus completed 20+ sessions together!", sentDate: Date().addingTimeInterval(-14400), isRead: true, type: .milestone),
        ]
        savePartners()
        saveReminders()
    }

    private func loadSamplePacts() {
        guard !partners.isEmpty else { return }
        pacts = [
            StudyPact(
                partnerName: "Alex Chen",
                partnerEmoji: "🧑‍💻",
                dailyGoalMinutes: 60,
                startDate: Date().addingTimeInterval(-5 * 86400),
                endDate: Date().addingTimeInterval(2 * 86400),
                myCompletedDays: (0..<4).map { Date().addingTimeInterval(Double(-$0) * 86400) },
                partnerCompletedDays: (0..<5).map { Date().addingTimeInterval(Double(-$0) * 86400) }
            ),
            StudyPact(
                partnerName: "Marcus Rivera",
                partnerEmoji: "📚",
                dailyGoalMinutes: 90,
                startDate: Date().addingTimeInterval(-3 * 86400),
                endDate: Date().addingTimeInterval(4 * 86400),
                myCompletedDays: (0..<3).map { Date().addingTimeInterval(Double(-$0) * 86400) },
                partnerCompletedDays: (0..<3).map { Date().addingTimeInterval(Double(-$0) * 86400) }
            ),
        ]
        savePacts()
    }

    private func loadSampleChallenges() {
        guard !partners.isEmpty else { return }
        challenges = [
            PartnerChallenge(
                title: "Marathon Week",
                description: "Who can study more this week?",
                partnerName: "Alex Chen",
                partnerEmoji: "🧑‍💻",
                type: .totalMinutes,
                targetValue: 600,
                myProgress: 280,
                partnerProgress: 320,
                startDate: Date().addingTimeInterval(-3 * 86400),
                endDate: Date().addingTimeInterval(4 * 86400),
                reward: "🏆"
            ),
            PartnerChallenge(
                title: "Focus Master",
                description: "Reach the highest focus score",
                partnerName: "Marcus Rivera",
                partnerEmoji: "📚",
                type: .focusScore,
                targetValue: 90,
                myProgress: 72,
                partnerProgress: 68,
                startDate: Date().addingTimeInterval(-2 * 86400),
                endDate: Date().addingTimeInterval(5 * 86400),
                reward: "🧠"
            ),
            PartnerChallenge(
                title: "Session Sprint",
                description: "Complete the most study sessions",
                partnerName: "Sarah Kim",
                partnerEmoji: "👩‍🔬",
                type: .sessions,
                targetValue: 20,
                myProgress: 8,
                partnerProgress: 6,
                startDate: Date().addingTimeInterval(-4 * 86400),
                endDate: Date().addingTimeInterval(3 * 86400),
                reward: "⚡"
            ),
        ]
        saveChallenges()
    }

    private func loadSampleSessions() {
        guard !partners.isEmpty else { return }
        studySessions = [
            PartnerStudySession(partnerName: "Alex Chen", partnerEmoji: "🧑‍💻", subject: "Calculus", durationMinutes: 45, date: Date().addingTimeInterval(3 * 3600), type: .scheduled, isCompleted: false),
            PartnerStudySession(partnerName: "Marcus Rivera", partnerEmoji: "📚", subject: "Literature", durationMinutes: 60, date: Date().addingTimeInterval(24 * 3600), type: .scheduled, isCompleted: false),
            PartnerStudySession(partnerName: "Alex Chen", partnerEmoji: "🧑‍💻", subject: "Physics", durationMinutes: 55, date: Date().addingTimeInterval(-2 * 3600), type: .coStudy),
            PartnerStudySession(partnerName: "Marcus Rivera", partnerEmoji: "📚", subject: "History", durationMinutes: 40, date: Date().addingTimeInterval(-26 * 3600), type: .review),
            PartnerStudySession(partnerName: "Sarah Kim", partnerEmoji: "👩‍🔬", subject: "Chemistry", durationMinutes: 30, date: Date().addingTimeInterval(-50 * 3600), type: .quiz),
            PartnerStudySession(partnerName: "Alex Chen", partnerEmoji: "🧑‍💻", subject: "Calculus", durationMinutes: 75, date: Date().addingTimeInterval(-74 * 3600), type: .tutoring),
            PartnerStudySession(partnerName: "Marcus Rivera", partnerEmoji: "📚", subject: "Literature", durationMinutes: 50, date: Date().addingTimeInterval(-98 * 3600), type: .coStudy),
        ]
        saveSessions()
    }

    private func buildMilestones() {
        let partnerCount = partners.count
        let totalSessions = partners.reduce(0) { $0 + $1.totalSessionsTogether }
        let maxStreak = partners.map(\.partnerStreak).max() ?? 0

        milestones = [
            PartnerMilestone(title: "First Partner", icon: "person.2.fill", description: "Pair with your first study partner", unlockedDate: partnerCount >= 1 ? Date().addingTimeInterval(-14 * 86400) : nil, requirement: "1 partner"),
            PartnerMilestone(title: "Study Squad", icon: "person.3.fill", description: "Have 3 active study partners", unlockedDate: partnerCount >= 3 ? Date().addingTimeInterval(-7 * 86400) : nil, requirement: "3 partners"),
            PartnerMilestone(title: "Session Veteran", icon: "star.fill", description: "Complete 10 sessions together", unlockedDate: totalSessions >= 10 ? Date().addingTimeInterval(-5 * 86400) : nil, requirement: "10 sessions"),
            PartnerMilestone(title: "Streak Warrior", icon: "flame.fill", description: "Achieve a 7-day partner streak", unlockedDate: maxStreak >= 7 ? Date().addingTimeInterval(-3 * 86400) : nil, requirement: "7-day streak"),
            PartnerMilestone(title: "Pact Keeper", icon: "handshake.fill", description: "Complete 3 study pacts", unlockedDate: nil, requirement: "3 pacts"),
            PartnerMilestone(title: "Challenge Champion", icon: "trophy.fill", description: "Win 5 challenges", unlockedDate: nil, requirement: "5 wins"),
        ]
    }

    private func loadPartners() {
        guard let decoded = database.loadCollection(forKey: partnersKey, as: [AccountabilityPartner].self) else { return }
        partners = decoded
    }

    private func savePartners() {
        database.saveCollection(partners, forKey: partnersKey)
    }

    private func loadReminders() {
        guard let decoded = database.loadCollection(forKey: remindersKey, as: [PartnerReminder].self) else { return }
        reminders = decoded
    }

    private func saveReminders() {
        database.saveCollection(reminders, forKey: remindersKey)
    }

    private func loadPacts() {
        guard let decoded = database.loadCollection(forKey: pactsKey, as: [StudyPact].self) else { return }
        pacts = decoded
    }

    private func savePacts() {
        database.saveCollection(pacts, forKey: pactsKey)
    }

    private func loadChallenges() {
        guard let decoded = database.loadCollection(forKey: challengesKey, as: [PartnerChallenge].self) else { return }
        challenges = decoded
    }

    private func saveChallenges() {
        database.saveCollection(challenges, forKey: challengesKey)
    }

    private func loadSessions() {
        guard let decoded = database.loadCollection(forKey: sessionsKey, as: [PartnerStudySession].self) else { return }
        studySessions = decoded
    }

    private func saveSessions() {
        database.saveCollection(studySessions, forKey: sessionsKey)
    }

    func startVoiceChat(with partner: AccountabilityPartner) {
        voiceChatPartner = partner
        showVoiceChat = true
    }

    func shareHomework(_ assignment: Assignment) {
        let shared = SharedHomework(
            assignmentTitle: assignment.title,
            className: assignment.className,
            dueDate: assignment.dueDate,
            sharedBy: "You",
            sharedByEmoji: "🎓",
            type: assignment.type.rawValue
        )
        sharedHomework.insert(shared, at: 0)
    }

    func shareClass(_ classPeriod: ClassPeriod) {
        let shared = SharedClass(
            className: classPeriod.name,
            teacher: classPeriod.teacher,
            schedule: classPeriod.daysString,
            colorName: classPeriod.colorName,
            sharedBy: "You",
            sharedByEmoji: "🎓"
        )
        sharedClasses.insert(shared, at: 0)
    }

    private func loadSampleSharedContent() {
        guard !partners.isEmpty else { return }
        sharedHomework = [
            SharedHomework(assignmentTitle: "Derivatives Practice Set", className: "AP Calculus", dueDate: Date().addingTimeInterval(2 * 86400), sharedBy: "Alex Chen", sharedByEmoji: "🧑‍💻", sharedAt: Date().addingTimeInterval(-3600)),
            SharedHomework(assignmentTitle: "Lab Report: Titration", className: "Chemistry", dueDate: Date().addingTimeInterval(4 * 86400), sharedBy: "Sarah Kim", sharedByEmoji: "👩‍🔬", sharedAt: Date().addingTimeInterval(-7200)),
        ]
        sharedClasses = [
            SharedClass(className: "AP Calculus BC", teacher: "Mr. Johnson", schedule: "Mon, Wed, Fri", colorName: "blue", sharedBy: "Alex Chen", sharedByEmoji: "🧑‍💻", sharedAt: Date().addingTimeInterval(-14400)),
        ]
    }
}
