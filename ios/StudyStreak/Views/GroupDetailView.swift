import SwiftUI

struct GroupDetailView: View {
    let group: StudyGroup
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedTab: DetailTab = .leaderboard
    @State private var showLeaveAlert: Bool = false
    @State private var showShareSheet: Bool = false
    @State private var showStartSession: Bool = false
    @State private var showInviteCode: Bool = false
    @State private var showCreateChallenge: Bool = false
    @State private var showStudyRoomSetup: Bool = false
    @State private var selectedMember: GroupMember?
    @State private var showVoiceChat: Bool = false
    @State private var showShareContent: Bool = false
    @State private var headerAppeared: Bool = false

    enum DetailTab: String, CaseIterable {
        case leaderboard = "Leaderboard"
        case chat = "Chat"
        case voiceChat = "Voice"
        case shared = "Shared"
        case room = "Study Room"
        case challenges = "Challenges"
        case milestones = "Milestones"
        case info = "Info"
    }

    private var currentGroup: StudyGroup {
        viewModel.groups.first(where: { $0.id == group.id }) ?? group
    }

    private var accentColor: Color {
        Color.fromName(group.colorName)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    quickActionsBar
                    groupInsightsCard
                    weeklyActivityChart
                    weeklyProgressBar
                    tabSelector
                    tabContent
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(group.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button { showShareSheet = true } label: {
                            Label("Share Progress", systemImage: "paperplane.fill")
                        }
                        Button { showInviteCode = true } label: {
                            Label("Invite Code", systemImage: "ticket.fill")
                        }
                        if currentGroup.isJoined {
                            Button { showVoiceChat = true } label: {
                                Label("Start Voice Chat", systemImage: "phone.fill")
                            }
                            Button { showStartSession = true } label: {
                                Label("Start Study Session", systemImage: "play.circle.fill")
                            }
                            Button { showCreateChallenge = true } label: {
                                Label("Create Challenge", systemImage: "flag.fill")
                            }
                            Divider()
                            Button(role: .destructive) { showLeaveAlert = true } label: {
                                Label("Leave Group", systemImage: "arrow.right.circle")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .alert("Leave Group?", isPresented: $showLeaveAlert) {
                Button("Leave", role: .destructive) {
                    viewModel.leaveGroup(group)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("You'll lose your position on the leaderboard.")
            }
            .sheet(isPresented: $showShareSheet) {
                ShareProgressSheet(group: currentGroup, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showStartSession) {
                StartSessionSheet(groupId: group.id, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showInviteCode) {
                InviteCodeSheet(group: currentGroup)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showCreateChallenge) {
                CreateChallengeSheet(groupId: group.id, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showStudyRoomSetup) {
                StudyRoomSetupSheet(groupId: group.id, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(item: $selectedMember) { member in
                MemberProfileSheet(member: member, group: currentGroup, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showVoiceChat) {
                VoiceChatView(
                    title: "\(group.emoji) \(group.name)",
                    accentColor: Color.fromName(group.colorName),
                    participantNames: currentGroup.members.filter { !$0.isCurrentUser && $0.isOnline }.prefix(4).map { (name: $0.name, emoji: $0.avatarEmoji) }
                )
                .presentationDetents([.large])
            }
            .sheet(isPresented: $showShareContent) {
                ShareContentSheet(
                    contextName: group.name,
                    accentColor: Color.fromName(group.colorName),
                    sharedHomework: viewModel.sharedHomeworkForGroup(group.id),
                    sharedClasses: viewModel.sharedClassesForGroup(group.id),
                    onShareHomework: { viewModel.shareHomework($0, groupId: group.id) },
                    onShareClass: { viewModel.shareClass($0, groupId: group.id) }
                )
                .presentationDetents([.large])
            }
            .onAppear {
                withAnimation(.spring(duration: 0.5, bounce: 0.3)) {
                    headerAppeared = true
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [accentColor.opacity(0.25), accentColor.opacity(0.05)],
                            center: .center,
                            startRadius: 10,
                            endRadius: 55
                        )
                    )
                    .frame(width: 100, height: 100)
                    .scaleEffect(headerAppeared ? 1 : 0.7)

                Text(group.emoji)
                    .font(.system(size: 48))
                    .scaleEffect(headerAppeared ? 1 : 0.5)
            }

            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    Text(group.name)
                        .font(.title2.bold())

                    if currentGroup.groupLevel > 1 {
                        HStack(spacing: 3) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 7))
                            Text("Lv.\(currentGroup.groupLevel)")
                                .font(.system(size: 10).bold())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(accentColor.gradient)
                        .clipShape(Capsule())
                    }
                }

                HStack(spacing: 8) {
                    Text(group.subject)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(accentColor.opacity(0.1))
                        .clipShape(Capsule())

                    let onlineCount = currentGroup.members.filter(\.isOnline).count
                    if onlineCount > 0 {
                        HStack(spacing: 3) {
                            Circle()
                                .fill(.green)
                                .frame(width: 6, height: 6)
                            Text("\(onlineCount) online")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                    }
                }

                Text(group.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }

            HStack(spacing: 12) {
                DetailStatPill(value: "\(group.memberCount)", label: "Members", icon: "person.2.fill", color: accentColor)
                DetailStatPill(value: "\(group.weeklyGoalMinutes / 60)h", label: "Goal", icon: "target", color: .orange)
                DetailStatPill(value: "\(topStreak)🔥", label: "Streak", icon: "flame.fill", color: .red)
                DetailStatPill(value: "\(currentGroup.totalGroupXP)", label: "XP", icon: "star.fill", color: .yellow)
            }
            .padding(.horizontal)

            if !currentGroup.isJoined {
                Button {
                    withAnimation(.spring(duration: 0.4)) {
                        viewModel.joinGroup(group)
                    }
                } label: {
                    Label("Join Group", systemImage: "person.badge.plus")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(accentColor)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal)
                .sensoryFeedback(.impact(weight: .medium), trigger: currentGroup.isJoined)
            }
        }
        .padding(.vertical, 20)
    }

    @ViewBuilder
    private var quickActionsBar: some View {
        if currentGroup.isJoined {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    QuickActionButton(icon: "sparkles", label: currentGroup.studyRoom?.isActive == true ? "Join Room" : "Study Room", color: accentColor) {
                        if currentGroup.studyRoom?.isActive == true {
                            withAnimation { selectedTab = .room }
                        } else {
                            showStudyRoomSetup = true
                        }
                    }
                    QuickActionButton(icon: "phone.fill", label: "Voice Chat", color: .green) {
                        showVoiceChat = true
                    }
                    QuickActionButton(icon: "person.badge.plus", label: "Invite", color: .blue) {
                        showInviteCode = true
                    }
                    QuickActionButton(icon: "play.circle.fill", label: "Go Live", color: .red) {
                        showStartSession = true
                    }
                    QuickActionButton(icon: "square.and.arrow.up", label: "Share", color: .purple) {
                        showShareContent = true
                    }
                }
            }
            .contentMargins(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private var groupInsightsCard: some View {
        if currentGroup.isJoined {
            let totalMinutes = currentGroup.members.reduce(0) { $0 + $1.weeklyMinutes }
            let avgMinutes = currentGroup.members.isEmpty ? 0 : totalMinutes / currentGroup.members.count
            let completedChallenges = currentGroup.challenges.filter(\.isCompleted).count
            let unlockedMilestones = currentGroup.milestones.filter(\.isUnlocked).count

            VStack(spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .font(.caption)
                        .foregroundStyle(accentColor)
                    Text("Group Insights")
                        .font(.subheadline.bold())
                    Spacer()
                }

                HStack(spacing: 0) {
                    InsightItem(value: "\(totalMinutes / 60)h", label: "Total Hours", icon: "clock.fill", color: .blue)
                    InsightItem(value: "\(avgMinutes / 60)h", label: "Avg/Member", icon: "person.fill", color: .teal)
                    InsightItem(value: "\(completedChallenges)", label: "Completed", icon: "flag.checkered", color: .purple)
                    InsightItem(value: "\(unlockedMilestones)", label: "Milestones", icon: "star.fill", color: .yellow)
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
            .padding(.horizontal)
            .padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private var liveSessionBanner: some View {
        if let session = currentGroup.liveSession {
            HStack(spacing: 12) {
                VStack(spacing: 2) {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                    Text("LIVE")
                        .font(.system(size: 8).bold())
                        .foregroundStyle(.red)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(session.topic)
                        .font(.subheadline.bold())
                    Text("\(session.activeParticipants.joined(separator: ", ")) studying")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(session.elapsedMinutes) min")
                        .font(.caption.bold().monospacedDigit())
                    Text("\(session.activeParticipants.count) active")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                if currentGroup.isJoined {
                    Button {
                        viewModel.endLiveSession(groupId: group.id)
                    } label: {
                        Text("End")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(.red)
                            .clipShape(Capsule())
                    }
                }
            }
            .padding(14)
            .background(
                LinearGradient(colors: [.red.opacity(0.06), .orange.opacity(0.04)], startPoint: .leading, endPoint: .trailing)
            )
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
            .padding(.horizontal)
            .padding(.bottom, 12)
        }
    }

    private var weeklyActivityChart: some View {
        let activity = currentGroup.weeklyActivity.isEmpty ? (0..<7).map { _ in Int.random(in: 20...180) } : currentGroup.weeklyActivity
        let maxVal = max(activity.max() ?? 1, 1)
        let days = ["M", "T", "W", "T", "F", "S", "S"]
        let today = Calendar.current.component(.weekday, from: Date())
        let todayIndex = today == 1 ? 6 : today - 2

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Weekly Activity")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(activity.reduce(0, +)) min total")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(Array(activity.prefix(7).enumerated()), id: \.offset) { index, value in
                    WeeklyBarItem(
                        value: value,
                        maxVal: maxVal,
                        dayLabel: index < days.count ? days[index] : "",
                        isToday: index == todayIndex,
                        accentColor: accentColor
                    )
                }
            }
            .frame(height: 64)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .padding(.horizontal)
        .padding(.bottom, 12)
    }

    private var weeklyProgressBar: some View {
        let totalMinutes = currentGroup.members.reduce(0) { $0 + $1.weeklyMinutes }
        let goalMinutes = currentGroup.weeklyGoalMinutes * currentGroup.memberCount
        let progress = goalMinutes > 0 ? min(Double(totalMinutes) / Double(goalMinutes), 1.0) : 0

        return VStack(spacing: 8) {
            HStack {
                Text("Group Weekly Progress")
                    .font(.caption.weight(.semibold))
                Spacer()
                Text("\(totalMinutes / 60)h / \(goalMinutes / 60)h")
                    .font(.caption.bold())
                    .foregroundStyle(accentColor)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [accentColor.opacity(0.7), accentColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(0, geo.size.width * progress))
                }
            }
            .frame(height: 8)

            if progress >= 1.0 {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption2)
                        .foregroundStyle(.green)
                    Text("Weekly goal achieved!")
                        .font(.caption2.bold())
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom, 16)
    }

    private var topStreak: Int {
        currentGroup.members.map(\.currentStreak).max() ?? 0
    }

    private var tabSelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(DetailTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: tabIcon(for: tab))
                                .font(.system(size: 10))
                            Text(tab.rawValue)
                                .font(.subheadline.weight(.semibold))
                            if tab == .chat && !currentGroup.messages.isEmpty {
                                Text("\(currentGroup.messages.count)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(selectedTab == tab ? .white.opacity(0.3) : accentColor)
                                    .clipShape(Capsule())
                            }
                            if tab == .challenges && !currentGroup.activeChallenges.isEmpty {
                                Text("\(currentGroup.activeChallenges.count)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(selectedTab == tab ? .white.opacity(0.3) : .purple)
                                    .clipShape(Capsule())
                            }
                        }
                        .foregroundStyle(selectedTab == tab ? .white : .secondary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(selectedTab == tab ? accentColor : Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 10))
                    }
                    .sensoryFeedback(.selection, trigger: selectedTab)
                }
            }
        }
        .contentMargins(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private func tabIcon(for tab: DetailTab) -> String {
        switch tab {
        case .leaderboard: return "trophy.fill"
        case .chat: return "bubble.left.and.bubble.right.fill"
        case .voiceChat: return "phone.fill"
        case .shared: return "square.and.arrow.up"
        case .room: return "sparkles"
        case .challenges: return "flag.fill"
        case .milestones: return "star.circle.fill"
        case .info: return "info.circle.fill"
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .leaderboard:
            leaderboardContent
        case .chat:
            chatContent
        case .voiceChat:
            voiceChatContent
        case .shared:
            sharedContentTab
        case .room:
            studyRoomContent
        case .challenges:
            challengesContent
        case .milestones:
            milestonesContent
        case .info:
            infoContent
        }
    }

    private var leaderboardContent: some View {
        VStack(spacing: 8) {
            let ranked = viewModel.leaderboard(for: currentGroup)
            if ranked.count >= 3 {
                podiumView(ranked: ranked)
            }

            ForEach(Array(ranked.enumerated()), id: \.element.id) { index, member in
                Button {
                    if !member.isCurrentUser {
                        selectedMember = member
                    }
                } label: {
                    LeaderboardRow(rank: index + 1, member: member, accentColor: accentColor, weeklyGoal: group.weeklyGoalMinutes) {
                        if !member.isCurrentUser && currentGroup.isJoined {
                            viewModel.sendEncouragement(to: group.id, memberName: member.name)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
    }

    private func podiumView(ranked: [GroupMember]) -> some View {
        HStack(alignment: .bottom, spacing: 8) {
            if ranked.count >= 2 {
                PodiumCard(rank: 2, member: ranked[1], height: 100, color: Color(.systemGray4))
            }
            PodiumCard(rank: 1, member: ranked[0], height: 130, color: .orange)
            if ranked.count >= 3 {
                PodiumCard(rank: 3, member: ranked[2], height: 80, color: Color.brown.opacity(0.6))
            }
        }
        .padding(.bottom, 16)
    }

    private var chatContent: some View {
        GroupChatView(groupId: group.id, messages: currentGroup.messages, accentColor: accentColor, viewModel: viewModel)
    }

    private var voiceChatContent: some View {
        VStack(spacing: 16) {
            if currentGroup.isJoined {
                let onlineMembers = currentGroup.members.filter { $0.isOnline && !$0.isCurrentUser }

                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(accentColor.opacity(0.08))
                            .frame(width: 80, height: 80)
                        Image(systemName: "phone.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(accentColor)
                    }

                    Text("Group Voice Chat")
                        .font(.title3.bold())

                    if !onlineMembers.isEmpty {
                        Text("\(onlineMembers.count) member\(onlineMembers.count == 1 ? "" : "s") online")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: -8) {
                            ForEach(onlineMembers.prefix(5)) { member in
                                Text(member.avatarEmoji)
                                    .font(.title3)
                                    .frame(width: 40, height: 40)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Circle())
                                    .overlay {
                                        Circle().strokeBorder(Color(.systemBackground), lineWidth: 2)
                                    }
                            }
                            if onlineMembers.count > 5 {
                                Text("+\(onlineMembers.count - 5)")
                                    .font(.caption.bold())
                                    .frame(width: 40, height: 40)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Circle())
                                    .overlay {
                                        Circle().strokeBorder(Color(.systemBackground), lineWidth: 2)
                                    }
                            }
                        }
                    } else {
                        Text("No members online right now")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.top, 20)

                Button {
                    showVoiceChat = true
                } label: {
                    Label("Start Voice Chat", systemImage: "phone.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(accentColor)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal, 32)
                .sensoryFeedback(.impact(weight: .medium), trigger: showVoiceChat)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "phone.badge.plus")
                        .font(.system(size: 40))
                        .foregroundStyle(.tertiary)
                    Text("Join the group to use voice chat")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 40)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    private var sharedContentTab: some View {
        VStack(spacing: 16) {
            let hw = viewModel.sharedHomeworkForGroup(group.id)
            let cls = viewModel.sharedClassesForGroup(group.id)

            if currentGroup.isJoined {
                Button {
                    showShareContent = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                        Text("Share Homework or Classes")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(accentColor.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(accentColor.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [6]))
                    )
                }
            }

            if !hw.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "doc.text.fill")
                            .foregroundStyle(accentColor)
                        Text("Shared Homework")
                            .font(.headline)
                    }

                    ForEach(hw) { item in
                        HStack(spacing: 12) {
                            Image(systemName: "doc.text.fill")
                                .foregroundStyle(accentColor)
                                .frame(width: 36, height: 36)
                                .background(accentColor.opacity(0.1))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.assignmentTitle)
                                    .font(.subheadline.bold())
                                HStack(spacing: 6) {
                                    Text(item.className)
                                        .font(.caption)
                                        .foregroundStyle(accentColor)
                                    Text("Due \(item.dueDate.formatted(.dateTime.month().day()))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                HStack(spacing: 3) {
                                    Text(item.sharedByEmoji)
                                        .font(.caption2)
                                    Text(item.sharedBy)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 14))
                    }
                }
            }

            if !cls.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "building.columns.fill")
                            .foregroundStyle(.purple)
                        Text("Shared Classes")
                            .font(.headline)
                    }

                    ForEach(cls) { item in
                        HStack(spacing: 12) {
                            Image(systemName: "building.columns.fill")
                                .foregroundStyle(Color.fromName(item.colorName))
                                .frame(width: 36, height: 36)
                                .background(Color.fromName(item.colorName).opacity(0.1))
                                .clipShape(.rect(cornerRadius: 8))

                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.className)
                                    .font(.subheadline.bold())
                                HStack(spacing: 6) {
                                    if !item.teacher.isEmpty {
                                        Text(item.teacher)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Text(item.schedule)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                HStack(spacing: 3) {
                                    Text(item.sharedByEmoji)
                                        .font(.caption2)
                                    Text(item.sharedBy)
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                            Spacer()
                        }
                        .padding(12)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 14))
                    }
                }
            }

            if hw.isEmpty && cls.isEmpty && !currentGroup.isJoined {
                VStack(spacing: 12) {
                    Image(systemName: "tray")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("Nothing shared yet")
                        .font(.headline)
                    Text("Group members can share homework and classes here")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else if hw.isEmpty && cls.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("No shared content yet")
                        .font(.headline)
                    Text("Be the first to share homework or a class!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private var studyRoomContent: some View {
        if let room = currentGroup.studyRoom, room.isActive {
            ActiveStudyRoomView(room: room, accentColor: accentColor) {
                viewModel.leaveStudyRoom(groupId: group.id)
            }
            .padding(.horizontal)
        } else {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(accentColor.opacity(0.08))
                        .frame(width: 80, height: 80)
                    Image(systemName: "sparkles")
                        .font(.system(size: 36))
                        .foregroundStyle(accentColor.opacity(0.5))
                }

                Text("No Active Study Room")
                    .font(.title3.bold())

                Text("Start a virtual study room to focus together with your group in real-time")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)

                Button {
                    showStudyRoomSetup = true
                } label: {
                    Label("Start Study Room", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(accentColor)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal, 32)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 40)
        }
    }

    private var challengesContent: some View {
        VStack(spacing: 12) {
            if currentGroup.isJoined {
                Button {
                    showCreateChallenge = true
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                        Text("Create New Challenge")
                            .font(.subheadline.bold())
                    }
                    .foregroundStyle(accentColor)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(accentColor.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(accentColor.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [6]))
                    )
                }
            }

            if currentGroup.challenges.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "flag.checkered")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("No challenges yet")
                        .font(.headline)
                    Text("Create a challenge to motivate your group!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(currentGroup.challenges) { challenge in
                    ChallengeDetailCard(challenge: challenge, accentColor: accentColor)
                }
            }
        }
        .padding(.horizontal)
    }

