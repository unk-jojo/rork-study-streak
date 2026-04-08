import SwiftUI

struct CommunityChannelView: View {
    let channel: CommunityChannel
    @Bindable var viewModel: CommunityChatViewModel
    @State private var messageText: String = ""
    @State private var replyingTo: CommunityMessage?
    @State private var showTypingIndicator: Bool = false
    @State private var typingTimer: Task<Void, Never>?
    @FocusState private var isInputFocused: Bool

    private let quickMessages = ["👋 Hey!", "📚 Studying now", "💪 Let's go!", "🤔 Need help", "☕ Break time", "🎯 On track!", "✅ Done!", "🙏 Thanks!"]
    private let reactionEmojis = ["👍", "🔥", "❤️", "😂", "🎉", "💯", "🧠", "👏"]

    private var currentChannel: CommunityChannel {
        viewModel.channels.first(where: { $0.id == channel.id }) ?? channel
    }

    private var accentColor: Color {
        Color.fromName(channel.colorName)
    }

    var body: some View {
        VStack(spacing: 0) {
            channelInfoBar

            ScrollView {
                LazyVStack(spacing: 4) {
                    ForEach(currentChannel.messages) { message in
                        CommunityBubble(
                            message: message,
                            accentColor: accentColor,
                            reactionEmojis: reactionEmojis,
                            onReact: { emoji in
                                viewModel.toggleReaction(channelId: channel.id, messageId: message.id, emoji: emoji)
                            },
                            onReply: {
                                withAnimation(.spring(duration: 0.25)) {
                                    replyingTo = message
                                }
                                isInputFocused = true
                            }
                        )
                    }

                    if showTypingIndicator {
                        HStack(spacing: 8) {
                            HStack(spacing: 3) {
                                ForEach(0..<3, id: \.self) { i in
                                    Circle()
                                        .fill(Color(.tertiaryLabel))
                                        .frame(width: 5, height: 5)
                                        .offset(y: i == 1 ? -3 : 0)
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(.rect(cornerRadius: 14))

                            Text("Someone is typing...")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)

                            Spacer()
                        }
                        .padding(.horizontal)
                        .transition(.opacity.combined(with: .move(edge: .bottom)))
                    }
                }
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)

            Divider()

            quickMessagesBar

            if let reply = replyingTo {
                replyBanner(reply)
            }

            chatInputBar
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(channel.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        viewModel.togglePin(channelId: channel.id)
                    } label: {
                        Label(
                            currentChannel.isPinned ? "Unpin Channel" : "Pin Channel",
                            systemImage: currentChannel.isPinned ? "pin.slash.fill" : "pin.fill"
                        )
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear {
            viewModel.markAsRead(channelId: channel.id)
        }
    }

    private var channelInfoBar: some View {
        HStack(spacing: 10) {
            Image(systemName: channel.icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(accentColor.gradient)
                .clipShape(.rect(cornerRadius: 7))

            VStack(alignment: .leading, spacing: 1) {
                Text(channel.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 9))
                Text("\(channel.memberCount)")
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

    private var quickMessagesBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(quickMessages, id: \.self) { msg in
                    Button {
                        viewModel.sendMessage(to: channel.id, text: msg, replyTo: replyingTo)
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
    }

    private var chatInputBar: some View {
        HStack(spacing: 8) {
            TextField("Message #\(channel.name)...", text: $messageText)
                .textFieldStyle(.plain)
                .font(.subheadline)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 20))
                .focused($isInputFocused)

            Button {
                let trimmed = messageText.trimmingCharacters(in: .whitespaces)
                guard !trimmed.isEmpty else { return }
                viewModel.sendMessage(to: channel.id, text: trimmed, replyTo: replyingTo)
                messageText = ""
                replyingTo = nil
                simulateTyping()
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundStyle(messageText.trimmingCharacters(in: .whitespaces).isEmpty ? Color(.tertiaryLabel) : accentColor)
            }
            .disabled(messageText.trimmingCharacters(in: .whitespaces).isEmpty)
            .sensoryFeedback(.impact(weight: .light), trigger: messageText.isEmpty)
        }
        .padding(.horizontal, 16)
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
}

private struct CommunityBubble: View {
    let message: CommunityMessage
    let accentColor: Color
    let reactionEmojis: [String]
    let onReact: (String) -> Void
    let onReply: () -> Void
    @State private var showReactions: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if !message.isCurrentUser {
                VStack(spacing: 2) {
                    Text(message.senderEmoji)
                        .font(.title3)
                        .frame(width: 34, height: 34)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())

                    if let badge = message.senderBadge {
                        Text(badge)
                            .font(.system(size: 10))
                    }
                }
            } else {
                Spacer(minLength: 48)
            }

            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isCurrentUser {
                    HStack(spacing: 4) {
                        Text(message.senderName)
                            .font(.caption.bold())
                            .foregroundStyle(.primary)

                        Text(message.timestamp, style: .relative)
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }
                }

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

                Text(message.text)
                    .font(.subheadline)
                    .foregroundStyle(message.isCurrentUser ? .white : .primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(message.isCurrentUser ? accentColor : Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 18))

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
                    .transition(.scale.combined(with: .opacity))
                }

                if message.isCurrentUser {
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
            }

            if message.isCurrentUser {
                VStack(spacing: 2) {
                    Text(message.senderEmoji)
                        .font(.title3)
                        .frame(width: 34, height: 34)
                        .background(accentColor.opacity(0.15))
                        .clipShape(Circle())
                }
            } else {
                Spacer(minLength: 48)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
    }
}
