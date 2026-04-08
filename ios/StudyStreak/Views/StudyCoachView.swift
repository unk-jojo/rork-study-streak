import SwiftUI

struct StudyCoachView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var coachVM = StudyCoachViewModel()
    @State private var examVM = ExamCountdownViewModel()
    @State private var homeworkVM = HomeworkViewModel()
    @FocusState private var isInputFocused: Bool
    @State private var showQuickActions: Bool = true
    @State private var showHistory: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                messagesArea
                inputBar
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Study Coach")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if let category = coachVM.selectedCategory {
                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                coachVM.selectedCategory = nil
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: category.icon)
                                    .font(.caption2.weight(.bold))
                                Text(category.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(category.color.opacity(0.15))
                            .foregroundStyle(category.color)
                            .clipShape(Capsule())
                        }
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Section("Topics") {
                            ForEach(CoachCategory.allCases, id: \.rawValue) { cat in
                                Button {
                                    withAnimation { coachVM.selectedCategory = cat }
                                } label: {
                                    Label(cat.rawValue, systemImage: cat.icon)
                                }
                            }
                        }
                        Section {
                            Button {
                                showHistory = true
                            } label: {
                                Label("Past Conversations", systemImage: "clock.arrow.circlepath")
                            }
                        }
                        Section {
                            Button(role: .destructive) {
                                withAnimation(.spring(duration: 0.4)) {
                                    coachVM.clearChat()
                                    showQuickActions = true
                                }
                            } label: {
                                Label("New Conversation", systemImage: "arrow.counterclockwise")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.body)
                    }
                }
            }
            .onAppear {
                coachVM.configure(with: viewModel, examVM: examVM, homeworkVM: homeworkVM)
            }
            .sheet(isPresented: $showHistory) {
                ConversationHistorySheet(coachVM: coachVM, isPresented: $showHistory)
            }
        }
    }

    private var messagesArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    coachHeader
                        .padding(.bottom, 16)

                    if showQuickActions && coachVM.messages.count <= 1 {
                        quickActionsSection
                            .padding(.bottom, 16)
                            .transition(.opacity.combined(with: .move(edge: .top)))
                    }

                    ForEach(coachVM.messages) { message in
                        CoachMessageBubble(
                            message: message,
                            onReact: { reaction in
                                coachVM.toggleReaction(messageId: message.id, reaction: reaction)
                            },
                            onCopy: {
                                coachVM.copyMessage(message)
                            },
                            onFollowUp: { text in
                                coachVM.sendFollowUp(text)
                            },
                            onRetry: message.isError ? {
                                coachVM.retryLastMessage()
                            } : nil
                        )
                        .id(message.id)
                        .padding(.bottom, 4)
                    }

                    if coachVM.isLoading && !coachVM.messages.contains(where: { $0.isStreaming }) {
                        CoachTypingIndicator()
                            .id("typing")
                            .padding(.bottom, 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: coachVM.messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.3)) {
                    if let last = coachVM.messages.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
                if coachVM.messages.count > 2 {
                    withAnimation(.spring(duration: 0.3)) {
                        showQuickActions = false
                    }
                }
            }
            .onChange(of: coachVM.messages.last?.content) { _, _ in
                if let last = coachVM.messages.last, last.isStreaming {
                    proxy.scrollTo(last.id, anchor: .bottom)
                }
            }
            .onChange(of: coachVM.isLoading) { _, newValue in
                if newValue {
                    withAnimation(.easeOut(duration: 0.3)) {
                        if let last = coachVM.messages.last {
                            proxy.scrollTo(last.id, anchor: .bottom)
                        }
                    }
                }
            }
        }
    }

    private var coachHeader: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.2), .purple.opacity(0.12), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 55
                        )
                    )
                    .frame(width: 90, height: 90)

                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(colors: [.orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 56, height: 56)

                    Image(systemName: "brain.head.profile.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(.white)
                        .symbolEffect(.pulse, options: .repeating.speed(0.5))
                }
            }

            VStack(spacing: 6) {
                Text("AI Study Coach")
                    .font(.title3.bold())

                Text("Personalized to your study habits")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 6) {
                CoachStatPill(icon: "flame.fill", value: "\(viewModel.currentStreak)", label: "streak", color: .orange)
                CoachStatPill(icon: "clock.fill", value: String(format: "%.0f", viewModel.todayTotalMinutes), label: "min", color: .blue)
                CoachStatPill(icon: "brain.head.profile.fill", value: "\(viewModel.focusScore.totalScore)", label: "focus", color: .purple)
                CoachStatPill(icon: "checkmark.circle.fill", value: "\(viewModel.completedPomodoros)", label: "pomo", color: .green)
            }
        }
    }

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Suggestions")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.leading, 4)

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(coachVM.smartQuickActions, id: \.rawValue) { action in
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            coachVM.sendQuickAction(action)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            Image(systemName: action.icon)
                                .font(.callout.weight(.semibold))
                                .foregroundStyle(action.color)
                                .frame(width: 30, height: 30)
                                .background(action.color.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 8))

                            Text(action.rawValue)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(2)
                                .multilineTextAlignment(.leading)

                            Text(action.subtitle)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var inputBar: some View {
        VStack(spacing: 0) {
            Divider()

            if let error = coachVM.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                    Text(error)
                        .font(.caption2)
                    Spacer()
                    Button {
                        coachVM.errorMessage = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.caption2)
                    }
                }
                .foregroundStyle(.red)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.08))
            }

            if coachVM.isRecording {
                recordingBar
            } else {
                textInputBar
            }
        }
    }

    private var recordingBar: some View {
        HStack(spacing: 14) {
            Circle()
                .fill(.red)
                .frame(width: 10, height: 10)
                .opacity(coachVM.recordingDuration.truncatingRemainder(dividingBy: 1.0) < 0.5 ? 1.0 : 0.3)
                .animation(.easeInOut(duration: 0.5).repeatForever(autoreverses: true), value: coachVM.recordingDuration)

            Text(formatDuration(coachVM.recordingDuration))
                .font(.subheadline.monospacedDigit().weight(.medium))
                .foregroundStyle(.primary)

            Spacer()

            Button {
                coachVM.toggleRecording()
            } label: {
                Image(systemName: "stop.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.red)
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: coachVM.isRecording)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private var textInputBar: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Button {
                coachVM.toggleRecording()
            } label: {
                Image(systemName: "mic.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.secondary)
                    .frame(width: 36, height: 36)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Circle())
            }
            .disabled(coachVM.isLoading)

            TextField("Ask anything about studying...", text: $coachVM.inputText, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.plain)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 22))
                .focused($isInputFocused)
                .submitLabel(.send)
                .onSubmit {
                    coachVM.sendMessage(coachVM.inputText)
                }

            let canSend = !coachVM.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !coachVM.isLoading

            Button {
                coachVM.sendMessage(coachVM.inputText)
            } label: {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(canSend ? .orange : Color(.quaternaryLabel))
                    .scaleEffect(canSend ? 1.0 : 0.9)
                    .animation(.spring(duration: 0.2), value: canSend)
            }
            .disabled(!canSend)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: coachVM.messages.count)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let seconds = Int(duration)
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