    private var milestonesContent: some View {
        VStack(spacing: 12) {
            if currentGroup.milestones.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "star.circle.fill")
                        .font(.system(size: 36))
                        .foregroundStyle(.tertiary)
                    Text("No milestones yet")
                        .font(.headline)
                    Text("Group milestones will appear as you study together")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(currentGroup.milestones) { milestone in
                    MilestoneCard(milestone: milestone, accentColor: accentColor)
                }
            }
        }
        .padding(.horizontal)
    }

    private var infoContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            GroupInfoRow(icon: "calendar", label: "Created", value: group.createdDate.formatted(.dateTime.month().day().year()))
            GroupInfoRow(icon: "person.2.fill", label: "Members", value: "\(group.memberCount)")
            GroupInfoRow(icon: "target", label: "Weekly Goal", value: "\(group.weeklyGoalMinutes / 60) hours")
            GroupInfoRow(icon: "trophy.fill", label: "Top Streak", value: "\(topStreak) days")
            GroupInfoRow(icon: "book.fill", label: "Subject", value: group.subject)
            GroupInfoRow(icon: "ticket.fill", label: "Invite Code", value: currentGroup.inviteCode)
            GroupInfoRow(icon: "star.fill", label: "Group XP", value: "\(currentGroup.totalGroupXP)")
            GroupInfoRow(icon: "arrow.up.circle.fill", label: "Group Level", value: "\(currentGroup.groupLevel)")

            Divider()

            Text("Members")
                .font(.headline)

            ForEach(currentGroup.members) { member in
                Button {
                    if !member.isCurrentUser {
                        selectedMember = member
                    }
                } label: {
                    HStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            Text(member.avatarEmoji)
                                .font(.title3)
                                .frame(width: 40, height: 40)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())

                            if member.isOnline {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 10, height: 10)
                                    .overlay { Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 2) }
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(member.isCurrentUser ? "You" : member.name)
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.primary)

                                Text("Lv.\(member.level)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(.orange.gradient)
                                    .clipShape(Capsule())

                                if !member.badges.isEmpty {
                                    Text(member.badges.prefix(3).joined())
                                        .font(.caption2)
                                }
                            }
                            HStack(spacing: 8) {
                                Text("\(member.currentStreak)-day streak")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text("\(member.totalSessionsThisWeek) sessions")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(String(format: "%.1fh", member.weeklyHours))
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)
                            Text("\(member.xpPoints) XP")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }

                        if !member.isCurrentUser {
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .padding(.horizontal)
    }
}

