import SwiftUI

struct LiveSessionView: View {
    let session: LiveStudySession
    @Bindable var viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var elapsedSeconds: Int = 0
    @State private var timerActive: Bool = true
    @State private var showInviteFriends: Bool = false
    @State private var showEndConfirmation: Bool = false
    @State private var pulseAnimation: Bool = false
    @State private var breatheScale: CGFloat = 1.0
    @State private var meshPhase: CGFloat = 0

    private var isHost: Bool {
        session.hostName == "You"
    }

    private var isParticipant: Bool {
        session.participants.contains { $0.name == "You" }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    liveIndicator
                    ambientTimer
                    focusMoodRow
                    participantsGrid
                    sessionInsights
                    actionButtons
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(sessionBackground)
            .navigationTitle(session.subject)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showInviteFriends = true
                    } label: {
                        Image(systemName: "person.badge.plus")
                    }
                }
            }
            .onAppear {
                elapsedSeconds = session.elapsedSeconds
                startTimer()
                withAnimation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true)) {
                    breatheScale = 1.08
                }
                pulseAnimation = true
                withAnimation(.linear(duration: 8).repeatForever(autoreverses: true)) {
                    meshPhase = 1
                }
            }
            .alert("End Session?", isPresented: $showEndConfirmation) {
                Button("End", role: .destructive) {
                    viewModel.endSession(session)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will end the session for all participants.")
            }
            .sheet(isPresented: $showInviteFriends) {
                InviteFriendsToSessionSheet(session: session, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
        }
    }

    private var sessionBackground: some View {
        ZStack {
            Color(.systemGroupedBackground)
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ],
                colors: [
                    .clear, .green.opacity(0.03 + meshPhase * 0.02), .clear,
                    .mint.opacity(0.02), .green.opacity(0.04 * meshPhase), .teal.opacity(0.02),
                    .clear, .green.opacity(0.02), .clear
                ]
            )
            .ignoresSafeArea()
        }
    }

    private var liveIndicator: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(.red)
                    .frame(width: 8, height: 8)
                    .scaleEffect(pulseAnimation ? 1.3 : 1.0)
                    .opacity(pulseAnimation ? 0.7 : 1.0)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: pulseAnimation)

                Text("LIVE")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.red)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.red.opacity(0.08))
            .clipShape(Capsule())

            Spacer()

            HStack(spacing: 4) {
                Image(systemName: "person.2.fill")
                    .font(.caption2)
                Text("\(session.participants.count)/\(session.maxParticipants)")
                    .font(.caption.bold().monospacedDigit())
            }
            .foregroundStyle(.secondary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color(.tertiarySystemFill))
            .clipShape(Capsule())

            Button {
                UIPasteboard.general.string = session.inviteCode
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 9))
                    Text(session.inviteCode)
                        .font(.system(.caption, design: .monospaced).bold())
                }
                .foregroundStyle(.orange)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.1))
                .clipShape(Capsule())
            }
        }
    }

    private var ambientTimer: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.04))
                    .frame(width: 230, height: 230)
                    .scaleEffect(breatheScale)

                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 8)
                    .frame(width: 195, height: 195)

                Circle()
                    .trim(from: 0, to: sessionProgress)
                    .stroke(
                        AngularGradient(
                            colors: [.green.opacity(0.5), .mint, .green],
                            center: .center,
                            startAngle: .degrees(-90),
                            endAngle: .degrees(270)
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 195, height: 195)
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: sessionProgress)

                if sessionProgress > 0.01 {
                    Circle()
                        .fill(.green)
                        .frame(width: 12, height: 12)
                        .shadow(color: .green.opacity(0.5), radius: 4)
                        .offset(y: -97.5)
                        .rotationEffect(.degrees(360 * sessionProgress))
                        .animation(.linear(duration: 1), value: sessionProgress)
                }

                VStack(spacing: 6) {
                    Text(formatTime(elapsedSeconds))
                        .font(.system(size: 40, weight: .bold, design: .monospaced))
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())

                    Text("/ \(session.targetMinutes) min goal")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if sessionProgress >= 1.0 {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption)
                            Text("Goal reached!")
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.green)
                        .transition(.scale.combined(with: .opacity))
                    }
                }
            }

            Text(session.subject)
                .font(.title3.bold())
        }
        .padding(.vertical, 8)
    }

    private var focusMoodRow: some View {
        HStack(spacing: 8) {
            FocusMoodPill(icon: "brain.fill", label: "Deep Focus", isActive: true, color: .green)
            FocusMoodPill(icon: "speaker.wave.2.fill", label: "Quiet", isActive: false, color: .blue)
            FocusMoodPill(icon: "cup.and.saucer.fill", label: "Break", isActive: false, color: .orange)
        }
    }

    private var sessionProgress: Double {
        guard session.targetMinutes > 0 else { return 0 }
        return min(Double(elapsedSeconds) / Double(session.targetMinutes * 60), 1.0)
    }

    private var participantsGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Study Room")
                    .font(.headline)
                Spacer()
                HStack(spacing: 4) {
                    Circle()
                        .fill(.green)
                        .frame(width: 6, height: 6)
                    Text("\(session.participants.filter(\.isActive).count) active")
                        .font(.caption)
                        .foregroundStyle(.green)
                }
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(session.participants) { participant in
                    ParticipantTile(participant: participant, isHost: participant.name == session.hostName)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }

    private var sessionInsights: some View {
        VStack(spacing: 12) {
            HStack(spacing: 0) {
                SessionDetail(icon: "person.fill", label: "Host", value: session.hostName, color: .orange)
                Divider().frame(height: 28)
                SessionDetail(icon: "clock.fill", label: "Goal", value: "\(session.targetMinutes)m", color: .blue)
                Divider().frame(height: 28)
                SessionDetail(icon: "calendar", label: "Started", value: session.startDate.formatted(.dateTime.hour().minute()), color: .purple)
            }
            .padding(.vertical, 14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            let totalMinutes = session.participants.reduce(0) { $0 + $1.minutesStudied }
            HStack(spacing: 16) {
                InsightChip(icon: "clock.arrow.circlepath", value: "\(totalMinutes)m", label: "Combined", color: .blue)
                InsightChip(icon: "chart.line.uptrend.xyaxis", value: "\(Int(sessionProgress * 100))%", label: "Progress", color: .green)
                InsightChip(icon: "person.2.fill", value: "\(session.participants.count)", label: "Members", color: .purple)
            }
        }
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            if !isParticipant {
                Button {
                    viewModel.joinSession(session)
                } label: {
                    Label("Join Session", systemImage: "person.badge.plus")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.green)
                        .clipShape(.rect(cornerRadius: 16))
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: isParticipant)
            } else {
                HStack(spacing: 10) {
                    Button {
                        showInviteFriends = true
                    } label: {
                        Label("Invite", systemImage: "person.badge.plus")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.blue)
                            .clipShape(.rect(cornerRadius: 14))
                    }

                    Button {
                        UIPasteboard.general.string = session.inviteCode
                    } label: {
                        Label("Copy Code", systemImage: "doc.on.doc.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.orange.opacity(0.1))
                            .clipShape(.rect(cornerRadius: 14))
                    }
                }

                if isHost {
                    Button {
                        showEndConfirmation = true
                    } label: {
                        Label("End Session", systemImage: "xmark.circle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.08))
                            .clipShape(.rect(cornerRadius: 14))
                    }
                } else {
                    Button {
                        viewModel.leaveSession(session)
                        dismiss()
                    } label: {
                        Label("Leave Session", systemImage: "arrow.right.circle")
                            .font(.subheadline.bold())
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.08))
                            .clipShape(.rect(cornerRadius: 14))
                    }
                }
            }
        }
    }

    private func startTimer() {
        Task {
            while timerActive {
                try? await Task.sleep(for: .seconds(1))
                if timerActive {
                    elapsedSeconds += 1
                }
            }
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let h = seconds / 3600
        let m = (seconds % 3600) / 60
        let s = seconds % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Focus Mood Pill

private struct FocusMoodPill: View {
    let icon: String
    let label: String
    let isActive: Bool
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10))
            Text(label)
                .font(.caption.weight(.semibold))
        }
        .foregroundStyle(isActive ? .white : .secondary)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(isActive ? color : Color(.tertiarySystemFill))
        .clipShape(Capsule())
    }
}

