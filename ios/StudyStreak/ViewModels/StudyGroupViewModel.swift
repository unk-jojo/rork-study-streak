import SwiftUI

@Observable
class StudyGroupViewModel {
    var groups: [StudyGroup] = []
    var activities: [GroupActivity] = []
    var searchText: String = ""
    var selectedFilter: GroupFilter = .all
    var showCreateGroup: Bool = false
    var showJoinConfirmation: Bool = false
    var groupToJoin: StudyGroup?
    var showJoinByCode: Bool = false
    var joinCode: String = ""
    var selectedMember: GroupMember?
    var selectedMemberGroup: StudyGroup?
    var showVoiceChat: Bool = false
    var voiceChatGroupId: UUID?
    var showShareContent: Bool = false
    var sharedHomework: [UUID: [SharedHomework]] = [:]
    var sharedClasses: [UUID: [SharedClass]] = [:]

    private let groupsKey = "study_groups"
    private let database = DatabaseService.shared

    enum GroupFilter: String, CaseIterable {
        case all = "All"
        case joined = "My Groups"
        case discover = "Discover"
    }

    var filteredGroups: [StudyGroup] {
        let filtered: [StudyGroup]
        switch selectedFilter {
        case .all:
            filtered = groups
        case .joined:
            filtered = groups.filter(\.isJoined)
        case .discover:
            filtered = groups.filter { !$0.isJoined }
        }

        if searchText.isEmpty {
            return filtered
        }
        return filtered.filter { $0.name.localizedStandardContains(searchText) || $0.description.localizedStandardContains(searchText) || $0.subject.localizedStandardContains(searchText) }
    }

    var joinedGroups: [StudyGroup] {
        groups.filter(\.isJoined)
    }

    var onlineCount: Int {
        groups.flatMap(\.members).filter(\.isOnline).count
    }

    var totalStudyMinutesToday: Int {
        joinedGroups.flatMap(\.members).filter(\.isCurrentUser).reduce(0) { $0 + $1.weeklyMinutes / 7 }
    }

    init() {
        loadGroups()
        if groups.isEmpty {
            groups = Self.sampleGroups
            saveGroups()
        }
        activities = Self.sampleActivities
        loadSampleSharedContent()
    }

    func joinGroup(_ group: StudyGroup) {
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else { return }
        groups[index].isJoined = true
        groups[index].memberCount += 1
        let you = GroupMember(name: "You", avatarEmoji: "🎓", weeklyMinutes: 0, currentStreak: 0, isCurrentUser: true, isOnline: true, xpPoints: 100)
        groups[index].members.append(you)
        saveGroups()
    }

    func leaveGroup(_ group: StudyGroup) {
        guard let index = groups.firstIndex(where: { $0.id == group.id }) else { return }
        groups[index].isJoined = false
        groups[index].memberCount = max(groups[index].memberCount - 1, 0)
        groups[index].members.removeAll(where: \.isCurrentUser)
        saveGroups()
    }

    func createGroup(name: String, description: String, emoji: String, colorName: String, weeklyGoal: Int, subject: String) {
        let you = GroupMember(name: "You", avatarEmoji: "🎓", weeklyMinutes: 0, currentStreak: 0, isCurrentUser: true, isOnline: true, xpPoints: 100)
        let defaultMilestones = [
            GroupMilestone(title: "First Session", description: "Complete 1 group study session", icon: "play.circle.fill", requirement: 1),
            GroupMilestone(title: "Squad Goals", description: "Reach 5 members", icon: "person.3.fill", requirement: 5, current: 1),
            GroupMilestone(title: "100 Hour Club", description: "Log 100 total group hours", icon: "clock.fill", requirement: 6000),
            GroupMilestone(title: "Streak Masters", description: "All members hit 7-day streak", icon: "flame.fill", requirement: 7),
        ]
        let group = StudyGroup(
            name: name,
            description: description,
            emoji: emoji,
            memberCount: 1,
            members: [you],
            isJoined: true,
            weeklyGoalMinutes: weeklyGoal,
            colorName: colorName,
            challenges: [
                GroupChallenge(title: "First Week Sprint", description: "Hit the weekly goal as a group", icon: "bolt.fill", targetMinutes: weeklyGoal, reward: "100 XP")
            ],
            subject: subject,
            milestones: defaultMilestones
        )
        groups.insert(group, at: 0)
        saveGroups()
    }

