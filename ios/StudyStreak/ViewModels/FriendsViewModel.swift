import SwiftUI

@Observable
class FriendsViewModel {
    var friends: [Friend] = []
    var liveSessions: [LiveStudySession] = []
    var streakShares: [StreakShare] = []
    var friendChallenges: [FriendChallenge] = []
    var myFriendCode: String = ""
    var searchText: String = ""
    var showInviteSheet: Bool = false
    var showCreateSession: Bool = false
    var showAddFriend: Bool = false
    var showShareStreak: Bool = false
    var showContactsPicker: Bool = false
    var showCreateChallenge: Bool = false
    var addFriendCode: String = ""
    var addFriendError: String?
    var selectedSession: LiveStudySession?
    var selectedFriend: Friend?
    var nudgedFriendId: UUID?
    var showVoiceChat: Bool = false
    var voiceChatFriend: Friend?
    var showShareContent: Bool = false
    var sharedHomework: [SharedHomework] = []
    var sharedClasses: [SharedClass] = []
    var activityFeed: [FriendActivity] = []
    var friendSuggestions: [FriendSuggestion] = []
    var showFriendComparison: Bool = false
    var comparisonFriend: Friend?
    var myMood: StudyMood = .focused

    private let friendsKey = "study_friends"
    private let sessionsKey = "live_sessions"
    private let streakSharesKey = "streak_shares"
    private let friendCodeKey = "my_friend_code"
    private let database = DatabaseService.shared

    var onlineFriends: [Friend] {
        friends.filter(\.isOnline)
    }

    var studyingFriends: [Friend] {
        friends.filter(\.isStudying)
    }

    var filteredFriends: [Friend] {
        if searchText.isEmpty { return friends }
        return friends.filter { $0.name.localizedStandardContains(searchText) }
    }

    var activeSessions: [LiveStudySession] {
        liveSessions.filter(\.isActive)
    }

    var activeChallenges: [FriendChallenge] {
        friendChallenges.filter { $0.endDate > Date() && $0.isAccepted }
    }

    var leaderboard: [Friend] {
        friends.sorted { $0.weeklyMinutes > $1.weeklyMinutes }
    }

    var topThree: [Friend] {
        Array(leaderboard.prefix(3))
    }

    var totalFriendsStudyingToday: Int {
        friends.filter { $0.todayMinutes > 0 }.count
    }

    var combinedTodayMinutes: Int {
        friends.reduce(0) { $0 + $1.todayMinutes }
    }

    var friendsByMood: [StudyMood: [Friend]] {
        Dictionary(grouping: friends, by: \.mood)
    }

    var averageGroupStreak: Int {
        guard !friends.isEmpty else { return 0 }
        return friends.reduce(0) { $0 + $1.currentStreak } / friends.count
    }

    var mostActiveToday: Friend? {
        friends.max(by: { $0.todayMinutes < $1.todayMinutes })
    }

    var friendsWithSharedSubjects: [Friend] {
        let mySubjects = Set(["Math", "Physics", "CS"])
        return friends.filter { !Set($0.favoriteSubjects).intersection(mySubjects).isEmpty }
    }

    init() {
        loadData()
        if myFriendCode.isEmpty {
            myFriendCode = String(UUID().uuidString.prefix(8)).uppercased()
            database.setString(myFriendCode, forKey: friendCodeKey)
        }
        if friends.isEmpty {
            friends = Friend.sampleFriends
            saveFriends()
        }
        if liveSessions.isEmpty {
            liveSessions = Self.sampleSessions
        }
        if streakShares.isEmpty {
            streakShares = Self.sampleStreakShares
        }
        if friendChallenges.isEmpty {
            friendChallenges = Self.sampleChallenges
        }
        loadSampleSharedContent()
        loadActivityFeed()
        loadFriendSuggestions()
    }