private struct WeeklyBarItem: View {
    let value: Int
    let maxVal: Int
    let dayLabel: String
    let isToday: Bool
    let accentColor: Color

    var body: some View {
        let barHeight: CGFloat = max(4, CGFloat(value) / CGFloat(maxVal) * 48)
        let barGradient = LinearGradient(
            colors: isToday ? [accentColor, accentColor] : [accentColor.opacity(0.3), accentColor.opacity(0.6)],
            startPoint: .bottom,
            endPoint: .top
        )
        VStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 4)
                .fill(barGradient)
                .frame(height: barHeight)

            Text(dayLabel)
                .font(.system(size: 9).weight(isToday ? .bold : .regular))
                .foregroundStyle(isToday ? accentColor : .secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct QuickActionButton: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button {
            action()
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(color)
                    .frame(width: 44, height: 44)
                    .background(color.opacity(0.1))
                    .clipShape(Circle())
                Text(label)
                    .font(.system(size: 10).weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .frame(width: 68)
        }
        .sensoryFeedback(.impact(weight: .light), trigger: false)
    }
}

private struct InsightItem: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold().monospacedDigit())
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct DetailStatPill: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.06))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct MilestoneCard: View {
    let milestone: GroupMilestone
    let accentColor: Color

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(milestone.isUnlocked ? accentColor.opacity(0.15) : Color(.tertiarySystemFill))
                    .frame(width: 48, height: 48)

                Image(systemName: milestone.icon)
                    .font(.title3)
                    .foregroundStyle(milestone.isUnlocked ? accentColor : .secondary)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(milestone.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(milestone.isUnlocked ? .primary : .secondary)

                    if milestone.isUnlocked {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }

                Text(milestone.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if !milestone.isUnlocked {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.tertiarySystemFill))
                            Capsule()
                                .fill(accentColor.opacity(0.6))
                                .frame(width: max(0, geo.size.width * milestone.progress))
                        }
                    }
                    .frame(height: 4)

                    Text("\(milestone.current)/\(milestone.requirement)")
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.secondary)
                } else if let date = milestone.unlockedDate {
                    Text("Unlocked \(date.formatted(.dateTime.month().day()))")
                        .font(.caption2)
                        .foregroundStyle(.green)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(milestone.isUnlocked ? accentColor.opacity(0.04) : Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct ActiveStudyRoomView: View {
    let room: StudyRoom
    let accentColor: Color
    let onLeave: () -> Void
    @State private var elapsedSeconds: Int = 0
    @State private var timer: Task<Void, Never>?

    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Image(systemName: room.ambiance.icon)
                        .font(.title2)
                        .foregroundStyle(accentColor)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(room.ambiance.rawValue) Room")
                            .font(.headline)
                        Text(room.focusMode.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    HStack(spacing: 6) {
                        Image(systemName: room.focusMode.icon)
                            .font(.caption)
                        Text(room.focusMode.rawValue)
                            .font(.caption.bold())
                    }
                    .foregroundStyle(accentColor)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(accentColor.opacity(0.1))
                    .clipShape(Capsule())
                }

                VStack(spacing: 4) {
                    Text(formattedTime)
                        .font(.system(size: 36, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(accentColor)
                    Text("Focus Time")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(accentColor.opacity(0.04))
                .clipShape(.rect(cornerRadius: 14))
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Participants")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(room.participants.count) in room")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                ForEach(room.participants) { participant in
                    HStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            Text(participant.avatarEmoji)
                                .font(.title3)
                                .frame(width: 36, height: 36)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())

                            Circle()
                                .fill(statusColor(participant.status))
                                .frame(width: 10, height: 10)
                                .overlay { Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5) }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(participant.name)
                                    .font(.subheadline.bold())

                                Text(participant.status.rawValue)
                                    .font(.system(size: 9).weight(.semibold))
                                    .foregroundStyle(statusColor(participant.status))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(statusColor(participant.status).opacity(0.1))
                                    .clipShape(Capsule())
                            }
                            if !participant.currentTask.isEmpty {
                                Text(participant.currentTask)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Spacer()

                        Text("\(participant.minutesInRoom)m")
                            .font(.caption.bold().monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            Button(role: .destructive) {
                onLeave()
            } label: {
                Label("Leave Room", systemImage: "xmark.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(.red.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 12))
            }
        }
        .onAppear {
            timer = Task {
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    if !Task.isCancelled {
                        elapsedSeconds += 1
                    }
                }
            }
        }
        .onDisappear {
            timer?.cancel()
        }
    }

    private var formattedTime: String {
        let m = elapsedSeconds / 60
        let s = elapsedSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }

    private func statusColor(_ status: RoomParticipant.StudyStatus) -> Color {
        switch status {
        case .studying: return .green
        case .onBreak: return .orange
        case .away: return .secondary
        }
    }
}

private struct MemberProfileSheet: View {
    let member: GroupMember
    let group: StudyGroup
    let viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss

    private var rank: Int {
        viewModel.rank(for: member, in: group)
    }

    private var accentColor: Color {
        Color.fromName(group.colorName)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 12) {
                        ZStack(alignment: .bottomTrailing) {
                            Text(member.avatarEmoji)
                                .font(.system(size: 56))
                                .frame(width: 88, height: 88)
                                .background(accentColor.opacity(0.1))
                                .clipShape(Circle())

                            if member.isOnline {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 16, height: 16)
                                    .overlay { Circle().stroke(.white, lineWidth: 3) }
                            }
                        }

                        Text(member.name)
                            .font(.title2.bold())

                        HStack(spacing: 8) {
                            Text("Lv.\(member.level)")
                                .font(.caption.bold())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(.orange.gradient)
                                .clipShape(Capsule())

                            Text("Rank #\(rank)")
                                .font(.caption.bold())
                                .foregroundStyle(accentColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(accentColor.opacity(0.1))
                                .clipShape(Capsule())

                            if member.isOnline {
                                Text("Online")
                                    .font(.caption.bold())
                                    .foregroundStyle(.green)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(.green.opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }

                        if !member.badges.isEmpty {
                            HStack(spacing: 4) {
                                ForEach(member.badges, id: \.self) { badge in
                                    Text(badge)
                                        .font(.title3)
                                        .frame(width: 36, height: 36)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Circle())
                                }
                            }
                        }
                    }

                    VStack(spacing: 4) {
                        HStack {
                            Text("Level Progress")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("\(member.xpPoints) / \(member.level * 500) XP")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color(.tertiarySystemFill))
                                Capsule().fill(.orange.gradient)
                                    .frame(width: max(0, geo.size.width * member.levelProgress))
                            }
                        }
                        .frame(height: 6)
                    }
                    .padding(.horizontal)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ProfileStatCard(value: String(format: "%.1fh", member.weeklyHours), label: "This Week", icon: "clock.fill", color: .blue)
                        ProfileStatCard(value: "\(member.currentStreak)d", label: "Current Streak", icon: "flame.fill", color: .orange)
                        ProfileStatCard(value: "\(member.bestStreak)d", label: "Best Streak", icon: "trophy.fill", color: .yellow)
                        ProfileStatCard(value: "\(member.totalSessionsThisWeek)", label: "Sessions", icon: "checkmark.circle.fill", color: .green)
                        ProfileStatCard(value: "\(member.totalLifetimeMinutes / 60)h", label: "Lifetime", icon: "hourglass", color: .purple)
                        ProfileStatCard(value: "\(member.xpPoints)", label: "Total XP", icon: "star.fill", color: .orange)
                    }
                    .padding(.horizontal)

                    if member.focusMode != .none {
                        HStack(spacing: 10) {
                            Image(systemName: "brain.fill")
                                .foregroundStyle(accentColor)
                            Text("Currently in \(member.focusMode.rawValue) mode")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity)
                        .background(accentColor.opacity(0.06))
                        .clipShape(.rect(cornerRadius: 12))
                        .padding(.horizontal)
                    }

                    if !member.isOnline {
                        HStack(spacing: 6) {
                            Image(systemName: "clock")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text("Last active \(member.lastActive, style: .relative) ago")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        viewModel.sendEncouragement(to: group.id, memberName: member.name)
                        dismiss()
                    } label: {
                        Label("Send Encouragement", systemImage: "hand.thumbsup.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(accentColor)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Profile")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct ProfileStatCard: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title3.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct CreateChallengeSheet: View {
    let groupId: UUID
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var title: String = ""
    @State private var description: String = ""
    @State private var selectedIcon: String = "bolt.fill"
    @State private var targetHours: Int = 5
    @State private var durationDays: Int = 7
    @State private var reward: String = "50 XP"

    private let icons = ["bolt.fill", "flame.fill", "trophy.fill", "flag.fill", "star.fill", "target", "clock.fill", "book.fill"]
    private let rewards = ["25 XP", "50 XP", "75 XP", "100 XP", "150 XP", "200 XP"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Challenge Details") {
                    TextField("Title", text: $title)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.body)
                                    .frame(width: 40, height: 40)
                                    .background(selectedIcon == icon ? Color.orange.opacity(0.2) : Color(.tertiarySystemFill))
                                    .foregroundStyle(selectedIcon == icon ? .orange : .secondary)
                                    .clipShape(.rect(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(selectedIcon == icon ? .orange : .clear, lineWidth: 2)
                                    )
                            }
                        }
                    }
                }

                Section("Settings") {
                    Stepper("Target: \(targetHours) hours", value: $targetHours, in: 1...100)
                    Stepper("Duration: \(durationDays) days", value: $durationDays, in: 1...30)
                    Picker("Reward", selection: $reward) {
                        ForEach(rewards, id: \.self) { r in
                            Text(r).tag(r)
                        }
                    }
                }
            }
            .navigationTitle("New Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        viewModel.createChallenge(
                            groupId: groupId,
                            title: title,
                            description: description,
                            icon: selectedIcon,
                            targetHours: targetHours,
                            durationDays: durationDays,
                            reward: reward
                        )
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                    .bold()
                }
            }
        }
    }
}

