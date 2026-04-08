import SwiftUI

struct DirectChatView: View {
    let recipientName: String
    let recipientEmoji: String
    let accentColor: Color
    let isOnline: Bool
    let isStudying: Bool
    let currentSubject: String?
    @State private var messages: [DirectMessage] = []
    @State private var messageText: String = ""
    @State private var showTypingIndicator: Bool = false
    @State private var typingTimer: Task<Void, Never>?
    @State private var replyingTo: DirectMessage?
    @State private var editingMessage: DirectMessage?
    @State private var showEmojiPicker: Bool = false
    @FocusState private var isInputFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private let quickReplies = ["👍", "Got it!", "Sure!", "Let's study! 📚", "On my way 🏃", "Can't right now", "Great job! 🔥", "Need help?"]
    private let reactionEmojis = ["❤️", "👍", "😂", "🔥", "🎉", "💯"]

    init(recipientName: String, recipientEmoji: String, accentColor: Color = .orange, isOnline: Bool = false, isStudying: Bool = false, currentSubject: String? = nil) {
        self.recipientName = recipientName
        self.recipientEmoji = recipientEmoji
        self.accentColor = accentColor
        self.isOnline = isOnline
        self.isStudying = isStudying
        self.currentSubject = currentSubject
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        dateDivider
                        ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in
                            let showSender = shouldShowSender(at: index)
                            let showTime = shouldShowTimestamp(at: index)

                            if showTime && index > 0 {
                                timeSeparator(for: message.timestamp)
                            }

                            DirectMessageBubble(
                                message: message,
                                accentColor: accentColor,
                                reactionEmojis: reactionEmojis,
                                showAvatar: showSender,
                                onReact: { emoji in
                                    reactToMessage(message, emoji: emoji)
                                },
                                onReply: {
                                    withAnimation(.spring(duration: 0.25)) {
                                        replyingTo = message
                                    }
                                    isInputFocused = true
                                },
                                onDelete: message.isCurrentUser ? {
                                    withAnimation(.spring(duration: 0.25)) {
                                        messages.removeAll { $0.id == message.id }
                                    }
                                } : nil,
                                onEdit: message.isCurrentUser ? {
                                    editingMessage = message
                                    messageText = message.text
                                    isInputFocused = true
                                } : nil
                            )
                        }