    func addFriend(code: String) {
        let trimmed = code.trimmingCharacters(in: .whitespaces).uppercased()
        guard !trimmed.isEmpty else {
            addFriendError = "Please enter a friend code"
            return
        }
        guard !friends.contains(where: { $0.friendCode == trimmed }) else {
            addFriendError = "This friend is already added"
            return
        }
        guard trimmed != myFriendCode else {
            addFriendError = "That's your own code"
            return
        }

        let names = ["Taylor Swift", "Emma Watson", "Chris P.", "Sam Lee", "Jamie Fox", "Riley Chen"]
        let emojis = ["🎸", "📖", "🎮", "🏀", "🎨", "🔬"]
        let idx = abs(trimmed.hashValue) % names.count

        let friend = Friend(
            name: names[idx],
            avatarEmoji: emojis[idx],
            currentStreak: Int.random(in: 1...20),
            totalMinutes: Int.random(in: 500...5000),
            isOnline: Bool.random(),
            lastActive: Date().addingTimeInterval(-Double.random(in: 0...86400)),
            friendCode: trimmed
        )
        friends.insert(friend, at: 0)
        addFriendCode = ""
        addFriendError = nil
        saveFriends()
    }

    func removeFriend(_ friend: Friend) {
        friends.removeAll { $0.id == friend.id }
        saveFriends()
    }

    func importFromContacts(_ contacts: [DeviceContact]) {
        let emojis = ["📱", "📞", "👤", "🧑‍🎓", "👩‍💻", "🧑‍🏫", "📚", "✏️", "🎓", "💡"]
        for contact in contacts {
            guard !friends.contains(where: { $0.name == contact.fullName }) else { continue }
            let friend = Friend(
                name: contact.fullName,
                avatarEmoji: emojis[abs(contact.fullName.hashValue) % emojis.count],
                currentStreak: 0,
                totalMinutes: 0,
                isOnline: false,
                lastActive: Date()
            )
            friends.insert(friend, at: 0)
        }
        saveFriends()
    }

    func createLiveSession(subject: String, targetMinutes: Int) {
        let me = SessionParticipant(name: "You", avatarEmoji: "🎓", minutesStudied: 0)
        let session = LiveStudySession(
            hostName: "You",
            hostEmoji: "🎓",
            subject: subject,
            participants: [me],
            targetMinutes: targetMinutes
        )
        liveSessions.insert(session, at: 0)
        selectedSession = session
    }

    func joinSession(_ session: LiveStudySession) {
        guard let index = liveSessions.firstIndex(where: { $0.id == session.id }) else { return }
        let me = SessionParticipant(name: "You", avatarEmoji: "🎓", minutesStudied: 0)
        guard !liveSessions[index].participants.contains(where: { $0.name == "You" }) else { return }
        liveSessions[index].participants.append(me)
        selectedSession = liveSessions[index]
    }

    func leaveSession(_ session: LiveStudySession) {
        guard let index = liveSessions.firstIndex(where: { $0.id == session.id }) else { return }
        liveSessions[index].participants.removeAll { $0.name == "You" }
        if liveSessions[index].participants.isEmpty {
            liveSessions[index].isActive = false
        }
        selectedSession = nil
    }

    func endSession(_ session: LiveStudySession) {
        guard let index = liveSessions.firstIndex(where: { $0.id == session.id }) else { return }
        liveSessions[index].isActive = false
        selectedSession = nil
    }

    func shareStreak(streak: Int, totalHours: Double, message: String) {
        let share = StreakShare(
            senderName: "You",
            senderEmoji: "🎓",
            streak: streak,
            totalHours: totalHours,
            message: message
        )
        streakShares.insert(share, at: 0)
    }

    func nudgeFriend(_ friend: Friend) {
        nudgedFriendId = friend.id
        Task {
            try? await Task.sleep(for: .seconds(2))
            nudgedFriendId = nil
        }
    }

    func createChallenge(opponent: Friend, title: String, targetHours: Int, durationDays: Int) {
        let challenge = FriendChallenge(
            challengerName: "You",
            challengerEmoji: "🎓",
            opponentName: opponent.name,
            opponentEmoji: opponent.avatarEmoji,
            title: title,
            targetMinutes: targetHours * 60,
            challengerMinutes: Int.random(in: 30...120),
            opponentMinutes: Int.random(in: 20...100),
            endDate: Date().addingTimeInterval(Double(durationDays) * 24 * 3600)
        )
        friendChallenges.insert(challenge, at: 0)
    }