private struct StudyRoomSetupSheet: View {
    let groupId: UUID
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedAmbiance: StudyRoom.Ambiance = .lofi
    @State private var selectedFocus: StudyRoom.FocusType = .pomodoro
    @State private var pomodoroMinutes: Int = 25
    @State private var breakMinutes: Int = 5

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundStyle(.blue)
                    Text("Set Up Study Room")
                        .font(.title3.bold())
                    Text("Choose your room settings")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Ambiance")
                        .font(.subheadline.bold())
                        .padding(.horizontal)

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(StudyRoom.Ambiance.allCases, id: \.self) { ambiance in
                                Button {
                                    selectedAmbiance = ambiance
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: ambiance.icon)
                                            .font(.title3)
                                        Text(ambiance.rawValue)
                                            .font(.caption)
                                    }
                                    .foregroundStyle(selectedAmbiance == ambiance ? .white : .primary)
                                    .frame(width: 72, height: 64)
                                    .background(selectedAmbiance == ambiance ? Color.blue : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 14))
                                }
                                .sensoryFeedback(.selection, trigger: selectedAmbiance)
                            }
                        }
                    }
                    .contentMargins(.horizontal, 16)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Focus Mode")
                        .font(.subheadline.bold())
                        .padding(.horizontal)

                    HStack(spacing: 10) {
                        ForEach(StudyRoom.FocusType.allCases, id: \.self) { focus in
                            Button {
                                selectedFocus = focus
                            } label: {
                                VStack(spacing: 4) {
                                    Image(systemName: focus.icon)
                                        .font(.body)
                                    Text(focus.rawValue)
                                        .font(.caption.bold())
                                    Text(focus.description)
                                        .font(.system(size: 9))
                                        .foregroundStyle(selectedFocus == focus ? .white.opacity(0.8) : .secondary)
                                }
                                .foregroundStyle(selectedFocus == focus ? .white : .primary)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(selectedFocus == focus ? Color.blue : Color(.tertiarySystemFill))
                                .clipShape(.rect(cornerRadius: 14))
                            }
                            .sensoryFeedback(.selection, trigger: selectedFocus)
                        }
                    }
                    .padding(.horizontal)
                }

                Button {
                    viewModel.startStudyRoom(groupId: groupId, ambiance: selectedAmbiance, focusMode: selectedFocus, pomodoroMinutes: pomodoroMinutes, breakMinutes: breakMinutes)
                    dismiss()
                } label: {
                    Label("Start Room", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.blue)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct PodiumCard: View {
    let rank: Int
    let member: GroupMember
    let height: CGFloat
    let color: Color

    private var medal: String {
        switch rank {
        case 1: return "🥇"
        case 2: return "🥈"
        case 3: return "🥉"
        default: return ""
        }
    }

    var body: some View {
        VStack(spacing: 6) {
            ZStack(alignment: .bottomTrailing) {
                Text(member.avatarEmoji)
                    .font(.system(size: 28))

                if member.isOnline {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                }
            }

            Text(medal)
                .font(.title3)

            Text(member.name.components(separatedBy: " ").first ?? member.name)
                .font(.caption.bold())
                .foregroundStyle(.primary)
                .lineLimit(1)

            Text(String(format: "%.1fh", member.weeklyHours))
                .font(.caption2)
                .foregroundStyle(.secondary)

            RoundedRectangle(cornerRadius: 8)
                .fill(color.gradient)
                .frame(height: height)
                .overlay(alignment: .top) {
                    VStack(spacing: 2) {
                        Text("#\(rank)")
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                        Text("\(member.xpPoints) XP")
                            .font(.system(size: 8).bold())
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .padding(.top, 8)
                }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct LeaderboardRow: View {
    let rank: Int
    let member: GroupMember
    let accentColor: Color
    let weeklyGoal: Int
    let onEncourage: () -> Void

    private var goalProgress: Double {
        guard weeklyGoal > 0 else { return 0 }
        return min(Double(member.weeklyMinutes) / Double(weeklyGoal), 1.0)
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                Text("\(rank)")
                    .font(.subheadline.bold())
                    .foregroundStyle(rank <= 3 ? accentColor : .secondary)
                    .frame(width: 24)

                ZStack(alignment: .bottomTrailing) {
                    Text(member.avatarEmoji)
                        .font(.title3)
                        .frame(width: 36, height: 36)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())

                    if member.isOnline {
                        Circle()
                            .fill(.green)
                            .frame(width: 8, height: 8)
                            .overlay { Circle().stroke(.white, lineWidth: 1.5) }
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Text(member.isCurrentUser ? "You" : member.name)
                            .font(.subheadline.bold())
                        if member.isCurrentUser {
                            Text("(you)")
                                .font(.caption)
                                .foregroundStyle(accentColor)
                        }
                        Text("Lv.\(member.level)")
                            .font(.system(size: 8).bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(.orange.gradient)
                            .clipShape(Capsule())
                    }
                    HStack(spacing: 8) {
                        HStack(spacing: 2) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.orange)
                            Text("\(member.currentStreak)d")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if goalProgress >= 1.0 {
                            HStack(spacing: 2) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.green)
                                Text("Goal met")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                            }
                        }
                        Text("\(member.xpPoints) XP")
                            .font(.caption)
                            .foregroundStyle(.orange)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(String(format: "%.1fh", member.weeklyHours))
                        .font(.subheadline.bold())

                    if !member.isCurrentUser {
                        Button {
                            onEncourage()
                        } label: {
                            Image(systemName: "hand.thumbsup.fill")
                                .font(.caption2)
                                .foregroundStyle(accentColor)
                        }
                    }
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(accentColor.opacity(0.5))
                        .frame(width: max(0, geo.size.width * goalProgress))
                }
            }
            .frame(height: 4)
        }
        .padding(12)
        .background(member.isCurrentUser ? accentColor.opacity(0.08) : Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct GroupChatView: View {
    let groupId: UUID
    let messages: [GroupMessage]
    let accentColor: Color
    @Bindable var viewModel: StudyGroupViewModel
    @State private var messageText: String = ""
    @State private var replyingTo: GroupMessage?
    @State private var showTypingIndicator: Bool = false
    @State private var typingTimer: Task<Void, Never>?
    @FocusState private var isInputFocused: Bool

    private let quickMessages = ["👋 Hey!", "📚 Studying now", "💪 Let's go!", "🤔 Need help", "☕ Break time", "🎯 On track!", "✅ Done!", "🙏 Thanks!"]
    private let reactionEmojis = ["👍", "🔥", "❤️", "😂", "🎉", "💯"]

    var body: some View {
        VStack(spacing: 0) {
            if let pinned = messages.first(where: { $0.isPinned }) {
                pinnedMessageBanner(pinned)
            }

            if messages.isEmpty {
                VStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(accentColor.opacity(0.06))
                            .frame(width: 80, height: 80)
                        Image(systemName: "bubble.left.and.bubble.right.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(accentColor.opacity(0.4))
                    }
                    Text("Start the conversation!")
                        .font(.headline)
                    Text("Say hi to your study group")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(messages) { message in
                    EnhancedChatBubble(
                        message: message,
                        accentColor: accentColor,
                        reactionEmojis: reactionEmojis,
                        allMessages: messages,
                        onReact: { emoji in
                            viewModel.toggleReaction(groupId: groupId, messageId: message.id, emoji: emoji)
                        },
                        onReply: {
                            withAnimation(.spring(duration: 0.25)) {
                                replyingTo = message
                            }
                            isInputFocused = true
                        },
                        onPin: {
                            viewModel.pinMessage(groupId: groupId, messageId: message.id)
                        }
                    )
                }
            }

            if showTypingIndicator {
                typingIndicatorView
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            Spacer().frame(height: 12)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    ForEach(quickMessages, id: \.self) { msg in
                        Button {
                            viewModel.sendMessage(to: groupId, text: msg, replyTo: replyingTo)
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
            .contentMargins(.horizontal, 0)
            .padding(.bottom, 8)

            if let reply = replyingTo {
                replyBanner(reply)
            }

            chatInputBar
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private func pinnedMessageBanner(_ message: GroupMessage) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "pin.fill")
                .font(.caption2)
                .foregroundStyle(accentColor)
                .rotationEffect(.degrees(45))

            Text(message.senderEmoji)
                .font(.caption)

            Text(message.text)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            Button {
                viewModel.pinMessage(groupId: groupId, messageId: message.id)
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 9).bold())
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(accentColor.opacity(0.06))
        .clipShape(.rect(cornerRadius: 10))
        .padding(.bottom, 8)
    }

    private var typingIndicatorView: some View {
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
    }

    @ViewBuilder
    private func replyBanner(_ message: GroupMessage) -> some View {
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
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(accentColor.opacity(0.04))
        .clipShape(.rect(cornerRadius: 10))
        .padding(.bottom, 4)
    }

    private var chatInputBar: some View {
        HStack(spacing: 8) {
            TextField("Message...", text: $messageText)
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
                viewModel.sendMessage(to: groupId, text: trimmed, replyTo: replyingTo)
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
    }

    private func simulateTyping() {
        typingTimer?.cancel()
        withAnimation { showTypingIndicator = true }
        typingTimer = Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 1.5...3.0)))
            if !Task.isCancelled {
                withAnimation { showTypingIndicator = false }
            }
        }
    }
}

private struct EnhancedChatBubble: View {
    let message: GroupMessage
    let accentColor: Color
    let reactionEmojis: [String]
    let allMessages: [GroupMessage]
    let onReact: (String) -> Void
    let onReply: () -> Void
    let onPin: () -> Void
    @State private var showReactions: Bool = false

    private var replyMessage: GroupMessage? {
        guard let replyId = message.replyToId else { return nil }
        return allMessages.first(where: { $0.id == replyId })
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if !message.isCurrentUser {
                Text(message.senderEmoji)
                    .font(.body)
                    .frame(width: 32, height: 32)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Circle())
            }

            VStack(alignment: message.isCurrentUser ? .trailing : .leading, spacing: 4) {
                if !message.isCurrentUser {
                    HStack(spacing: 6) {
                        Text(message.senderName)
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)

                        if message.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 8))
                                .foregroundStyle(accentColor)
                                .rotationEffect(.degrees(45))
                        }
                    }
                }

                if let reply = replyMessage {
                    HStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 1.5)
                            .fill(accentColor.opacity(0.5))
                            .frame(width: 2, height: 20)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(reply.senderName)
                                .font(.system(size: 9).bold())
                                .foregroundStyle(accentColor)
                            Text(reply.text)
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(accentColor.opacity(0.05))
                    .clipShape(.rect(cornerRadius: 8))
                } else if let replyName = message.replyToName {
                    HStack(spacing: 4) {
                        Image(systemName: "arrowshape.turn.up.left.fill")
                            .font(.system(size: 8))
                        Text("Replied to \(replyName)")
                            .font(.system(size: 9))
                    }
                    .foregroundStyle(.tertiary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    if message.messageType == .encouragement {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.thumbsup.fill")
                                .font(.caption2)
                                .foregroundStyle(message.isCurrentUser ? .white.opacity(0.8) : .orange)
                            Text(message.text)
                                .font(.subheadline)
                        }
                    } else if message.messageType == .studyUpdate {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.caption2)
                                .foregroundStyle(message.isCurrentUser ? .white.opacity(0.8) : .blue)
                            Text(message.text)
                                .font(.subheadline)
                        }
                    } else if message.messageType == .milestone {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.caption2)
                                .foregroundStyle(message.isCurrentUser ? .white.opacity(0.8) : .yellow)
                            Text(message.text)
                                .font(.subheadline)
                        }
                    } else {
                        Text(message.text)
                            .font(.subheadline)
                    }
                }
                .foregroundStyle(message.isCurrentUser ? .white : .primary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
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

                    Button { onPin() } label: {
                        Label(message.isPinned ? "Unpin" : "Pin Message", systemImage: message.isPinned ? "pin.slash" : "pin")
                    }

                    if message.isCurrentUser {
                        Divider()
                        Button(role: .destructive) {} label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
                }

                if !message.reactions.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(message.reactions) { reaction in
                            Button {
                                onReact(reaction.emoji)
                            } label: {
                                HStack(spacing: 2) {
                                    Text(reaction.emoji)
                                        .font(.caption2)
                                    if reaction.count > 1 {
                                        Text("\(reaction.count)")
                                            .font(.system(size: 9).bold())
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                            }
                        }

                        Button {
                            withAnimation(.spring(duration: 0.2)) {
                                showReactions.toggle()
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 9).bold())
                                .foregroundStyle(.tertiary)
                                .frame(width: 22, height: 22)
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
                                withAnimation { showReactions = false }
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

                HStack(spacing: 6) {
                    Text(message.timestamp, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

                    if message.isCurrentUser {
                        Image(systemName: "checkmark")
                            .font(.system(size: 8).bold())
                            .foregroundStyle(accentColor.opacity(0.6))
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: message.isCurrentUser ? .trailing : .leading)

            if message.isCurrentUser {
                Text(message.senderEmoji)
                    .font(.body)
                    .frame(width: 32, height: 32)
                    .background(accentColor.opacity(0.15))
                    .clipShape(Circle())
            }
        }
    }
}

private struct ChallengeDetailCard: View {
    let challenge: GroupChallenge
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: challenge.icon)
                    .font(.title3.bold())
                    .foregroundStyle(accentColor)
                    .frame(width: 40, height: 40)
                    .background(accentColor.opacity(0.12))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 2) {
                    Text(challenge.title)
                        .font(.headline)
                    Text(challenge.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                if challenge.isCompleted {
                    Image(systemName: "checkmark.seal.fill")
                        .font(.title3)
                        .foregroundStyle(.green)
                }
            }

            VStack(spacing: 6) {
                HStack {
                    Text("\(Int(challenge.progress * 100))% complete")
                        .font(.caption.bold())
                        .foregroundStyle(accentColor)
                    Spacer()
                    Text("\(challenge.currentMinutes / 60)h / \(challenge.targetMinutes / 60)h")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(
                                LinearGradient(colors: [accentColor.opacity(0.7), accentColor], startPoint: .leading, endPoint: .trailing)
                            )
                            .frame(width: max(0, geo.size.width * challenge.progress))
                    }
                }
                .frame(height: 8)
            }

            HStack {
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.caption2)
                    Text("\(challenge.daysRemaining) days left")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: "person.2.fill")
                        .font(.caption2)
                    Text("\(challenge.participants.count)")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text(challenge.reward)
                        .font(.caption.bold())
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