// MARK: - Message Bubble

private struct CoachMessageBubble: View {
    let message: CoachMessage
    let onReact: (MessageReaction) -> Void
    let onCopy: () -> Void
    let onFollowUp: (String) -> Void
    var onRetry: (() -> Void)?

    private var isUser: Bool { message.role == .user }
    @State private var appeared: Bool = false
    @State private var showCopied: Bool = false

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isUser { Spacer(minLength: 52) }

            if !isUser {
                coachAvatar
            }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                if !isUser, let category = message.category {
                    HStack(spacing: 4) {
                        Image(systemName: category.icon)
                            .font(.system(size: 9, weight: .bold))
                        Text(category.rawValue)
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(category.color)
                    .padding(.leading, 4)
                }

                Text(formatContent(message.content))
                    .font(.subheadline)
                    .foregroundStyle(isUser ? .white : (message.isError ? .red : .primary))
                    .textSelection(.enabled)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        isUser
                        ? AnyShapeStyle(LinearGradient(colors: [.orange, .orange.opacity(0.85)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        : message.isError
                        ? AnyShapeStyle(Color.red.opacity(0.08))
                        : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                    )
                    .clipShape(.rect(cornerRadius: 20, style: .continuous))
                    .contextMenu {
                        Button {
                            onCopy()
                        } label: {
                            Label("Copy", systemImage: "doc.on.doc")
                        }
                        if !isUser && !message.isError {
                            Divider()
                            Button {
                                onReact(.thumbsUp)
                            } label: {
                                Label("Helpful", systemImage: "hand.thumbsup")
                            }
                            Button {
                                onReact(.thumbsDown)
                            } label: {
                                Label("Not Helpful", systemImage: "hand.thumbsdown")
                            }
                        }
                    }

                if message.isError, let retry = onRetry {
                    Button {
                        retry()
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.clockwise")
                                .font(.caption2.weight(.bold))
                            Text("Retry")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }

                if message.isStreaming {
                    HStack(spacing: 4) {
                        ProgressView()
                            .controlSize(.mini)
                        Text("Generating...")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                }

                if !message.suggestedFollowUps.isEmpty && !message.isStreaming {
                    followUpChips
                }

                HStack(spacing: 8) {
                    if !isUser {
                        if let reaction = message.reaction {
                            Image(systemName: reaction.rawValue)
                                .font(.system(size: 11))
                                .foregroundStyle(reaction == .thumbsUp ? .green : .red)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }

                    Text(message.timestamp, style: .time)
                        .font(.caption2)
                        .foregroundStyle(.quaternary)
                }
                .padding(.horizontal, 4)
            }

            if !isUser { Spacer(minLength: 32) }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.2)) {
                appeared = true
            }
        }
    }

    private var followUpChips: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(message.suggestedFollowUps, id: \.self) { followUp in
                Button {
                    onFollowUp(followUp)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.turn.down.right")
                            .font(.system(size: 9, weight: .bold))
                        Text(followUp)
                            .font(.caption)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.orange.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 14))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 4)
        .transition(.opacity.combined(with: .move(edge: .top)))
    }

    private var coachAvatar: some View {
        Image(systemName: message.isError ? "exclamationmark.triangle.fill" : "brain.head.profile.fill")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 28, height: 28)
            .background(
                message.isError
                ? LinearGradient(colors: [.red, .red.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
                : LinearGradient(colors: [.orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(Circle())
    }

    private func formatContent(_ text: String) -> AttributedString {
        var result = AttributedString()
        let lines = text.components(separatedBy: "\n")

        for (lineIndex, line) in lines.enumerated() {
            if lineIndex > 0 {
                result += AttributedString("\n")
            }

            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("- ") || trimmed.hasPrefix("• ") {
                let bulletContent = String(trimmed.dropFirst(2))
                result += AttributedString("  •  ")
                result += parseBold(bulletContent)
            } else if let match = trimmed.range(of: #"^\d+[\.\)]\s"#, options: .regularExpression) {
                let number = String(trimmed[match])
                let rest = String(trimmed[match.upperBound...])
                var numAttr = AttributedString(number)
                numAttr.font = .subheadline.weight(.semibold)
                result += numAttr
                result += parseBold(rest)
            } else {
                result += parseBold(line)
            }
        }

        return result
    }

    private func parseBold(_ text: String) -> AttributedString {
        var result = AttributedString()
        var remaining = text
        while let startIndex = remaining.range(of: "**") {
            let before = String(remaining[remaining.startIndex..<startIndex.lowerBound])
            result += AttributedString(before)
            remaining = String(remaining[startIndex.upperBound...])
            if let endIndex = remaining.range(of: "**") {
                let boldText = String(remaining[remaining.startIndex..<endIndex.lowerBound])
                var boldAttr = AttributedString(boldText)
                boldAttr.font = .subheadline.bold()
                result += boldAttr
                remaining = String(remaining[endIndex.upperBound...])
            } else {
                result += AttributedString("**")
            }
        }
        result += AttributedString(remaining)
        return result
    }
}

// MARK: - Typing Indicator

private struct CoachTypingIndicator: View {
    @State private var dotScale: [CGFloat] = [0.6, 0.6, 0.6]

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "brain.head.profile.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(
                    LinearGradient(colors: [.orange, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("Thinking")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)

                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(
                                LinearGradient(colors: [.orange.opacity(0.6), .purple.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                            )
                            .frame(width: 8, height: 8)
                            .scaleEffect(dotScale[index])
                    }
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 20, style: .continuous))
            }

            Spacer(minLength: 48)
        }
        .onAppear {
            for i in 0..<3 {
                withAnimation(
                    .easeInOut(duration: 0.5)
                    .repeatForever(autoreverses: true)
                    .delay(Double(i) * 0.15)
                ) {
                    dotScale[i] = 1.2
                }
            }
        }
    }
}