    func inviteFriendToSession(_ friend: Friend, session: LiveStudySession) {
    }

    func startVoiceChat(with friend: Friend) {
        voiceChatFriend = friend
        showVoiceChat = true
    }

    func compareFriend(_ friend: Friend) {
        comparisonFriend = friend
        showFriendComparison = true
    }

    func updateMood(_ mood: StudyMood) {
        myMood = mood
    }

    func shareHomework(_ assignment: Assignment) {
        let shared = SharedHomework(
            assignmentTitle: assignment.title,
            className: assignment.className,
            dueDate: assignment.dueDate,
            sharedBy: "You",
            sharedByEmoji: "\u{1F393}",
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
            sharedByEmoji: "\u{1F393}"
        )
        sharedClasses.insert(shared, at: 0)
    }

    private func loadActivityFeed() {
        activityFeed = [
            FriendActivity(friendName: "Alex Chen", friendEmoji: "🧑‍💻", type: .startedStudying, detail: "Calculus", timestamp: Date().addingTimeInterval(-180)),
            FriendActivity(friendName: "Marcus Rivera", friendEmoji: "📚", type: .achievedStreak, detail: "21 days", timestamp: Date().addingTimeInterval(-3600)),
            FriendActivity(friendName: "Sarah Kim", friendEmoji: "👩‍🔬", type: .completedGoal, detail: "90 min daily goal", timestamp: Date().addingTimeInterval(-5400)),
            FriendActivity(friendName: "Priya Patel", friendEmoji: "🎯", type: .startedStudying, detail: "Physics", timestamp: Date().addingTimeInterval(-7200)),
            FriendActivity(friendName: "Jordan Lee", friendEmoji: "🧠", type: .earnedBadge, detail: "Marathon Studier", timestamp: Date().addingTimeInterval(-14400)),
            FriendActivity(friendName: "Alex Chen", friendEmoji: "🧑‍💻", type: .sharedResource, detail: "Calc Notes Ch.7", timestamp: Date().addingTimeInterval(-21600)),
            FriendActivity(friendName: "Marcus Rivera", friendEmoji: "📚", type: .joinedSession, detail: "History Group", timestamp: Date().addingTimeInterval(-28800)),
            FriendActivity(friendName: "Sarah Kim", friendEmoji: "👩‍🔬", type: .moodUpdate, detail: "Motivated 🔥", timestamp: Date().addingTimeInterval(-36000)),
        ]
    }

    private func loadFriendSuggestions() {
        friendSuggestions = [
            FriendSuggestion(name: "Emily Zhang", emoji: "👩‍🎨", reason: "Shares 3 classes with you", mutualFriends: 2, subjects: ["Art History", "Literature"]),
            FriendSuggestion(name: "Ryan Okafor", emoji: "🧑‍🚀", reason: "Top studier in your school", mutualFriends: 4, subjects: ["Physics", "Engineering"]),
            FriendSuggestion(name: "Mia Tanaka", emoji: "👩‍💻", reason: "Similar study schedule", mutualFriends: 1, subjects: ["CS", "Math"]),
        ]
    }

    func addSuggestedFriend(_ suggestion: FriendSuggestion) {
        let friend = Friend(
            name: suggestion.name,
            avatarEmoji: suggestion.emoji,
            currentStreak: Int.random(in: 1...15),
            totalMinutes: Int.random(in: 500...4000),
            isOnline: Bool.random(),
            lastActive: Date().addingTimeInterval(-Double.random(in: 0...86400)),
            bio: "New friend!",
            favoriteSubjects: suggestion.subjects
        )
        friends.insert(friend, at: 0)
        friendSuggestions.removeAll { $0.id == suggestion.id }
        saveFriends()
    }

    func dismissSuggestion(_ suggestion: FriendSuggestion) {
        friendSuggestions.removeAll { $0.id == suggestion.id }
    }