private struct GroupInfoRow: View {
    let icon: String
    let label: String
    let value: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(.orange)
                .frame(width: 28)

            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer()

            Text(value)
                .font(.subheadline.bold())
        }
    }
}

private struct StartSessionSheet: View {
    let groupId: UUID
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var topic: String = ""

    private let suggestedTopics = ["Review Session", "Homework Help", "Exam Prep", "Problem Sets", "Reading", "Practice Questions", "Free Study"]

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(.green)

                    Text("Start Live Session")
                        .font(.title3.bold())

                    Text("Others in the group will see you're studying")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 8)

                TextField("What are you studying?", text: $topic)
                    .padding()
                    .background(Color(.tertiarySystemFill))
                    .clipShape(.rect(cornerRadius: 14))
                    .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(suggestedTopics, id: \.self) { t in
                            Button {
                                topic = t
                            } label: {
                                Text(t)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(topic == t ? Color.green.opacity(0.15) : Color(.tertiarySystemFill))
                                    .foregroundStyle(topic == t ? .green : .secondary)
                                    .clipShape(Capsule())
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 16)

                Button {
                    let sessionTopic = topic.isEmpty ? "Study Session" : topic
                    viewModel.startLiveSession(groupId: groupId, topic: sessionTopic)
                    dismiss()
                } label: {
                    Label("Start Studying", systemImage: "play.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(.green)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal)

                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

private struct InviteCodeSheet: View {
    let group: StudyGroup
    @Environment(\.dismiss) private var dismiss
    @State private var copied: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Text(group.emoji)
                        .font(.system(size: 44))

                    Text(group.name)
                        .font(.headline)

                    Text("Share this code with friends to invite them")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 12)

                VStack(spacing: 8) {
                    Text(group.inviteCode)
                        .font(.system(size: 36, weight: .bold, design: .monospaced))
                        .tracking(6)
                        .foregroundStyle(Color.fromName(group.colorName))

                    Button {
                        UIPasteboard.general.string = group.inviteCode
                        copied = true
                        Task {
                            try? await Task.sleep(for: .seconds(2))
                            copied = false
                        }
                    } label: {
                        Label(copied ? "Copied!" : "Copy Code", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(.subheadline.bold())
                            .foregroundStyle(copied ? .green : Color.fromName(group.colorName))
                    }
                    .sensoryFeedback(.success, trigger: copied)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color.fromName(group.colorName).opacity(0.06))
                .clipShape(.rect(cornerRadius: 20))
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("Invite Code")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct ShareProgressSheet: View {
    let group: StudyGroup
    let viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss

    private var currentUser: GroupMember? {
        group.members.first(where: \.isCurrentUser)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Text(group.emoji)
                        .font(.system(size: 44))

                    Text(group.name)
                        .font(.headline)

                    if let user = currentUser {
                        let rank = viewModel.rank(for: user, in: group)
                        VStack(spacing: 12) {
                            Text("Your Rank: #\(rank)")
                                .font(.title3.bold())
                                .foregroundStyle(Color.fromName(group.colorName))

                            HStack(spacing: 24) {
                                VStack(spacing: 2) {
                                    Text(String(format: "%.1f", user.weeklyHours))
                                        .font(.headline.bold())
                                    Text("hours")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                VStack(spacing: 2) {
                                    Text("\(user.currentStreak)")
                                        .font(.headline.bold())
                                    Text("streak")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                VStack(spacing: 2) {
                                    Text("\(user.xpPoints)")
                                        .font(.headline.bold())
                                    Text("XP")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }

                                VStack(spacing: 2) {
                                    Text("Lv.\(user.level)")
                                        .font(.headline.bold())
                                    Text("level")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity)
                        .background(Color.fromName(group.colorName).opacity(0.08))
                        .clipShape(.rect(cornerRadius: 16))
                    }
                }

                Text("Share your progress to motivate friends!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    dismiss()
                } label: {
                    Label("Share via Messages", systemImage: "message.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.fromName(group.colorName))
                        .clipShape(.rect(cornerRadius: 14))
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top, 20)
            .navigationTitle("Share Progress")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
