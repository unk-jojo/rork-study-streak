import SwiftUI

struct VoiceChatView: View {
    let title: String
    let accentColor: Color
    @State private var participants: [VoiceChatParticipant]
    @State private var isMuted: Bool = false
    @State private var isSpeakerOn: Bool = true
    @State private var isHandRaised: Bool = false
    @State private var callDuration: Int = 0
    @State private var speakingTimer: Task<Void, Never>?
    @State private var durationTimer: Task<Void, Never>?
    @State private var showChat: Bool = false
    @State private var chatMessages: [VoiceChatMessage] = []
    @State private var chatText: String = ""
    @State private var audioLevels: [UUID: [CGFloat]] = [:]
    @State private var audioLevelTimer: Task<Void, Never>?
    @State private var connectionState: ConnectionState = .connecting
    @State private var showParticipantsList: Bool = false
    @State private var isScreenSharing: Bool = false
    @State private var showLeaveConfirmation: Bool = false
    @State private var showEffects: Bool = false
    @State private var selectedEffect: VoiceEffect = .none
    @State private var unreadChatCount: Int = 0
    @Environment(\.dismiss) private var dismiss

    enum ConnectionState {
        case connecting, connected, reconnecting
    }

    enum VoiceEffect: String, CaseIterable {
        case none = "None"
        case echo = "Echo"
        case deep = "Deep"
        case robot = "Robot"
        case whisper = "Whisper"

        var icon: String {
            switch self {
            case .none: return "waveform"
            case .echo: return "waveform.path.ecg"
            case .deep: return "waveform.badge.minus"
            case .robot: return "cpu"
            case .whisper: return "wind"
            }
        }
    }

