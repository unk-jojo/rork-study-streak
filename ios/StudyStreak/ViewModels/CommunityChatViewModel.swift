import SwiftUI

@Observable
class CommunityChatViewModel {
    var channels: [CommunityChannel] = []
    var searchText: String = ""
    var selectedCategory: CommunityChannel.ChannelCategory?
    var onlineUsersCount: Int = 147
    var totalMembers: Int = 2340
    var onlineUsers: [OnlineUser] = []

    private let channelsKey = "community_channels"
    private let database = DatabaseService.shared

    var filteredChannels: [CommunityChannel] {
        var result = channels
        if let category = selectedCategory {
            result = result.filter { $0.category == category }
        }
        if !searchText.isEmpty {
            result = result.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.description.localizedStandardContains(searchText)
            }
        }
        return result
    }

    var pinnedChannels: [CommunityChannel] {
        channels.filter(\.isPinned)
    }

    var totalUnread: Int {
        channels.reduce(0) { $0 + $1.unreadCount }
    }

    var trendingChannels: [CommunityChannel] {
        Array(channels.sorted { $0.memberCount > $1.memberCount }.prefix(3))
    }

    init() {
        loadChannels()
        if channels.isEmpty {
            channels = Self.sampleChannels
            saveChannels()
        }
        onlineUsers = Self.sampleOnlineUsers
        simulateOnlineActivity()
    }

    private func simulateOnlineActivity() {
        Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 8...15)))
                let delta = Int.random(in: -3...5)
                onlineUsersCount = max(80, min(300, onlineUsersCount + delta))
            }
        }
    }

    func sendMessage(to channelId: UUID, text: String, replyTo: CommunityMessage? = nil) {
        guard let index = channels.firstIndex(where: { $0.id == channelId }) else {
            if let index = channels.indices.first {
                let message = CommunityMessage(
                    senderName: "You",
                    senderEmoji: "🎓",
                    senderBadge: "⚡",
                    text: text,
                    isCurrentUser: true,
                    replyToId: replyTo?.id,
                    replyToName: replyTo?.senderName,
                    replyToText: replyTo?.text
                )
                channels[index].messages.append(message)
                channels[index].lastMessagePreview = text
                channels[index].lastMessageTime = Date()
                saveChannels()
            }
            return
        }
        let message = CommunityMessage(
            senderName: "You",
            senderEmoji: "🎓",
            senderBadge: "⚡",
            text: text,
            isCurrentUser: true,
            replyToId: replyTo?.id,
            replyToName: replyTo?.senderName,
            replyToText: replyTo?.text
        )
        channels[index].messages.append(message)
        channels[index].lastMessagePreview = text
        channels[index].lastMessageTime = Date()
        saveChannels()
        simulateReply(channelId: channelId)
    }

    func deleteMessage(channelId: UUID, messageId: UUID) {
        guard let cIdx = channels.firstIndex(where: { $0.id == channelId }),
              let mIdx = channels[cIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }
        channels[cIdx].messages.remove(at: mIdx)
        saveChannels()
    }

    func editMessage(channelId: UUID, messageId: UUID, newText: String) {
        guard let cIdx = channels.firstIndex(where: { $0.id == channelId }),
              let mIdx = channels[cIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }
        channels[cIdx].messages[mIdx].text = newText
        channels[cIdx].messages[mIdx].isEdited = true
        saveChannels()
    }

    func toggleReaction(channelId: UUID, messageId: UUID, emoji: String) {
        guard let cIdx = channels.firstIndex(where: { $0.id == channelId }),
              let mIdx = channels[cIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }

        if let rIdx = channels[cIdx].messages[mIdx].reactions.firstIndex(where: { $0.emoji == emoji }) {
            channels[cIdx].messages[mIdx].reactions[rIdx].count += 1
        } else {
            channels[cIdx].messages[mIdx].reactions.append(CommunityReaction(emoji: emoji, count: 1))
        }
        saveChannels()
    }

    func markAsRead(channelId: UUID) {
        guard let index = channels.firstIndex(where: { $0.id == channelId }) else { return }
        channels[index].unreadCount = 0
        saveChannels()
    }

    func togglePin(channelId: UUID) {
        guard let index = channels.firstIndex(where: { $0.id == channelId }) else { return }
        channels[index].isPinned.toggle()
        saveChannels()
    }

    func createChannel(name: String, description: String, icon: String, colorName: String, category: CommunityChannel.ChannelCategory) {
        let channel = CommunityChannel(
            name: name,
            icon: icon,
            description: description,
            colorName: colorName,
            memberCount: 1,
            category: category
        )
        channels.insert(channel, at: 0)
        saveChannels()
    }

    func createPost(channelId: UUID, text: String, messageType: CommunityMessage.MessageType = .text) {
        let targetIndex: Int
        if let index = channels.firstIndex(where: { $0.id == channelId }) {
            targetIndex = index
        } else if let first = channels.indices.first {
            targetIndex = first
        } else {
            return
        }
        let message = CommunityMessage(
            senderName: "You",
            senderEmoji: "🎓",
            senderBadge: "⚡",
            text: text,
            isCurrentUser: true,
            messageType: messageType
        )
        channels[targetIndex].messages.append(message)
        channels[targetIndex].lastMessagePreview = text
        channels[targetIndex].lastMessageTime = Date()
        saveChannels()
        simulateReply(channelId: channels[targetIndex].id)
    }

    func toggleMessagePin(channelId: UUID, messageId: UUID) {
        guard let cIdx = channels.firstIndex(where: { $0.id == channelId }),
              let mIdx = channels[cIdx].messages.firstIndex(where: { $0.id == messageId }) else { return }
        channels[cIdx].messages[mIdx].isPinned.toggle()
        saveChannels()
    }

    private func simulateReply(channelId: UUID) {
        Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...4.0)))
            guard let index = channels.firstIndex(where: { $0.id == channelId }) else { return }

            let bots: [(name: String, emoji: String, badge: String?)] = [
                ("Alex Chen", "🧑‍💻", "🔥"),
                ("Sarah Kim", "👩‍🔬", "⭐"),
                ("Marcus R.", "📚", "💎"),
                ("Priya P.", "🎯", nil),
                ("Emily Z.", "⚗️", "🏆"),
                ("Ryan N.", "👨‍💻", "⚡"),
                ("Grace Li", "🖥️", nil),
                ("Olivia B.", "✍️", "📚"),
                ("David P.", "🔭", nil),
                ("Sophia D.", "🎭", "🔥"),
            ]

            let lastUserMsg = channels[index].messages.last(where: \.isCurrentUser)?.text.lowercased() ?? ""

            let replies: [String]
            if lastUserMsg.contains("help") || lastUserMsg.contains("stuck") {
                replies = [
                    "What topic do you need help with? 🤔",
                    "I can help! Send me the details",
                    "Check out the pinned resources, they're super helpful!",
                    "I had the same issue — here's what worked for me...",
                    "Let's work through it together 💪",
                ]
            } else if lastUserMsg.contains("exam") || lastUserMsg.contains("test") {
                replies = [
                    "Good luck! You've got this! 🍀",
                    "Make sure to get enough sleep before the exam 😴",
                    "Practice problems are key — do as many as you can",
                    "I'm studying for the same one! Study group tonight?",
                    "Remember: deep breathing before the test helps a lot 🧘",
                ]
            } else if lastUserMsg.contains("study") || lastUserMsg.contains("studying") {
                replies = [
                    "What are you working on? 📚",
                    "Nice! How many hours have you put in today?",
                    "Pomodoro technique is a game changer!",
                    "Let's race — who can study longer today? 🏁",
                    "Keep it up! Consistency is everything 🔑",
                ]
            } else {
                replies = [
                    "That's a great point! 👏",
                    "Anyone else studying for midterms?",
                    "Just finished a 2-hour session 💪",
                    "Can someone explain this concept?",
                    "I found a really good resource for this",
                    "Good luck everyone! We got this 🔥",
                    "Who wants to form a study group?",
                    "This is so helpful, thanks!",
                    "I'm struggling with this too 😅",
                    "Let's do a group study session tonight!",
                    "Has anyone taken this course before?",
                    "Pro tip: use active recall for studying",
                    "The exam is next week, stay focused! 📖",
                    "Thanks for sharing! Really helpful 🙏",
                    "I just hit a 14-day study streak!",
                ]
            }

            let bot = bots.randomElement()!
            let reply = CommunityMessage(
                senderName: bot.name,
                senderEmoji: bot.emoji,
                senderBadge: bot.badge,
                text: replies.randomElement() ?? "👍",
                reactions: Bool.random() ? [CommunityReaction(emoji: ["👍", "🔥", "❤️", "💯"].randomElement()!, count: Int.random(in: 1...5))] : []
            )
            channels[index].messages.append(reply)
            channels[index].lastMessagePreview = reply.text
            channels[index].lastMessageTime = Date()
            saveChannels()
        }
    }

    private func loadChannels() {
        if let decoded = database.loadCollection(forKey: channelsKey, as: [CommunityChannel].self) {
            channels = decoded
        }
    }

    private func saveChannels() {
        database.saveCollection(channels, forKey: channelsKey)
    }

    static let sampleChannels: [CommunityChannel] = [
        CommunityChannel(
            name: "General",
            icon: "bubble.left.and.bubble.right.fill",
            description: "Chat about anything study-related",
            colorName: "blue",
            memberCount: 1847,
            unreadCount: 5,
            lastMessagePreview: "Anyone else pulling an all-nighter? 😅",
            lastMessageTime: Date().addingTimeInterval(-120),
            isPinned: true,
            category: .general,
            messages: [
                CommunityMessage(senderName: "Alex Chen", senderEmoji: "🧑‍💻", senderBadge: "🔥", text: "Hey everyone! How's studying going?", timestamp: Date().addingTimeInterval(-3600), reactions: [CommunityReaction(emoji: "👋", count: 12)]),
                CommunityMessage(senderName: "Sarah Kim", senderEmoji: "👩‍🔬", senderBadge: "⭐", text: "Just finished my chemistry notes! Feeling productive 📝", timestamp: Date().addingTimeInterval(-2400), reactions: [CommunityReaction(emoji: "🔥", count: 8), CommunityReaction(emoji: "💪", count: 5)]),
                CommunityMessage(senderName: "Marcus R.", senderEmoji: "📚", senderBadge: "💎", text: "Anyone want to do a group study session for calculus?", timestamp: Date().addingTimeInterval(-1800)),
                CommunityMessage(senderName: "Priya P.", senderEmoji: "🎯", text: "I'm down! What time works?", timestamp: Date().addingTimeInterval(-1200), replyToId: nil, replyToName: "Marcus R.", replyToText: "Anyone want to do a group study session for calculus?"),
                CommunityMessage(senderName: "Emily Z.", senderEmoji: "⚗️", senderBadge: "🏆", text: "Anyone else pulling an all-nighter? 😅", timestamp: Date().addingTimeInterval(-120), reactions: [CommunityReaction(emoji: "😂", count: 15), CommunityReaction(emoji: "☕", count: 9)]),
            ]
        ),
        CommunityChannel(
            name: "Study Tips",
            icon: "lightbulb.fill",
            description: "Share your best study techniques and hacks",
            colorName: "orange",
            memberCount: 1256,
            unreadCount: 3,
            lastMessagePreview: "Pomodoro technique changed my life!",
            lastMessageTime: Date().addingTimeInterval(-600),
            isPinned: true,
            category: .general,
            messages: [
                CommunityMessage(senderName: "Ryan N.", senderEmoji: "👨‍💻", senderBadge: "⚡", text: "Pro tip: Active recall > re-reading notes. Test yourself constantly!", timestamp: Date().addingTimeInterval(-7200), reactions: [CommunityReaction(emoji: "💯", count: 24), CommunityReaction(emoji: "🧠", count: 11)]),
                CommunityMessage(senderName: "Grace Li", senderEmoji: "🖥️", text: "Spaced repetition with Anki is amazing for med school 🩺", timestamp: Date().addingTimeInterval(-5400), reactions: [CommunityReaction(emoji: "👍", count: 8)]),
                CommunityMessage(senderName: "Olivia B.", senderEmoji: "✍️", senderBadge: "📚", text: "Pomodoro technique changed my life!", timestamp: Date().addingTimeInterval(-600), reactions: [CommunityReaction(emoji: "🔥", count: 6)]),
            ]
        ),
        CommunityChannel(
            name: "Math Help",
            icon: "function",
            description: "Get help with math problems and concepts",
            colorName: "purple",
            memberCount: 892,
            unreadCount: 0,
            lastMessagePreview: "Can someone help with integration?",
            lastMessageTime: Date().addingTimeInterval(-1800),
            category: .subjects,
            messages: [
                CommunityMessage(senderName: "David P.", senderEmoji: "🔭", text: "Can someone help with integration by parts?", timestamp: Date().addingTimeInterval(-3600)),
                CommunityMessage(senderName: "Alex Chen", senderEmoji: "🧑‍💻", senderBadge: "🔥", text: "Sure! The formula is ∫u dv = uv - ∫v du. Pick u as the part that simplifies when differentiated.", timestamp: Date().addingTimeInterval(-3000), reactions: [CommunityReaction(emoji: "🙏", count: 5), CommunityReaction(emoji: "💯", count: 3)]),
                CommunityMessage(senderName: "David P.", senderEmoji: "🔭", text: "That makes so much more sense now, thanks!", timestamp: Date().addingTimeInterval(-1800)),
            ]
        ),
        CommunityChannel(
            name: "Science Lab",
            icon: "flask.fill",
            description: "Physics, chemistry, biology discussions",
            colorName: "green",
            memberCount: 734,
            unreadCount: 2,
            lastMessagePreview: "The organic chem exam was brutal 😭",
            lastMessageTime: Date().addingTimeInterval(-900),
            category: .subjects,
            messages: [
                CommunityMessage(senderName: "Emily Z.", senderEmoji: "⚗️", senderBadge: "🏆", text: "The organic chem exam was brutal 😭", timestamp: Date().addingTimeInterval(-900), reactions: [CommunityReaction(emoji: "😭", count: 18), CommunityReaction(emoji: "🫂", count: 7)]),
            ]
        ),
        CommunityChannel(
            name: "CS & Coding",
            icon: "chevron.left.forwardslash.chevron.right",
            description: "Programming, algorithms, and tech talk",
            colorName: "orange",
            memberCount: 1102,
            unreadCount: 8,
            lastMessagePreview: "Just solved my first dynamic programming problem!",
            lastMessageTime: Date().addingTimeInterval(-300),
            category: .subjects,
            messages: [
                CommunityMessage(senderName: "Ryan N.", senderEmoji: "👨‍💻", senderBadge: "⚡", text: "Just solved my first dynamic programming problem! 🎉", timestamp: Date().addingTimeInterval(-300), reactions: [CommunityReaction(emoji: "🎉", count: 14), CommunityReaction(emoji: "🔥", count: 9)]),
                CommunityMessage(senderName: "Grace Li", senderEmoji: "🖥️", text: "Nice! DP is tough but so rewarding when it clicks", timestamp: Date().addingTimeInterval(-180)),
            ]
        ),
        CommunityChannel(
            name: "Writing & Essays",
            icon: "text.book.closed.fill",
            description: "Literature, essays, and creative writing",
            colorName: "indigo",
            memberCount: 563,
            unreadCount: 0,
            lastMessagePreview: "Anyone want to peer review my essay?",
            lastMessageTime: Date().addingTimeInterval(-5400),
            category: .subjects,
            messages: [
                CommunityMessage(senderName: "Olivia B.", senderEmoji: "✍️", senderBadge: "📚", text: "Anyone want to peer review my essay?", timestamp: Date().addingTimeInterval(-5400)),
            ]
        ),
        CommunityChannel(
            name: "Exam Prep",
            icon: "doc.text.magnifyingglass",
            description: "Tips and support for upcoming exams",
            colorName: "red",
            memberCount: 1543,
            unreadCount: 4,
            lastMessagePreview: "Finals are in 2 weeks, let's do this! 💪",
            lastMessageTime: Date().addingTimeInterval(-450),
            category: .help,
            messages: [
                CommunityMessage(senderName: "Sophia D.", senderEmoji: "🎭", senderBadge: "🔥", text: "Finals are in 2 weeks, let's do this! 💪", timestamp: Date().addingTimeInterval(-450), reactions: [CommunityReaction(emoji: "💪", count: 32), CommunityReaction(emoji: "🔥", count: 21)]),
            ]
        ),
        CommunityChannel(
            name: "Motivation Station",
            icon: "bolt.heart.fill",
            description: "Daily motivation and encouragement",
            colorName: "pink",
            memberCount: 987,
            unreadCount: 1,
            lastMessagePreview: "You're closer to your goals than you think ✨",
            lastMessageTime: Date().addingTimeInterval(-1500),
            category: .social,
            messages: [
                CommunityMessage(senderName: "Marcus R.", senderEmoji: "📚", senderBadge: "💎", text: "You're closer to your goals than you think ✨", timestamp: Date().addingTimeInterval(-1500), reactions: [CommunityReaction(emoji: "❤️", count: 45), CommunityReaction(emoji: "🥹", count: 18)]),
            ]
        ),
        CommunityChannel(
            name: "Memes & Fun",
            icon: "face.smiling.fill",
            description: "Study memes and laughs to destress",
            colorName: "yellow",
            memberCount: 2103,
            unreadCount: 12,
            lastMessagePreview: "When the professor says 'this won't be on the exam' 😏",
            lastMessageTime: Date().addingTimeInterval(-60),
            category: .social,
            messages: [
                CommunityMessage(senderName: "Priya P.", senderEmoji: "🎯", text: "When the professor says 'this won't be on the exam' 😏", timestamp: Date().addingTimeInterval(-60), reactions: [CommunityReaction(emoji: "😂", count: 67), CommunityReaction(emoji: "💀", count: 34)]),
            ]
        ),
        CommunityChannel(
            name: "Study Events",
            icon: "calendar.badge.clock",
            description: "Organize and join community study events",
            colorName: "teal",
            memberCount: 678,
            unreadCount: 0,
            lastMessagePreview: "Virtual study hall tonight at 8 PM EST!",
            lastMessageTime: Date().addingTimeInterval(-3600),
            category: .events,
            messages: [
                CommunityMessage(senderName: "Alex Chen", senderEmoji: "🧑‍💻", senderBadge: "🔥", text: "Virtual study hall tonight at 8 PM EST! Everyone welcome 🏠", timestamp: Date().addingTimeInterval(-3600), reactions: [CommunityReaction(emoji: "✅", count: 23), CommunityReaction(emoji: "🙋", count: 15)]),
            ]
        ),
    ]

    static let sampleOnlineUsers: [OnlineUser] = [
        OnlineUser(name: "Alex Chen", emoji: "🧑‍💻", colorName: "blue", activity: "Studying"),
        OnlineUser(name: "Sarah Kim", emoji: "👩‍🔬", colorName: "purple", activity: "Chemistry"),
        OnlineUser(name: "Marcus R.", emoji: "📚", colorName: "orange", activity: "Calculus"),
        OnlineUser(name: "Priya P.", emoji: "🎯", colorName: "green"),
        OnlineUser(name: "Emily Z.", emoji: "⚗️", colorName: "red", activity: "Lab Report"),
        OnlineUser(name: "Ryan N.", emoji: "👨‍💻", colorName: "indigo", activity: "Coding"),
        OnlineUser(name: "Grace Li", emoji: "🖥️", colorName: "teal"),
        OnlineUser(name: "Olivia B.", emoji: "✍️", colorName: "pink", activity: "Essay"),
        OnlineUser(name: "David P.", emoji: "🔭", colorName: "cyan"),
        OnlineUser(name: "Sophia D.", emoji: "🎭", colorName: "yellow", activity: "Theater"),
    ]
}
