import SwiftUI

struct CommunityChannelView: View {
    let channel: CommunityChannel
    @Bindable var viewModel: CommunityChatViewModel
    @State private var messageText: String = ""
    @State private var replyingTo: CommunityMessage?
    @State private var showTypingIndicator: Bool = false
    @State private var typingTimer: Task<Void, Never>?
    @State private var editingMessage: CommunityMessage?
    @State private var showMemberSheet: Bool = false
    @State private var showPinnedSheet: Bool = false
    @State private var channelId: UUID = UUID()
    @FocusState private var isInputFocused: Bool

    private let quickMessages = ["👋 Hey!", "📚 Studying now", "💪 Let's go!", "🤔 Need help", "☕ Break time", "🎯 On track!", "✅ Done!", "🙏 Thanks!"]
    private let reactionEmojis = ["👍", "🔥", "❤️", "😂", "🎉", "💯", "🧠", "👏"]

    private var currentChannel: CommunityChannel {
        viewModel.channels.first(where: { $0.id == channelId }) ?? channel
    }

    private var accentColor: Color {
        Color.fromName(currentChannel.colorName)
    }

    private var pinnedMessages: [CommunityMessage] {
        currentChannel.messages.filter(\.isPinned)
    }

    var body: some View {
        VStack(spacing: 0) {
            channelInfoBar

            if !pinnedMessages.isEmpty {
                pinnedMessagesBanner
            }

            ZStack(alignment: .bottomTrailing) {
                messagesScrollView

                if currentChannel.messages.count > 10 {
                    scrollToBottomButton
                        .padding(.trailing, 16)
                        .padding(.bottom, 8)
                }
            }

            Divider()

            quickMessagesBar

            if let reply = replyingTo {
                replyBanner(reply)
            }

            if let editing = editingMessage {
                editBanner(editing)
            }

            chatInputBar
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(currentChannel.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 14) {
                    Button {
                        showMemberSheet = true
                    } label: {
                        Image(systemName: "person.2")
                            .font(.subheadline)
                    }

                    Menu {
                        Button {
                            viewModel.togglePin(channelId: channelId)
                        } label: {
                            Label(
                                currentChannel.isPinned ? "Unpin Channel" : "Pin Channel",
                                systemImage: currentChannel.isPinned ? "pin.slash.fill" : "pin.fill"
                            )
                        }

                        if !pinnedMessages.isEmpty {
                            Button {
                                showPinnedSheet = true
                            } label: {
                                Label("\(pinnedMessages.count) Pinned Messages", systemImage: "pin.fill")
                            }
                        }

                        Divider()

                        Button(role: .destructive) {
                        } label: {
                            Label("Mute Channel", systemImage: "bell.slash.fill")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.subheadline)
                    }
                }
            }
        }
        .sheet(isPresented: $showMemberSheet) {
            memberSheet
        }
        .sheet(isPresented: $showPinnedSheet) {
            pinnedMessagesSheet
        }
        .onAppear {
            channelId = channel.id
            viewModel.markAsRead(channelId: channelId)
        }
    }

    private var messagesScrollView: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(Array(currentChannel.messages.enumerated()), id: \.element.id) { index, message in
                    let showSender = shouldShowSender(at: index)
                    let showTimestamp = shouldShowTimestamp(at: index)

                    if showTimestamp {
                        timestampDivider(for: message.timestamp)
                    }

                    CommunityBubble(
                        message: message,
                        accentColor: accentColor,
                        reactionEmojis: reactionEmojis,
                        showSenderInfo: showSender,
                        onReact: { emoji in
                            viewModel.toggleReaction(channelId: channelId, messageId: message.id, emoji: emoji)
                        },
                        onReply: {
                            withAnimation(.spring(duration: 0.25)) {
                                replyingTo = message
                            }
                            isInputFocused = true
                        },
                        onDelete: message.isCurrentUser ? {
                            withAnimation(.spring(duration: 0.25)) {
                                viewModel.deleteMessage(channelId: channelId, messageId: message.id)
                            }
                        } : nil,
                        onEdit: message.isCurrentUser ? {
                            editingMessage = message
                            messageText = message.text
                            isInputFocused = true
                        } : nil,
                        onPin: {
                            viewModel.toggleMessagePin(channelId: channelId, messageId: message.id)
                        }
                    )
                    .id(message.id.uuidString)
                }

                if showTypingIndicator {
                    typingIndicatorView
                }

                Color.clear
                    .frame(height: 1)
                    .id("bottom")
            }
            .padding(.vertical, 12)
        }
        .scrollDismissesKeyboard(.interactively)
        .defaultScrollAnchor(.bottom)
    }

    private func shouldShowSender(at index: Int) -> Bool {
        let messages = currentChannel.messages
        guard index > 0 else { return true }
        let current = messages[index]
        let previous = messages[index - 1]
        if current.senderName != previous.senderName { return true }
        if current.timestamp.timeIntervalSince(previous.timestamp) > 120 { return true }
        return false
    }

    private func shouldShowTimestamp(at index: Int) -> Bool {
        let messages = currentChannel.messages
        guard index > 0 else { return true }
        let current = messages[index]
        let previous = messages[index - 1]
        return !Calendar.current.isDate(current.timestamp, inSameDayAs: previous.timestamp)
            || current.timestamp.timeIntervalSince(previous.timestamp) > 1800
    }

    private func timestampDivider(for date: Date) -> some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color(.separator).opacity(0.3))
                .frame(height: 0.5)
            Text(date, format: .dateTime.hour().minute())
                .font(.caption2.weight(.medium))
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color(.tertiarySystemFill).opacity(0.5))
                .clipShape(Capsule())
            Rectangle()
                .fill(Color(.separator).opacity(0.3))
                .frame(height: 0.5)
        }
        .padding(.horizontal, 40)
        .padding(.vertical, 8)
    }

    private var channelInfoBar: some View {
        HStack(spacing: 10) {
            Image(systemName: currentChannel.icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(accentColor.gradient)
                .clipShape(.rect(cornerRadius: 7))

            Text(currentChannel.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            HStack(spacing: 4) {
                Circle()
                    .fill(.green)
                    .frame(width: 5, height: 5)
                Text("\(currentChannel.memberCount)")
                    .font(.caption2.bold())
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(Color(.tertiarySystemFill))
            .clipShape(Capsule())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
    }

    private var pinnedMessagesBanner: some View {
        Button {
            showPinnedSheet = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "pin.fill")
                    .font(.system(size: 10))
                    .foregroundStyle(accentColor)
                    .rotationEffect(.degrees(45))

                if let lastPinned = pinnedMessages.last {
                    Text("\(lastPinned.senderName): \(lastPinned.text)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Text("\(pinnedMessages.count)")
                    .font(.system(size: 9).bold())
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                    .background(accentColor)
                    .clipShape(Circle())
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(accentColor.opacity(0.06))
        }
    }

    private var typingIndicatorView: some View {
        HStack(spacing: 8) {
            TypingDotsView()
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 14))

            Text("Someone is typing...")
                .font(.caption2)
                .foregroundStyle(.tertiary)

            Spacer()
        }
        .padding(.horizontal, 16)
        .transition(.opacity.combined(with: .move(edge: .bottom)))
    }

    private var scrollToBottomButton: some View {
        Button {
        } label: {
            Image(systemName: "chevron.down")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
                .frame(width: 36, height: 36)
                .background(.ultraThinMaterial)
                .clipShape(Circle())
                .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
        }
    }

    private var quickMessagesBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(quickMessages, id: \.self) { msg in
                    Button {
                        viewModel.sendMessage(to: channelId, text: msg, replyTo: replyingTo)
                        replyingTo = nil
                        simulateTyping()
                    } label: {
                        Text(msg)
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

    @ViewBuilder
    private func replyBanner(_ message: CommunityMessage) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accentColor)
                .frame(width: 3, height: 28)

            VStack(alignment: .leading, spacing: 2) {
                Text("Replying to \(message.isCurrentUser ? "yourself" : message.senderName)")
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
    private func editBanner(_ message: CommunityMessage) -> some View {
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

    private var chatInputBar: some View {
        HStack(spacing: 8) {
            TextField("Message #\(currentChannel.name)...", text: $messageText, axis: .vertical)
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
                    viewModel.editMessage(channelId: channelId, messageId: editing.id, newText: trimmed)
                    editingMessage = nil
                } else {
                    viewModel.sendMessage(to: channelId, text: trimmed, replyTo: replyingTo)
                    replyingTo = nil
                    simulateTyping()
                }
                messageText = ""
            } label: {
                Image(systemName: editingMessage != nil ? "checkmark.circle.fill" : "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color(.tertiaryLabel) : accentColor)
                    .contentTransition(.symbolEffect(.replace))
            }
            .disabled(messageText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            .sensoryFeedback(.impact(weight: .light), trigger: currentChannel.messages.count)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color(.secondarySystemGroupedBackground))
    }

    private func simulateTyping() {
        typingTimer?.cancel()
        withAnimation { showTypingIndicator = true }
        typingTimer = Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.5)))
            if !Task.isCancelled {
                withAnimation { showTypingIndicator = false }
            }
        }
    }

    private var memberSheet: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(CommunityChatViewModel.sampleOnlineUsers) { user in
                        HStack(spacing: 12) {
                            ZStack(alignment: .bottomTrailing) {
                                Text(user.emoji)
                                    .font(.title3)
                                    .frame(width: 40, height: 40)
                                    .background(Color.fromName(user.colorName).opacity(0.1))
                                    .clipShape(Circle())

                                Circle()
                                    .fill(.green)
                                    .frame(width: 10, height: 10)
                                    .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(user.name)
                                    .font(.subheadline.weight(.medium))
                                if let activity = user.activity {
                                    Text(activity)
                                        .font(.caption)
                                        .foregroundStyle(Color.fromName(user.colorName))
                                } else {
                                    Text("Online")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                            }

                            Spacer()

                            if let activity = user.activity {
                                Text(activity)
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Capsule())
                            }
                        }
                    }
                } header: {
                    Text("Online — \(viewModel.onlineUsersCount)")
                }
            }
            .navigationTitle("Members")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        showMemberSheet = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var pinnedMessagesSheet: some View {
        NavigationStack {
            List {
                ForEach(pinnedMessages) { message in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(message.senderEmoji)
                                .font(.caption)
                            Text(message.senderName)
                                .font(.caption.bold())
                            Spacer()
                            Text(message.timestamp, style: .relative)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        Text(message.text)
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Pinned Messages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        showPinnedSheet = false
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

private struct TypingDotsView: View {
    @State private var phase: Int = 0

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .fill(Color(.tertiaryLabel))
                    .frame(width: 6, height: 6)
                    .offset(y: phase == i ? -4 : 0)
            }
        }
        .onAppear {
            Task {
                while !Task.isCancelled {
                    for i in 0..<3 {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            phase = i
                        }
                        try? await Task.sleep(for: .milliseconds(200))
                    }
                }
            }
        }
    }
}