    init(title: String, accentColor: Color, participantNames: [(name: String, emoji: String)]) {
        self.title = title
        self.accentColor = accentColor
        var list: [VoiceChatParticipant] = [
            VoiceChatParticipant(name: "You", avatarEmoji: "🎓", isCurrentUser: true)
        ]
        for p in participantNames {
            list.append(VoiceChatParticipant(name: p.name, avatarEmoji: p.emoji))
        }
        _participants = State(initialValue: list)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    callHeader
                        .padding(.top, 8)

                    if connectionState == .connecting {
                        connectingBanner
                            .padding(.top, 8)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    if isScreenSharing {
                        screenSharingBanner
                            .padding(.top, 8)
                            .transition(.move(edge: .top).combined(with: .opacity))
                    }

                    Spacer()

                    participantsGrid
                        .padding(.horizontal, 20)

                    Spacer()

                    if showEffects {
                        effectsPicker
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    if showChat {
                        chatOverlay
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }

                    controlBar
                        .padding(.bottom, 16)
                        .padding(.top, 12)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        showLeaveConfirmation = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 12) {
                        if connectionState == .connected {
                            HStack(spacing: 3) {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 6, height: 6)
                                Text(formattedDuration)
                                    .font(.caption2.monospacedDigit().bold())
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Button {
                            withAnimation(.spring(duration: 0.3)) {
                                showParticipantsList.toggle()
                            }
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "person.2.fill")
                                    .font(.caption)
                                Text("\(participants.count)")
                                    .font(.caption.bold())
                            }
                            .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .onAppear {
                startTimers()
                simulateConnection()
                addInitialChatMessages()
            }
            .onDisappear { cleanup() }
            .sheet(isPresented: $showParticipantsList) {
                ParticipantsListSheet(participants: participants, accentColor: accentColor)
                    .presentationDetents([.medium])
            }
            .confirmationDialog("Leave Voice Chat?", isPresented: $showLeaveConfirmation, titleVisibility: .visible) {
                Button("Leave", role: .destructive) {
                    cleanup()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You will be disconnected from the voice chat.")
            }
        }
    }

    private var backgroundGradient: some View {
        ZStack {
            Color(.systemBackground)
            LinearGradient(
                colors: [accentColor.opacity(0.04), .clear, accentColor.opacity(0.02)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        }
    }

    private var connectingBanner: some View {
        HStack(spacing: 8) {
            ProgressView()
                .tint(accentColor)
            Text("Connecting...")
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .clipShape(Capsule())
    }

    private var screenSharingBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "rectangle.inset.filled.and.person.filled")
                .font(.caption)
                .foregroundStyle(.green)
            Text("You're sharing your screen")
                .font(.caption.weight(.medium))
                .foregroundStyle(.primary)
            Spacer()
            Button {
                withAnimation(.spring(duration: 0.3)) {
                    isScreenSharing = false
                }
            } label: {
                Text("Stop")
                    .font(.caption.bold())
                    .foregroundStyle(.red)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.red.opacity(0.12))
                    .clipShape(Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .background(.green.opacity(0.08))
        .clipShape(.rect(cornerRadius: 12))
        .padding(.horizontal, 16)
    }

    private var callHeader: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Circle()
                    .fill(connectionState == .connected ? .green : .orange)
                    .frame(width: 8, height: 8)
                    .overlay {
                        if connectionState == .connected {
                            Circle()
                                .fill(.green.opacity(0.3))
                                .frame(width: 16, height: 16)
                        }
                    }
                Text(connectionState == .connected ? "Live" : "Connecting...")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(connectionState == .connected ? .green : .orange)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background((connectionState == .connected ? Color.green : Color.orange).opacity(0.1))
            .clipShape(Capsule())

            Text(title)
                .font(.title3.bold())

            if let speaker = participants.first(where: { $0.isSpeaking && !$0.isMuted }) {
                HStack(spacing: 6) {
                    Image(systemName: "waveform")
                        .font(.caption2)
                        .symbolEffect(.variableColor.iterative, isActive: true)
                    Text("\(speaker.isCurrentUser ? "You" : speaker.name) speaking")
                        .font(.caption)
                }
                .foregroundStyle(accentColor)
                .transition(.opacity)
            }
        }
    }

    private var formattedDuration: String {
        let h = callDuration / 3600
        let m = (callDuration % 3600) / 60
        let s = callDuration % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    private var participantsGrid: some View {
        let columns = participants.count <= 2
            ? [GridItem(.flexible())]
            : participants.count <= 4
                ? [GridItem(.flexible()), GridItem(.flexible())]
                : [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

        return LazyVGrid(columns: columns, spacing: 20) {
            ForEach(participants) { participant in
                EnhancedParticipantBubble(
                    participant: participant,
                    accentColor: accentColor,
                    audioLevels: audioLevels[participant.id] ?? Array(repeating: 4, count: 5),
                    isLarge: participants.count <= 2
                )
            }
        }
    }

    private var effectsPicker: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Voice Effects")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        showEffects = false
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                }
            }

            HStack(spacing: 10) {
                ForEach(VoiceEffect.allCases, id: \.self) { effect in
                    Button {
                        withAnimation(.spring(duration: 0.2)) {
                            selectedEffect = effect
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Image(systemName: effect.icon)
                                .font(.body)
                                .frame(width: 44, height: 44)
                                .background(selectedEffect == effect ? accentColor.opacity(0.15) : Color(.tertiarySystemFill))
                                .foregroundStyle(selectedEffect == effect ? accentColor : .secondary)
                                .clipShape(Circle())

                            Text(effect.rawValue)
                                .font(.system(size: 9))
                                .foregroundStyle(selectedEffect == effect ? accentColor : .secondary)
                        }
                    }
                }
            }
        }
        .padding(16)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal, 12)
    }

    private var chatOverlay: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Chat")
                    .font(.subheadline.bold())

                if unreadChatCount > 0 {
                    Text("\(unreadChatCount)")
                        .font(.system(size: 9).bold())
                        .foregroundStyle(.white)
                        .frame(width: 16, height: 16)
                        .background(.red)
                        .clipShape(Circle())
                }

                Spacer()
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        showChat = false
                    }
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            Divider()

            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(chatMessages) { msg in
                        if msg.isSystem {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle.fill")
                                    .font(.system(size: 9))
                                Text(msg.text)
                                    .font(.system(size: 10))
                            }
                            .foregroundStyle(.secondary)
                            .padding(.vertical, 2)
                        } else {
                            HStack(alignment: .top, spacing: 8) {
                                if !msg.isCurrentUser {
                                    Text(msg.senderEmoji)
                                        .font(.caption)
                                        .frame(width: 24, height: 24)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Circle())
                                }

                                VStack(alignment: msg.isCurrentUser ? .trailing : .leading, spacing: 2) {
                                    if !msg.isCurrentUser {
                                        Text(msg.senderName)
                                            .font(.system(size: 10).bold())
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(msg.text)
                                        .font(.caption)
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(msg.isCurrentUser ? accentColor : Color(.tertiarySystemFill))
                                        .foregroundStyle(msg.isCurrentUser ? .white : .primary)
                                        .clipShape(.rect(cornerRadius: 12))
                                }
                                .frame(maxWidth: .infinity, alignment: msg.isCurrentUser ? .trailing : .leading)

                                if msg.isCurrentUser {
                                    Text("🎓")
                                        .font(.caption)
                                        .frame(width: 24, height: 24)
                                        .background(accentColor.opacity(0.15))
                                        .clipShape(Circle())
                                }
                            }
                            .padding(.horizontal, 12)
                        }
                    }
                }
                .padding(.vertical, 8)
            }
            .frame(height: 180)
            .defaultScrollAnchor(.bottom)

            Divider()

            HStack(spacing: 8) {
                TextField("Message...", text: $chatText)
                    .textFieldStyle(.plain)
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(.rect(cornerRadius: 16))

                Button {
                    sendChatMessage()
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.title3)
                        .foregroundStyle(chatText.trimmingCharacters(in: .whitespaces).isEmpty ? Color(.tertiaryLabel) : accentColor)
                }
                .disabled(chatText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal, 12)
    }

    private var controlBar: some View {
        VStack(spacing: 12) {
            HStack(spacing: 14) {
                VoiceControlButton(
                    icon: isMuted ? "mic.slash.fill" : "mic.fill",
                    label: isMuted ? "Unmute" : "Mute",
                    isActive: isMuted,
                    activeColor: .red
                ) {
                    isMuted.toggle()
                    if let idx = participants.firstIndex(where: \.isCurrentUser) {
                        participants[idx].isMuted = isMuted
                    }
                }
                .sensoryFeedback(.impact(weight: .light), trigger: isMuted)

                VoiceControlButton(
                    icon: isSpeakerOn ? "speaker.wave.2.fill" : "speaker.slash.fill",
                    label: isSpeakerOn ? "Speaker" : "Earpiece",
                    isActive: false,
                    activeColor: accentColor
                ) {
                    isSpeakerOn.toggle()
                }
                .sensoryFeedback(.selection, trigger: isSpeakerOn)

                VoiceControlButton(
                    icon: isHandRaised ? "hand.raised.fill" : "hand.raised",
                    label: isHandRaised ? "Lower" : "Raise",
                    isActive: isHandRaised,
                    activeColor: .yellow
                ) {
                    isHandRaised.toggle()
                    if let idx = participants.firstIndex(where: \.isCurrentUser) {
                        participants[idx].isHandRaised = isHandRaised
                    }
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: isHandRaised)

                VoiceControlButton(
                    icon: "sparkles",
                    label: "Effects",
                    isActive: showEffects || selectedEffect != .none,
                    activeColor: .purple
                ) {
                    withAnimation(.spring(duration: 0.3)) {
                        showEffects.toggle()
                        if showEffects { showChat = false }
                    }
                }

                VoiceControlButton(
                    icon: "bubble.left.fill",
                    label: "Chat",
                    isActive: showChat,
                    activeColor: accentColor,
                    badge: showChat ? 0 : unreadChatCount
                ) {
                    withAnimation(.spring(duration: 0.3)) {
                        showChat.toggle()
                        if showChat {
                            showEffects = false
                            unreadChatCount = 0
                        }
                    }
                }
            }

            HStack(spacing: 20) {
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        isScreenSharing.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isScreenSharing ? "rectangle.inset.filled.and.person.filled" : "rectangle.on.rectangle")
                            .font(.caption)
                        Text(isScreenSharing ? "Stop Sharing" : "Share Screen")
                            .font(.caption.weight(.medium))
                    }
                    .foregroundStyle(isScreenSharing ? .green : .secondary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(isScreenSharing ? Color.green.opacity(0.12) : Color(.tertiarySystemFill))
                    .clipShape(Capsule())
                }

                Spacer()

                Button {
                    showLeaveConfirmation = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "phone.down.fill")
                            .font(.caption)
                        Text("Leave")
                            .font(.caption.bold())
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.red.gradient)
                    .clipShape(Capsule())
                    .shadow(color: .red.opacity(0.25), radius: 8, y: 4)
                }
                .sensoryFeedback(.impact(weight: .heavy), trigger: showLeaveConfirmation)
            }
            .padding(.horizontal, 16)
        }
    }

    private func simulateConnection() {
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation(.spring(duration: 0.4)) {
                connectionState = .connected
            }

            try? await Task.sleep(for: .seconds(2))
            let systemMsg = VoiceChatMessage(senderName: "System", senderEmoji: "📢", text: "\(participants.filter { !$0.isCurrentUser }.first?.name ?? "Someone") joined the call", isSystem: true)
            chatMessages.append(systemMsg)
        }
    }

    private func addInitialChatMessages() {
        let others = participants.filter { !$0.isCurrentUser }
        guard let first = others.first else { return }
        chatMessages = [
            VoiceChatMessage(senderName: "System", senderEmoji: "📢", text: "Voice chat started", isSystem: true),
            VoiceChatMessage(senderName: first.name, senderEmoji: first.avatarEmoji, text: "Hey! Ready to study? 📚"),
        ]
    }

    private func sendChatMessage() {
        let trimmed = chatText.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        chatMessages.append(VoiceChatMessage(senderName: "You", senderEmoji: "🎓", text: trimmed, isCurrentUser: true))
        chatText = ""

        Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.0)))
            let others = participants.filter { !$0.isCurrentUser }
            guard let responder = others.randomElement() else { return }

            let lastMsg = trimmed.lowercased()
            let replies: [String]
            if lastMsg.contains("help") || lastMsg.contains("question") {
                replies = ["Sure, what's up? 🤔", "I can help!", "Ask away!", "Let me think... 🧠"]
            } else if lastMsg.contains("break") || lastMsg.contains("pause") {
                replies = ["Good idea! ☕", "5 min break?", "I need one too 😅", "Let's recharge! 🔋"]
            } else {
                replies = ["Got it! 👍", "Nice!", "Sounds good 📚", "Let's do it 💪", "Okay!", "🔥", "Agree!", "Great point!"]
            }

            let reply = VoiceChatMessage(senderName: responder.name, senderEmoji: responder.avatarEmoji, text: replies.randomElement() ?? "👍")
            chatMessages.append(reply)

            if !showChat {
                unreadChatCount += 1
            }
        }
    }

    private func startTimers() {
        durationTimer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled {
                    callDuration += 1
                }
            }
        }
        speakingTimer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.5)))
                if !Task.isCancelled {
                    let nonMutedIndices = participants.indices.filter { !participants[$0].isMuted }
                    for i in participants.indices {
                        participants[i].isSpeaking = false
                    }
                    if let speakerIdx = nonMutedIndices.randomElement() {
                        participants[speakerIdx].isSpeaking = true
                    }
                }
            }
        }
        audioLevelTimer = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(300))
                if !Task.isCancelled {
                    for p in participants {
                        let levels: [CGFloat]
                        if p.isSpeaking && !p.isMuted {
                            levels = (0..<5).map { _ in CGFloat.random(in: 6...20) }
                        } else {
                            levels = (0..<5).map { _ in CGFloat.random(in: 2...5) }
                        }
                        audioLevels[p.id] = levels
                    }
                }
            }
        }
    }

    private func cleanup() {
        durationTimer?.cancel()
        speakingTimer?.cancel()
        audioLevelTimer?.cancel()
    }
}