                        if showTypingIndicator {
                            HStack(spacing: 8) {
                                Text(recipientEmoji)
                                    .font(.caption)
                                    .frame(width: 24, height: 24)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Circle())

                                DirectTypingDots()
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(Color(.secondarySystemGroupedBackground))
                                    .clipShape(.rect(cornerRadius: 14))

                                Spacer()
                            }
                            .padding(.horizontal, 16)
                            .transition(.opacity.combined(with: .move(edge: .bottom)))
                        }

                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding(.vertical, 12)
                }
                .scrollDismissesKeyboard(.interactively)
                .defaultScrollAnchor(.bottom)

                Divider()

                VStack(spacing: 0) {
                    if !messages.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(quickReplies, id: \.self) { reply in
                                    Button {
                                        sendMessage(reply)
                                    } label: {
                                        Text(reply)
                                            .font(.caption)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 6)
                                            .background(Color(.tertiarySystemFill))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .contentMargins(.horizontal, 16)
                        .padding(.vertical, 6)
                    }

                    if let reply = replyingTo {
                        replyBanner(reply)
                    }

                    if let editing = editingMessage {
                        editBanner(editing)
                    }

                    inputBar
                }
                .background(Color(.systemBackground))
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    VStack(spacing: 1) {
                        HStack(spacing: 6) {
                            Text(recipientEmoji)
                                .font(.caption)
                            Text(recipientName)
                                .font(.subheadline.bold())
                        }
                        if isStudying, let subject = currentSubject {
                            HStack(spacing: 4) {
                                Circle().fill(.green).frame(width: 5, height: 5)
                                Text("Studying \(subject)")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.green)
                            }
                        } else if isOnline {
                            Text("Online")
                                .font(.system(size: 10))
                                .foregroundStyle(.green)
                        } else {
                            Text("Last seen recently")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.body.bold())
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        Button {} label: {
                            Image(systemName: "phone.fill")
                                .font(.body)
                        }
                        Button {} label: {
                            Image(systemName: "video.fill")
                                .font(.body)
                        }
                    }
                }
            }
            .onAppear {
                loadInitialMessages()
            }
        }
    }

    private func shouldShowSender(at index: Int) -> Bool {
        guard index > 0 else { return true }
        let current = messages[index]
        let previous = messages[index - 1]
        if current.isCurrentUser != previous.isCurrentUser { return true }
        if current.timestamp.timeIntervalSince(previous.timestamp) > 60 { return true }
        return false
    }

    private func shouldShowTimestamp(at index: Int) -> Bool {
        guard index > 0 else { return false }
        let current = messages[index]
        let previous = messages[index - 1]
        return current.timestamp.timeIntervalSince(previous.timestamp) > 600
    }

    private var dateDivider: some View {
        HStack {
            Rectangle()
                .fill(Color(.separator).opacity(0.5))
                .frame(height: 0.5)
            Text("Today")
                .font(.caption2.weight(.medium))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 8)
            Rectangle()
                .fill(Color(.separator).opacity(0.5))
                .frame(height: 0.5)
        }
        .padding(.horizontal, 40)
        .padding(.bottom, 8)
    }

    private func timeSeparator(for date: Date) -> some View {
        Text(date, format: .dateTime.hour().minute())
            .font(.caption2)
            .foregroundStyle(.quaternary)
            .padding(.vertical, 4)
    }

    @ViewBuilder
    private func replyBanner(_ message: DirectMessage) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accentColor)
                .frame(width: 3, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Replying to \(message.isCurrentUser ? "yourself" : recipientName)")
                    .font(.system(size: 10).bold())
                    .foregroundStyle(accentColor)
                Text(message.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                withAnimation(.spring(duration: 0.2)) {
                    replyingTo = nil
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.body)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(accentColor.opacity(0.04))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    @ViewBuilder
    private func editBanner(_ message: DirectMessage) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(.orange)
                .frame(width: 3, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Editing message")
                    .font(.system(size: 10).bold())
                    .foregroundStyle(.orange)
                Text(message.text)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            Button {
                withAnimation(.spring(duration: 0.2)) {
                    editingMessage = nil
                    messageText = ""
                }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.body)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 6)
        .background(.orange.opacity(0.04))
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var inputBar: some View {
        HStack(spacing: 8) {
            Button {
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            TextField("Message \(recipientName.components(separatedBy: " ").first ?? recipientName)...", text: $messageText, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.subheadline)
                .lineLimit(1...5)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 20))
                .focused($isInputFocused)

            Button {
                let trimmed = messageText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return }

                if let editing = editingMessage {
                    if let idx = messages.firstIndex(where: { $0.id == editing.id }) {
                        messages[idx].text = trimmed
                        messages[idx].isEdited = true
                    }
                    editingMessage = nil
                } else {
                    sendMessage(trimmed)
                }
            } label: {
                Image(systemName: editingMessage != nil ? "checkmark.circle.fill" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(.tertiaryLabel) : accentColor)
                    .contentTransition(.symbolEffect(.replace))
            }
            .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func sendMessage(_ text: String) {
        let msg = DirectMessage(
            text: text,
            isCurrentUser: true,
            replyToId: replyingTo?.id,
            replyToText: replyingTo?.text
        )
        withAnimation(.spring(duration: 0.25)) {
            messages.append(msg)
        }
        messageText = ""
        replyingTo = nil
        simulateReply()
    }

    private func reactToMessage(_ message: DirectMessage, emoji: String) {
        guard let idx = messages.firstIndex(where: { $0.id == message.id }) else { return }
        if let rIdx = messages[idx].reactions.firstIndex(where: { $0.emoji == emoji }) {
            messages[idx].reactions[rIdx].count += 1
        } else {
            messages[idx].reactions.append(ChatReaction(emoji: emoji, count: 1))
        }
    }

    private func simulateReply() {
        typingTimer?.cancel()
        withAnimation { showTypingIndicator = true }
        typingTimer = Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.0)))
            if !Task.isCancelled {
                withAnimation { showTypingIndicator = false }
            }
            try? await Task.sleep(for: .seconds(0.3))
            if !Task.isCancelled {
                let lastMsg = messages.last(where: \.isCurrentUser)?.text.lowercased() ?? ""

                let replies: [String]
                if lastMsg.contains("help") || lastMsg.contains("stuck") {
                    replies = [
                        "What do you need help with? 🤔",
                        "I'm here! Send me the details",
                        "Let's figure it out together!",
                        "Have you checked the textbook?",
                    ]
                } else if lastMsg.contains("study") || lastMsg.contains("homework") {
                    replies = [
                        "I'm studying too! Let's keep going 📚",
                        "What subject are you working on?",
                        "Nice! How far along are you?",
                        "We can do a study session together if you want",
                    ]
                } else {
                    replies = [
                        "Nice! Let's keep going 📚",
                        "Sounds good! 👍",
                        "I'm almost done with my homework",
                        "Want to study together later?",
                        "Great progress! 🔥",
                        "Can you help me with chapter 5?",
                        "Let's crush it this week 💪",
                        "Taking a quick break ☕",
                        "Just finished a 30-min session!",
                        "That's awesome! Keep it up 🎯",
                    ]
                }

                let reply = DirectMessage(
                    senderName: recipientName,
                    senderEmoji: recipientEmoji,
                    text: replies.randomElement() ?? "👍",
                    isCurrentUser: false
                )
                withAnimation(.spring(duration: 0.25)) {
                    messages.append(reply)
                }

                if Bool.random() {
                    try? await Task.sleep(for: .seconds(0.5))
                    if !Task.isCancelled, let lastIdx = messages.indices.last {
                        messages[lastIdx].reactions.append(ChatReaction(emoji: ["👍", "❤️", "🔥"].randomElement()!, count: 1))
                    }
                }
            }
        }
    }

    private func loadInitialMessages() {
        let firstName = recipientName.components(separatedBy: " ").first ?? recipientName
        messages = [
            DirectMessage(senderName: recipientName, senderEmoji: recipientEmoji, text: "Hey! Ready to study today? 📖", isCurrentUser: false, timestamp: Date().addingTimeInterval(-3600)),
            DirectMessage(text: "Yeah! I have a lot of homework to do 😅", isCurrentUser: true, timestamp: Date().addingTimeInterval(-3500)),
            DirectMessage(senderName: recipientName, senderEmoji: recipientEmoji, text: "Same here. Let's motivate each other!", isCurrentUser: false, timestamp: Date().addingTimeInterval(-3400), reactions: [ChatReaction(emoji: "🔥", count: 1)]),
            DirectMessage(text: "Let's do it! 💪", isCurrentUser: true, timestamp: Date().addingTimeInterval(-3300)),
            DirectMessage(senderName: recipientName, senderEmoji: recipientEmoji, text: "I just finished my math homework. \(firstName) reporting for duty! 🫡", isCurrentUser: false, timestamp: Date().addingTimeInterval(-1800)),
            DirectMessage(senderName: recipientName, senderEmoji: recipientEmoji, text: "How's your progress going?", isCurrentUser: false, timestamp: Date().addingTimeInterval(-1700)),
        ]
    }
}