    private func loadSampleSharedContent() {
        sharedHomework = [
            SharedHomework(assignmentTitle: "Physics Problem Set 7", className: "AP Physics", dueDate: Date().addingTimeInterval(3 * 86400), sharedBy: "Alex Chen", sharedByEmoji: "\u{1F9D1}\u{200D}\u{1F4BB}", sharedAt: Date().addingTimeInterval(-5400)),
            SharedHomework(assignmentTitle: "Essay: The Great Gatsby", className: "Literature", dueDate: Date().addingTimeInterval(5 * 86400), sharedBy: "Marcus Rivera", sharedByEmoji: "\u{1F4DA}", sharedAt: Date().addingTimeInterval(-10800)),
        ]
        sharedClasses = [
            SharedClass(className: "AP Physics C", teacher: "Dr. Smith", schedule: "Tue, Thu", colorName: "green", sharedBy: "Priya Patel", sharedByEmoji: "\u{1F3AF}", sharedAt: Date().addingTimeInterval(-21600)),
            SharedClass(className: "World History", teacher: "Ms. Davis", schedule: "Mon, Wed, Fri", colorName: "purple", sharedBy: "Sarah Kim", sharedByEmoji: "\u{1F469}\u{200D}\u{1F52C}", sharedAt: Date().addingTimeInterval(-43200)),
        ]
    }

    private func loadData() {
        if let decoded = database.loadCollection(forKey: friendsKey, as: [Friend].self) {
            friends = decoded
        }
        if let code = database.getString(forKey: friendCodeKey) {
            myFriendCode = code
        }
    }

    private func saveFriends() {
        database.saveCollection(friends, forKey: friendsKey)
    }

    static let sampleSessions: [LiveStudySession] = [
        LiveStudySession(
            hostName: "Alex Chen",
            hostEmoji: "🧑‍💻",
            subject: "Calculus",
            participants: [
                SessionParticipant(name: "Alex Chen", avatarEmoji: "🧑‍💻", minutesStudied: 34),
                SessionParticipant(name: "Sarah Kim", avatarEmoji: "👩‍🔬", minutesStudied: 28),
            ],
            startDate: Date().addingTimeInterval(-2040),
            targetMinutes: 60
        ),
        LiveStudySession(
            hostName: "Priya Patel",
            hostEmoji: "🎯",
            subject: "Physics",
            participants: [
                SessionParticipant(name: "Priya Patel", avatarEmoji: "🎯", minutesStudied: 15),
            ],
            startDate: Date().addingTimeInterval(-900),
            targetMinutes: 45
        ),
    ]

    static let sampleChallenges: [FriendChallenge] = [
        FriendChallenge(
            challengerName: "You",
            challengerEmoji: "🎓",
            opponentName: "Alex Chen",
            opponentEmoji: "🧑‍💻",
            title: "Weekend Study Sprint",
            targetMinutes: 300,
            challengerMinutes: 185,
            opponentMinutes: 210,
            endDate: Date().addingTimeInterval(3 * 24 * 3600)
        ),
        FriendChallenge(
            challengerName: "Marcus Rivera",
            challengerEmoji: "📚",
            opponentName: "You",
            opponentEmoji: "🎓",
            title: "7-Day Focus Challenge",
            targetMinutes: 600,
            challengerMinutes: 340,
            opponentMinutes: 290,
            endDate: Date().addingTimeInterval(5 * 24 * 3600)
        ),
    ]

    static let sampleStreakShares: [StreakShare] = [
        StreakShare(senderName: "Marcus Rivera", senderEmoji: "📚", streak: 21, totalHours: 109, message: "3 weeks strong! 💪", timestamp: Date().addingTimeInterval(-3600)),
        StreakShare(senderName: "Alex Chen", senderEmoji: "🧑‍💻", streak: 12, totalHours: 72, message: "New personal best!", timestamp: Date().addingTimeInterval(-7200)),
        StreakShare(senderName: "Sarah Kim", senderEmoji: "👩‍🔬", streak: 8, totalHours: 53, message: "Keeping it going 🔥", timestamp: Date().addingTimeInterval(-14400)),
        StreakShare(senderName: "Priya Patel", senderEmoji: "🎯", streak: 5, totalHours: 40, message: "Just getting started", timestamp: Date().addingTimeInterval(-28800)),
    ]
}