struct VoiceChatMessage: Identifiable {
    let id: UUID = UUID()
    let senderName: String
    let senderEmoji: String
    let text: String
    var isCurrentUser: Bool = false
    var isSystem: Bool = false
}

private struct VoiceControlButton: View {
    let icon: String
    let label: String
    let isActive: Bool
    let activeColor: Color
    var badge: Int = 0
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            VStack(spacing: 5) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isActive ? activeColor : .primary)
                        .frame(width: 48, height: 48)
                        .background(isActive ? activeColor.opacity(0.12) : Color(.tertiarySystemFill))
                        .clipShape(Circle())
                        .contentTransition(.symbolEffect(.replace))

                    if badge > 0 {
                        Text("\(badge)")
                            .font(.system(size: 9).bold())
                            .foregroundStyle(.white)
                            .frame(width: 16, height: 16)
                            .background(.red)
                            .clipShape(Circle())
                            .offset(x: 2, y: -2)
                    }
                }
                Text(label)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

private struct EnhancedParticipantBubble: View {
    let participant: VoiceChatParticipant
    let accentColor: Color
    let audioLevels: [CGFloat]
    let isLarge: Bool

    private var size: CGFloat { isLarge ? 100 : 76 }
    private var ringSize: CGFloat { size + 16 }
    private var emojiSize: CGFloat { isLarge ? 44 : 36 }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                if participant.isSpeaking && !participant.isMuted {
                    Circle()
                        .fill(accentColor.opacity(0.08))
                        .frame(width: ringSize + 8, height: ringSize + 8)
                        .scaleEffect(1.05)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: participant.isSpeaking)