struct DirectMessage: Identifiable {
    let id: UUID = UUID()
    var senderName: String = "You"
    var senderEmoji: String = "🎓"
    var text: String
    var isCurrentUser: Bool
    var timestamp: Date = Date()
    var reactions: [ChatReaction] = []
    var replyToId: UUID?
    var replyToText: String?
    var isRead: Bool = true
    var isEdited: Bool = false
    var isDelivered: Bool = true
}

struct ChatReaction: Identifiable {
    let id: UUID = UUID()
    let emoji: String
    var count: Int
}

private struct DirectTypingDots: View {
    @State private var phase: Int = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color(.tertiaryLabel))
                    .frame(width: 5, height: 5)
                    .offset(y: phase == i ? -3 : 0)
            }
        }
        .onAppear {
            Task {
                while !Task.isCancelled {
                    for i in 0..<3 {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            phase = i
                        }
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                }
            }
        }
    }
}

private struct DirectMessageBubble: View {
    let message: DirectMessage
    let accentColor: Color
    let reactionEmojis: [String]
    let showAvatar: Bool
    let onReact: (String) -> Void
    let onReply: () -> Void
    let onDelete: (() -> Void)?
    let onEdit: (() -> Void)?
    @State private var appeared: Bool = false

    var body: some View {
        HStack(alignment: .bottom, spacing: 6) {
            if !message.isCurrentUser {
                if showAvatar {
                    Text(message.senderEmoji)
                        .font(.caption)
                        .frame(width: 28, height: 28)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                } else {
                    Color.clear.frame(width: 28)
                }
            } else {
                Spacer(minLength: 60)
            }

            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 3) {
                if let replyText = message.replyToText {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(accentColor.opacity(0.5))
                            .frame(width: 2, height: 18)
                        Text(replyText)
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill).opacity(0.5))
                    .clipShape(.rect(cornerRadius: 8))
                }

                VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 2) {
                    Text(message.text)
                        .font(.subheadline)
                        .foregroundStyle(message.isCurrentUser ? .white : .primary)

                    HStack(spacing: 4) {
                        if message.isEdited {
                            Text("edited")
                                .font(.system(size: 8))
                                .foregroundStyle(message.isCurrentUser ? Color.white.opacity(0.5) : Color(.quaternaryLabel))
                        }

                        Text(message.timestamp, format: .dateTime.hour().minute())
                            .font(.system(size: 9))
                            .foregroundStyle(message.isCurrentUser ? Color.white.opacity(0.6) : Color(.quaternaryLabel))

                        if message.isCurrentUser {
                            Image(systemName: message.isRead ? "checkmark.circle.fill" : (message.isDelivered ? "checkmark" : "clock"))
                                .font(.system(size: 8))
                                .foregroundStyle(message.isRead ? accentColor.opacity(0.8) : .white.opacity(0.5))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(
                    message.isCurrentUser
                        ? AnyShapeStyle(accentColor.gradient)
                        : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                )
                .clipShape(.rect(cornerRadius: 18, style: .continuous))
                .contextMenu {
                    Button { onReply() } label: {
                        Label("Reply", systemImage: "arrowshape.turn.up.left")
                    }
                    Menu {
                        ForEach(reactionEmojis, id: \.self) { emoji in
                            Button(emoji) { onReact(emoji) }
                        }
                    } label: {
                        Label("React", systemImage: "face.smiling")
                    }
                    Button {
                        UIPasteboard.general.string = message.text
                    } label: {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    if let onEdit {
                        Button { onEdit() } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                    }
                    if let onDelete {
                        Divider()
                        Button(role: .destructive) { onDelete() } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }

                if !message.reactions.isEmpty {
                    HStack(spacing: 3) {
                        ForEach(message.reactions) { reaction in
                            Button {
                                onReact(reaction.emoji)
                            } label: {
                                HStack(spacing: 2) {
                                    Text(reaction.emoji)
                                        .font(.system(size: 11))
                                    if reaction.count > 1 {
                                        Text("\(reaction.count)")
                                            .font(.system(size: 9).bold())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
            }

            if message.isCurrentUser {
                if showAvatar {
                    Text("🎓")
                        .font(.caption)
                        .frame(width: 28, height: 28)
                        .background(accentColor.opacity(0.12))
                        .clipShape(Circle())
                } else {
                    Color.clear.frame(width: 28)
                }
            } else {
                Spacer(minLength: 60)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, showAvatar ? 2 : 0)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(duration: 0.2)) {
                appeared = true
            }
        }
    }
}