private struct CommunityBubble: View {
    let message: CommunityMessage
    let accentColor: Color
    let reactionEmojis: [String]
    let showSenderInfo: Bool
    let onReact: (String) -> Void
    let onReply: () -> Void
    let onDelete: (() -> Void)?
    let onEdit: (() -> Void)?
    let onPin: () -> Void
    @State private var showReactions: Bool = false
    @State private var appeared: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if !message.isCurrentUser {
                if showSenderInfo {
                    Text(message.senderEmoji)
                        .font(.system(size: 18))
                        .frame(width: 32, height: 32)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                } else {
                    Color.clear.frame(width: 32, height: 32)
                }
            } else {
                Spacer(minLength: 60)
            }

            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 3) {
                if showSenderInfo && !message.isCurrentUser {
                    HStack(spacing: 4) {
                        Text(message.senderName)
                            .font(.caption.bold())
                            .foregroundStyle(.primary)

                        if let badge = message.senderBadge {
                            Text(badge)
                                .font(.system(size: 10))
                        }

                        Text(message.timestamp, style: .relative)
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }
                }

                if message.messageType == .system {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                        Text(message.text)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemFill).opacity(0.5))
                    .clipShape(Capsule())
                    .frame(maxWidth: .infinity)
                } else {
                    if let replyName = message.replyToName, let replyText = message.replyToText {
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(accentColor.opacity(0.5))
                                .frame(width: 2.5, height: 24)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(replyName)
                                    .font(.system(size: 10).bold())
                                    .foregroundStyle(accentColor)
                                Text(replyText)
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(accentColor.opacity(0.05))
                        .clipShape(.rect(cornerRadius: 8))
                    }

                    VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 2) {
                        Text(message.text)
                            .font(.subheadline)
                            .foregroundStyle(message.isCurrentUser ? .white : .primary)

                        if message.isEdited {
                            Text("edited")
                                .font(.system(size: 9))
                                .foregroundStyle(message.isCurrentUser ? Color.white.opacity(0.6) : Color(.tertiaryLabel))
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(message.isCurrentUser ? accentColor : Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 18))

                    if message.isPinned {
                        HStack(spacing: 3) {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 8))
                                .rotationEffect(.degrees(45))
                            Text("Pinned")
                                .font(.system(size: 9))
                        }
                        .foregroundStyle(accentColor)
                    }
                }

                if !message.reactions.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(message.reactions) { reaction in
                            Button {
                                onReact(reaction.emoji)
                            } label: {
                                HStack(spacing: 3) {
                                    Text(reaction.emoji)
                                        .font(.system(size: 12))
                                    Text("\(reaction.count)")
                                        .font(.system(size: 10).monospacedDigit())
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                            }
                        }

                        Button {
                            withAnimation(.spring(duration: 0.25)) {
                                showReactions.toggle()
                            }
                        } label: {
                            Image(systemName: "face.smiling")
                                .font(.system(size: 12))
                                .foregroundStyle(.tertiary)
                                .frame(width: 26, height: 26)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())
                        }
                    }
                }

                if showReactions {
                    HStack(spacing: 4) {
                        ForEach(reactionEmojis, id: \.self) { emoji in
                            Button {
                                onReact(emoji)
                                withAnimation(.spring(duration: 0.2)) {
                                    showReactions = false
                                }
                            } label: {
                                Text(emoji)
                                    .font(.body)
                                    .frame(width: 32, height: 32)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Circle())
                            }
                        }
                    }
                    .padding(6)
                    .background(.ultraThinMaterial)
                    .clipShape(.rect(cornerRadius: 20))
                    .transition(.scale.combined(with: .opacity))
                }

                if message.isCurrentUser && showSenderInfo {
                    Text(message.timestamp, style: .relative)
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
            }
            .contextMenu {
                Button { onReply() } label: {
                    Label("Reply", systemImage: "arrowshape.turn.up.left.fill")
                }
                Button {
                    withAnimation(.spring(duration: 0.25)) {
                        showReactions.toggle()
                    }
                } label: {
                    Label("React", systemImage: "face.smiling")
                }
                Button {
                    UIPasteboard.general.string = message.text
                } label: {
                    Label("Copy", systemImage: "doc.on.doc")
                }
                Button { onPin() } label: {
                    Label(message.isPinned ? "Unpin" : "Pin", systemImage: message.isPinned ? "pin.slash.fill" : "pin.fill")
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

            if message.isCurrentUser {
                if showSenderInfo {
                    Text(message.senderEmoji)
                        .font(.system(size: 18))
                        .frame(width: 32, height: 32)
                        .background(accentColor.opacity(0.15))
                        .clipShape(Circle())
                } else {
                    Color.clear.frame(width: 32, height: 32)
                }
            } else {
                Spacer(minLength: 60)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, showSenderInfo ? 4 : 1)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
        .onAppear {
            withAnimation(.spring(duration: 0.3)) {
                appeared = true
            }
        }
    }
}