// MARK: - Stat Pill

private struct CoachStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
            Text(value)
                .font(.caption.bold())
                .monospacedDigit()
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 10))
    }
}

// MARK: - Conversation History Sheet

private struct ConversationHistorySheet: View {
    @Bindable var coachVM: StudyCoachViewModel
    @Binding var isPresented: Bool

    var body: some View {
        NavigationStack {
            Group {
                if coachVM.conversations.isEmpty {
                    ContentUnavailableView {
                        Label("No Conversations", systemImage: "bubble.left.and.bubble.right")
                    } description: {
                        Text("Your past conversations with the AI Coach will appear here.")
                    }
                } else {
                    List {
                        ForEach(coachVM.conversations) { conv in
                            Button {
                                Task {
                                    await coachVM.loadConversation(conv)
                                    isPresented = false
                                }
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        if let category = conv.category {
                                            Image(systemName: category.icon)
                                                .font(.caption2.weight(.bold))
                                                .foregroundStyle(category.color)
                                        }
                                        Text(conv.title)
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(.primary)
                                            .lineLimit(1)
                                        Spacer()
                                        Text(conv.updatedAt, style: .relative)
                                            .font(.caption2)
                                            .foregroundStyle(.tertiary)
                                    }

                                    Text(conv.preview)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)

                                    Text("\(conv.messageCount) messages")
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                                .padding(.vertical, 4)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    Task { await coachVM.deleteConversation(conv) }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Past Conversations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