// MARK: - Participant Tile

private struct ParticipantTile: View {
    let participant: SessionParticipant
    let isHost: Bool

    var body: some View {
        HStack(spacing: 10) {
            ZStack(alignment: .bottomTrailing) {
                Text(participant.avatarEmoji)
                    .font(.title3)
                    .frame(width: 38, height: 38)
                    .background(participant.isActive ? Color.green.opacity(0.12) : Color(.tertiarySystemFill))
                    .clipShape(Circle())

                if participant.isActive {
                    Circle()
                        .fill(.green)
                        .frame(width: 10, height: 10)
                        .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5))
                }
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(participant.name)
                        .font(.caption.bold())
                        .lineLimit(1)

                    if isHost {
                        Text("HOST")
                            .font(.system(size: 7, weight: .black))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }

                HStack(spacing: 4) {
                    Circle()
                        .fill(participant.isActive ? .green : .gray)
                        .frame(width: 4, height: 4)
                    Text(participant.isActive ? "\(participant.minutesStudied)m" : "Away")
                        .font(.system(size: 10))
                        .foregroundStyle(participant.isActive ? .green : .secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.tertiarySystemFill).opacity(0.5))
        .clipShape(.rect(cornerRadius: 12))
    }
}

// MARK: - Session Detail

private struct SessionDetail: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.caption.bold())
                .lineLimit(1)
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Insight Chip

private struct InsightChip: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Invite Friends Sheet

private struct InviteFriendsToSessionSheet: View {
    let session: LiveStudySession
    let viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("Invite Friends")
                        .font(.title3.bold())

                    HStack(spacing: 4) {
                        Text("Session Code:")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(session.inviteCode)
                            .font(.system(.subheadline, design: .monospaced).bold())
                            .foregroundStyle(.orange)
                    }
                }

                List {
                    ForEach(viewModel.friends.filter(\.isOnline)) { friend in
                        HStack(spacing: 12) {
                            Text(friend.avatarEmoji)
                                .font(.title3)
                                .frame(width: 36, height: 36)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(friend.name)
                                    .font(.subheadline.bold())
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.green)
                                        .frame(width: 5, height: 5)
                                    Text("Online")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                            }

                            Spacer()

                            Button {
                                viewModel.inviteFriendToSession(friend, session: session)
                            } label: {
                                Text("Invite")
                                    .font(.caption.bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 6)
                                    .background(Color.orange)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)

                Button {
                    UIPasteboard.general.string = session.inviteCode
                } label: {
                    Label("Copy Invite Code", systemImage: "doc.on.doc.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal)
            }
            .navigationTitle("Invite")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