    func createChallenge(groupId: UUID, title: String, description: String, icon: String, targetHours: Int, durationDays: Int, reward: String) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let challenge = GroupChallenge(
            title: title,
            description: description,
            icon: icon,
            targetMinutes: targetHours * 60,
            endDate: Date().addingTimeInterval(Double(durationDays) * 24 * 3600),
            participants: groups[index].members.map(\.name),
            reward: reward
        )
        groups[index].challenges.append(challenge)
        saveGroups()
    }

    func sendMessage(to groupId: UUID, text: String, replyTo: GroupMessage? = nil) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let message = GroupMessage(senderName: "You", senderEmoji: "🎓", text: text, isCurrentUser: true, replyToId: replyTo?.id, replyToName: replyTo?.senderName)
        groups[index].messages.append(message)
        saveGroups()
        simulateReply(groupId: groupId)
    }

    func sendEncouragement(to groupId: UUID, memberName: String) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let message = GroupMessage(senderName: "You", senderEmoji: "🎓", text: "Great work, \(memberName)! Keep it up! 💪", isCurrentUser: true, messageType: .encouragement)
        groups[index].messages.append(message)
        saveGroups()
    }

    func toggleReaction(groupId: UUID, messageId: UUID, emoji: String) {
        guard let gIdx = groups.firstIndex(where: { $0.id == groupId }),
              let mIdx = groups[gIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }

        if let rIdx = groups[gIdx].messages[mIdx].reactions.firstIndex(where: { $0.emoji == emoji }) {
            groups[gIdx].messages[mIdx].reactions[rIdx].count += 1
        } else {
            groups[gIdx].messages[mIdx].reactions.append(GroupMessageReaction(emoji: emoji, count: 1))
        }
        saveGroups()
    }

    func pinMessage(groupId: UUID, messageId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        groups[index].pinnedMessageId = groups[index].pinnedMessageId == messageId ? nil : messageId
        saveGroups()
    }

    func startLiveSession(groupId: UUID, topic: String) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let session = LiveGroupSession(topic: topic, activeParticipants: ["You"])
        groups[index].liveSession = session

        let activity = GroupActivity(memberName: "You", memberEmoji: "🎓", message: "Started a live study session: \(topic)", type: .session)
        activities.insert(activity, at: 0)
        saveGroups()
    }

    func endLiveSession(groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        groups[index].liveSession = nil
        saveGroups()
    }

    func startStudyRoom(groupId: UUID, ambiance: StudyRoom.Ambiance, focusMode: StudyRoom.FocusType, pomodoroMinutes: Int, breakMinutes: Int) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        let you = RoomParticipant(name: "You", avatarEmoji: "🎓", status: .studying, currentTask: "Studying")
        let otherParticipants: [RoomParticipant] = groups[index].members
            .filter { !$0.isCurrentUser && $0.isOnline }
            .prefix(3)
            .map { RoomParticipant(name: $0.name, avatarEmoji: $0.avatarEmoji, status: .studying, minutesInRoom: Int.random(in: 5...45), currentTask: ["Problem sets", "Reading ch.4", "Review notes", "Practice exam"].randomElement() ?? "Studying") }

        groups[index].studyRoom = StudyRoom(
            isActive: true,
            ambiance: ambiance,
            focusMode: focusMode,
            pomodoroMinutes: pomodoroMinutes,
            breakMinutes: breakMinutes,
            participants: [you] + otherParticipants
        )
        saveGroups()
    }

    func leaveStudyRoom(groupId: UUID) {
        guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
        groups[index].studyRoom = nil
        saveGroups()
    }

    func joinByCode(_ code: String) -> Bool {
        let upperCode = code.uppercased().trimmingCharacters(in: .whitespaces)
        guard let index = groups.firstIndex(where: { $0.inviteCode == upperCode && !$0.isJoined }) else { return false }
        groups[index].isJoined = true
        groups[index].memberCount += 1
        let you = GroupMember(name: "You", avatarEmoji: "🎓", weeklyMinutes: 0, currentStreak: 0, isCurrentUser: true, isOnline: true, xpPoints: 100)
        groups[index].members.append(you)
        saveGroups()
        return true
    }

    func leaderboard(for group: StudyGroup) -> [GroupMember] {
        group.members.sorted { $0.weeklyMinutes > $1.weeklyMinutes }
    }

    func rank(for member: GroupMember, in group: StudyGroup) -> Int {
        let sorted = leaderboard(for: group)
        return (sorted.firstIndex(where: { $0.id == member.id }) ?? 0) + 1
    }

    private func simulateReply(groupId: UUID) {
        Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.0)))
            guard let index = groups.firstIndex(where: { $0.id == groupId }) else { return }
            let botMembers = groups[index].members.filter { !$0.isCurrentUser }
            guard let responder = botMembers.randomElement() else { return }

            let replies = [
                "Nice! Let's keep going 📚",
                "I just finished a 30-min session!",
                "Who wants to study together later? 🤔",
                "Great progress everyone! 🔥",
                "Almost hit my weekly goal!",
                "Can someone explain chapter 5?",
                "Let's crush it this week 💪",
                "Study break time ☕",
                "Just entered the study room! Join me 🏠",
                "This challenge is tough but we got this 🎯",
            ]

            let reply = GroupMessage(senderName: responder.name, senderEmoji: responder.avatarEmoji, text: replies.randomElement() ?? "👍", reactions: [GroupMessageReaction(emoji: "👍", count: Int.random(in: 1...3))])
            groups[index].messages.append(reply)
            saveGroups()
        }
    }

    private func loadGroups() {
        if let decoded = database.loadCollection(forKey: groupsKey, as: [StudyGroup].self) {
            groups = decoded
        }
    }

    private func saveGroups() {
        database.saveCollection(groups, forKey: groupsKey)
    }

    func startVoiceChat(groupId: UUID) {
        voiceChatGroupId = groupId
        showVoiceChat = true
    }

    func sharedHomeworkForGroup(_ groupId: UUID) -> [SharedHomework] {
        sharedHomework[groupId] ?? []
    }

    func sharedClassesForGroup(_ groupId: UUID) -> [SharedClass] {
        sharedClasses[groupId] ?? []
    }

    func shareHomework(_ assignment: Assignment, groupId: UUID) {
        let shared = SharedHomework(
            assignmentTitle: assignment.title,
            className: assignment.className,
            dueDate: assignment.dueDate,
            sharedBy: "You",
            sharedByEmoji: "\u{1F393}",
            type: assignment.type.rawValue
        )
        var list = sharedHomework[groupId] ?? []
        list.insert(shared, at: 0)
        sharedHomework[groupId] = list
    }

    func shareClass(_ classPeriod: ClassPeriod, groupId: UUID) {
        let shared = SharedClass(
            className: classPeriod.name,
            teacher: classPeriod.teacher,
            schedule: classPeriod.daysString,
            colorName: classPeriod.colorName,
            sharedBy: "You",
            sharedByEmoji: "\u{1F393}"
        )
        var list = sharedClasses[groupId] ?? []
        list.insert(shared, at: 0)
        sharedClasses[groupId] = list
    }

    private func loadSampleSharedContent() {
        guard let firstGroup = groups.first else { return }
        sharedHomework[firstGroup.id] = [
            SharedHomework(assignmentTitle: "Integration Practice", className: "AP Calculus", dueDate: Date().addingTimeInterval(2 * 86400), sharedBy: "Alex Chen", sharedByEmoji: "\u{1F9D1}\u{200D}\u{1F4BB}"),
            SharedHomework(assignmentTitle: "Chapter 5 Review", className: "AP Calculus", dueDate: Date().addingTimeInterval(4 * 86400), sharedBy: "Sarah Kim", sharedByEmoji: "\u{1F469}\u{200D}\u{1F52C}"),
        ]
        sharedClasses[firstGroup.id] = [
            SharedClass(className: "AP Calculus BC", teacher: "Mr. Johnson", schedule: "Mon, Wed, Fri", colorName: "blue", sharedBy: "Marcus Rivera", sharedByEmoji: "\u{1F4DA}"),
        ]
    }

    static let sampleGroups: [StudyGroup] = [
        StudyGroup(
            name: "AP Calculus Grinders",
            description: "Preparing for AP Calc exam together. Daily problem sets and study sessions.",
            emoji: "📐",
            memberCount: 12,
            members: [
                GroupMember(name: "Alex Chen", avatarEmoji: "🧑‍💻", weeklyMinutes: 420, currentStreak: 14, isOnline: true, totalSessionsThisWeek: 6, xpPoints: 2400, badges: ["🔥", "⚡", "🏆"], bestStreak: 21, totalLifetimeMinutes: 12600),
                GroupMember(name: "Sarah Kim", avatarEmoji: "👩‍🔬", weeklyMinutes: 380, currentStreak: 10, isOnline: false, lastActive: Date().addingTimeInterval(-1800), totalSessionsThisWeek: 5, xpPoints: 1900, badges: ["📚", "⭐"], bestStreak: 15, totalLifetimeMinutes: 9500),
                GroupMember(name: "Marcus Rivera", avatarEmoji: "📚", weeklyMinutes: 350, currentStreak: 21, isOnline: true, totalSessionsThisWeek: 7, xpPoints: 3200, badges: ["🔥", "🏆", "💎"], bestStreak: 30, totalLifetimeMinutes: 18000),
                GroupMember(name: "Priya Patel", avatarEmoji: "🎯", weeklyMinutes: 310, currentStreak: 7, isOnline: false, lastActive: Date().addingTimeInterval(-7200), totalSessionsThisWeek: 4, xpPoints: 1200, badges: ["⭐"], bestStreak: 12, totalLifetimeMinutes: 6200),
                GroupMember(name: "Jordan Lee", avatarEmoji: "🧠", weeklyMinutes: 290, currentStreak: 5, totalSessionsThisWeek: 3, xpPoints: 800, bestStreak: 8, totalLifetimeMinutes: 4800),
            ],
            isJoined: true,
            weeklyGoalMinutes: 300,
            colorName: "blue",
            messages: [
                GroupMessage(senderName: "Alex Chen", senderEmoji: "🧑‍💻", text: "Just finished derivatives practice! 🎉", timestamp: Date().addingTimeInterval(-600), reactions: [GroupMessageReaction(emoji: "🔥", count: 3)]),
                GroupMessage(senderName: "Sarah Kim", senderEmoji: "👩‍🔬", text: "Can someone help with integration by parts?", timestamp: Date().addingTimeInterval(-1200), reactions: [GroupMessageReaction(emoji: "👍", count: 2)]),
                GroupMessage(senderName: "Marcus Rivera", senderEmoji: "📚", text: "Sure! Let me share my notes", timestamp: Date().addingTimeInterval(-900), messageType: .encouragement),
            ],
            challenges: [
                GroupChallenge(title: "Weekend Warrior", description: "Study 2 hours this weekend", icon: "bolt.fill", targetMinutes: 120, currentMinutes: 85, endDate: Date().addingTimeInterval(2 * 24 * 3600), participants: ["Alex", "Sarah", "Marcus"], reward: "75 XP"),
                GroupChallenge(title: "Streak Master", description: "Everyone maintain a 7-day streak", icon: "flame.fill", targetMinutes: 420, currentMinutes: 300, endDate: Date().addingTimeInterval(5 * 24 * 3600), participants: ["Alex", "Marcus"], reward: "150 XP"),
            ],
            liveSession: LiveGroupSession(topic: "Integration Review", startTime: Date().addingTimeInterval(-1800), activeParticipants: ["Alex Chen", "Marcus Rivera"]),
            subject: "Mathematics",
            milestones: [
                GroupMilestone(title: "First Session", description: "Complete 1 group study session", icon: "play.circle.fill", isUnlocked: true, unlockedDate: Date().addingTimeInterval(-30 * 24 * 3600), requirement: 1, current: 1),
                GroupMilestone(title: "Squad Goals", description: "Reach 5 members", icon: "person.3.fill", isUnlocked: true, unlockedDate: Date().addingTimeInterval(-20 * 24 * 3600), requirement: 5, current: 12),
                GroupMilestone(title: "100 Hour Club", description: "Log 100 total group hours", icon: "clock.fill", requirement: 6000, current: 4200),
                GroupMilestone(title: "Challenge Champions", description: "Complete 5 challenges", icon: "flag.checkered", requirement: 5, current: 3),
            ]
        ),
        StudyGroup(
            name: "Science Olympiad Team",
            description: "Practice sessions for upcoming competition. Focus on physics and chemistry.",
            emoji: "🔬",
            memberCount: 8,
            members: [
                GroupMember(name: "Emily Zhang", avatarEmoji: "⚗️", weeklyMinutes: 500, currentStreak: 18, isOnline: true, totalSessionsThisWeek: 8, xpPoints: 3600, badges: ["🔥", "💎", "🏆"], bestStreak: 25, totalLifetimeMinutes: 22000),
                GroupMember(name: "David Park", avatarEmoji: "🔭", weeklyMinutes: 440, currentStreak: 12, isOnline: true, totalSessionsThisWeek: 6, xpPoints: 2800, badges: ["⚡", "⭐"], bestStreak: 18, totalLifetimeMinutes: 15000),
                GroupMember(name: "Aisha Mohammed", avatarEmoji: "🧬", weeklyMinutes: 390, currentStreak: 9, totalSessionsThisWeek: 5, xpPoints: 2100, badges: ["📚"], bestStreak: 14, totalLifetimeMinutes: 11000),
            ],
            weeklyGoalMinutes: 420,
            colorName: "green",
            messages: [
                GroupMessage(senderName: "Emily Zhang", senderEmoji: "⚗️", text: "Lab prep tomorrow - don't forget your goggles!", timestamp: Date().addingTimeInterval(-3600)),
            ],
            challenges: [
                GroupChallenge(title: "Competition Prep", description: "Complete 10 practice exams", icon: "doc.text.fill", targetMinutes: 600, currentMinutes: 420, endDate: Date().addingTimeInterval(10 * 24 * 3600), reward: "200 XP"),
            ],
            subject: "Science",
            milestones: [
                GroupMilestone(title: "First Session", description: "Complete 1 group study session", icon: "play.circle.fill", isUnlocked: true, requirement: 1, current: 1),
                GroupMilestone(title: "100 Hour Club", description: "Log 100 total group hours", icon: "clock.fill", requirement: 6000, current: 4800),
            ]
        ),
        StudyGroup(
            name: "Late Night Lit Club",
            description: "Reading and essay writing group. Share your best work and get feedback.",
            emoji: "📖",
            memberCount: 15,
            members: [
                GroupMember(name: "Olivia Brown", avatarEmoji: "✍️", weeklyMinutes: 360, currentStreak: 11, isOnline: false, totalSessionsThisWeek: 5, xpPoints: 2200, bestStreak: 16, totalLifetimeMinutes: 13000),
                GroupMember(name: "Noah Wilson", avatarEmoji: "📝", weeklyMinutes: 320, currentStreak: 8, totalSessionsThisWeek: 4, xpPoints: 1600, bestStreak: 12, totalLifetimeMinutes: 8000),
                GroupMember(name: "Sophia Davis", avatarEmoji: "🎭", weeklyMinutes: 280, currentStreak: 15, isOnline: true, totalSessionsThisWeek: 6, xpPoints: 2900, badges: ["🔥", "📚"], bestStreak: 20, totalLifetimeMinutes: 16000),
                GroupMember(name: "Liam Taylor", avatarEmoji: "📕", weeklyMinutes: 240, currentStreak: 6, totalSessionsThisWeek: 3, xpPoints: 900, bestStreak: 9, totalLifetimeMinutes: 5400),
            ],
            weeklyGoalMinutes: 240,
            colorName: "purple",
            subject: "Literature"
        ),
        StudyGroup(
            name: "CS Study Squad",
            description: "Algorithms, data structures, and coding challenges. LeetCode grind.",
            emoji: "💻",
            memberCount: 20,
            members: [
                GroupMember(name: "Ryan Nguyen", avatarEmoji: "👨‍💻", weeklyMinutes: 600, currentStreak: 30, isOnline: true, totalSessionsThisWeek: 10, xpPoints: 5200, badges: ["🔥", "💎", "🏆", "⚡"], bestStreak: 45, totalLifetimeMinutes: 36000),
                GroupMember(name: "Grace Li", avatarEmoji: "🖥️", weeklyMinutes: 520, currentStreak: 22, isOnline: true, totalSessionsThisWeek: 8, xpPoints: 4100, badges: ["🔥", "🏆"], bestStreak: 28, totalLifetimeMinutes: 24000),
                GroupMember(name: "Ethan Moore", avatarEmoji: "⌨️", weeklyMinutes: 480, currentStreak: 16, totalSessionsThisWeek: 7, xpPoints: 3400, badges: ["⚡", "📚"], bestStreak: 20, totalLifetimeMinutes: 18000),
            ],
            weeklyGoalMinutes: 480,
            colorName: "orange",
            challenges: [
                GroupChallenge(title: "LeetCode Marathon", description: "Solve 20 problems this week", icon: "chevron.left.forwardslash.chevron.right", targetMinutes: 600, currentMinutes: 450, endDate: Date().addingTimeInterval(3 * 24 * 3600), reward: "300 XP"),
            ],
            subject: "Computer Science"
        ),
        StudyGroup(
            name: "Pre-Med Warriors",
            description: "MCAT prep and biology deep dives. We're all in this together.",
            emoji: "🩺",
            memberCount: 6,
            members: [
                GroupMember(name: "Isabella Garcia", avatarEmoji: "🏥", weeklyMinutes: 540, currentStreak: 25, isOnline: false, totalSessionsThisWeek: 9, xpPoints: 4500, badges: ["🔥", "💎", "🏆"], bestStreak: 35, totalLifetimeMinutes: 30000),
                GroupMember(name: "Mason Johnson", avatarEmoji: "🧪", weeklyMinutes: 460, currentStreak: 19, totalSessionsThisWeek: 7, xpPoints: 3700, badges: ["🔥", "⚡"], bestStreak: 22, totalLifetimeMinutes: 20000),
            ],
            weeklyGoalMinutes: 360,
            colorName: "red",
            subject: "Biology"
        ),
    ]

    static let sampleActivities: [GroupActivity] = [
        GroupActivity(memberName: "Alex Chen", memberEmoji: "🧑‍💻", message: "Completed a 45-min Calculus session", timestamp: Date().addingTimeInterval(-1800), type: .session),
        GroupActivity(memberName: "Sarah Kim", memberEmoji: "👩‍🔬", message: "Hit a 10-day streak! 🔥", timestamp: Date().addingTimeInterval(-3600), type: .streak),
        GroupActivity(memberName: "Ryan Nguyen", memberEmoji: "👨‍💻", message: "Completed the LeetCode Marathon challenge!", timestamp: Date().addingTimeInterval(-5400), type: .challenge),
        GroupActivity(memberName: "Marcus Rivera", memberEmoji: "📚", message: "Earned the \"Study Master\" badge", timestamp: Date().addingTimeInterval(-7200), type: .badge),
        GroupActivity(memberName: "Emily Zhang", memberEmoji: "⚗️", message: "Reached 500 minutes this week! 🎉", timestamp: Date().addingTimeInterval(-10800), type: .milestone),
        GroupActivity(memberName: "Priya Patel", memberEmoji: "🎯", message: "Just joined AP Calculus Grinders", timestamp: Date().addingTimeInterval(-14400), type: .joined),
        GroupActivity(memberName: "Jordan Lee", memberEmoji: "🧠", message: "Completed a 30-min Science session", timestamp: Date().addingTimeInterval(-21600), type: .session),
        GroupActivity(memberName: "Grace Li", memberEmoji: "🖥️", message: "Hit a 22-day streak! 🔥", timestamp: Date().addingTimeInterval(-28800), type: .streak),
    ]
}