                    Circle()
                        .strokeBorder(
                            AngularGradient(
                                colors: [accentColor, accentColor.opacity(0.3), accentColor],
                                center: .center
                            ),
                            lineWidth: 3
                        )
                        .frame(width: ringSize, height: ringSize)
                }

                Text(participant.avatarEmoji)
                    .font(.system(size: emojiSize))
                    .frame(width: size, height: size)
                    .background(
                        participant.isSpeaking && !participant.isMuted
                            ? accentColor.opacity(0.12)
                            : Color(.tertiarySystemFill)
                    )
                    .clipShape(Circle())

                if participant.isMuted {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Image(systemName: "mic.slash.fill")
                                .font(.system(size: 10).bold())
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(.red.gradient)
                                .clipShape(Circle())
                                .overlay {
                                    Circle().stroke(Color(.systemBackground), lineWidth: 2)
                                }
                        }
                    }
                    .frame(width: size, height: size)
                }

                if participant.isHandRaised {
                    VStack {
                        HStack {
                            Text("✋")
                                .font(.system(size: 14))
                                .frame(width: 24, height: 24)
                                .background(.yellow.opacity(0.9))
                                .clipShape(Circle())
                                .overlay {
                                    Circle().stroke(Color(.systemBackground), lineWidth: 2)
                                }
                            Spacer()
                        }
                        Spacer()
                    }
                    .frame(width: size, height: size)
                }
            }
            .frame(width: ringSize + 8, height: ringSize + 8)

            VStack(spacing: 4) {
                Text(participant.isCurrentUser ? "You" : participant.name.components(separatedBy: " ").first ?? participant.name)
                    .font(.caption.bold())
                    .lineLimit(1)

                if participant.isSpeaking && !participant.isMuted {
                    AudioWaveformView(levels: audioLevels, color: accentColor)
                        .frame(width: 32, height: 14)
                } else {
                    Text(participant.isMuted ? "Muted" : "Listening")
                        .font(.system(size: 10))
                        .foregroundStyle(participant.isMuted ? .red.opacity(0.7) : .secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

private struct AudioWaveformView: View {
    let levels: [CGFloat]
    let color: Color

    var body: some View {
        HStack(spacing: 2) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(color)
                    .frame(width: 3, height: level)
                    .animation(.easeInOut(duration: 0.2), value: level)
            }
        }
    }
}

private struct ParticipantsListSheet: View {
    let participants: [VoiceChatParticipant]
    let accentColor: Color
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(participants) { p in
                        HStack(spacing: 14) {
                            Text(p.avatarEmoji)
                                .font(.title3)
                                .frame(width: 40, height: 40)
                                .background(p.isSpeaking ? accentColor.opacity(0.12) : Color(.tertiarySystemFill))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 6) {
                                    Text(p.isCurrentUser ? "You" : p.name)
                                        .font(.subheadline.bold())
                                    if p.isCurrentUser {
                                        Text("(You)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                HStack(spacing: 8) {
                                    if p.isSpeaking && !p.isMuted {
                                        HStack(spacing: 3) {
                                            Circle().fill(.green).frame(width: 5, height: 5)
                                            Text("Speaking")
                                                .font(.caption)
                                                .foregroundStyle(.green)
                                        }
                                    } else if p.isMuted {
                                        HStack(spacing: 3) {
                                            Image(systemName: "mic.slash.fill")
                                                .font(.system(size: 9))
                                            Text("Muted")
                                                .font(.caption)
                                        }
                                        .foregroundStyle(.red)
                                    } else {
                                        Text("Listening")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    if p.isHandRaised {
                                        Text("✋ Hand Raised")
                                            .font(.caption)
                                            .foregroundStyle(.yellow)
                                    }
                                }
                            }

                            Spacer()

                            if p.isSpeaking && !p.isMuted {
                                Image(systemName: "waveform")
                                    .font(.caption)
                                    .foregroundStyle(accentColor)
                                    .symbolEffect(.variableColor.iterative)
                            }
                        }
                    }
                } header: {
                    Text("\(participants.count) Participants")
                }
            }
            .navigationTitle("Participants")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
