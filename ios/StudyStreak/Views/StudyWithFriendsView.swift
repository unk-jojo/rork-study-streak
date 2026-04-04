import SwiftUI

struct StudyWithFriendsView: View {
    @State private var viewModel = FriendsViewModel()
    @State private var selectedTab: FriendsTab = .activity
    @State private var animateStats: Bool = false
    @State private var pulseOnline: Bool = false
    @State private var headerPhase: CGFloat = 0
    @State private var showMoodPicker: Bool = false

    enum FriendsTab: String, CaseIterable {
        case activity = "Activity"
        case friends = "Friends"
        case leaderboard = "Leaderboard"
        case live = "Live"
        case challenges = "Challenges"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    heroHeader
                    moodAndQuickActions
                        .padding(.top, 12)
                    studyingNowRibbon
                        .padding(.top, 14)
                    tabPicker
                        .padding(.top, 16)
                    tabContent
                        .padding(.top, 12)
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Study Together")
            .searchable(text: $viewModel.searchText, prompt: "Search friends")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            viewModel.showAddFriend = true
                        } label: {
                            Label("Add by Code", systemImage: "person.badge.plus")
                        }
                        Button {
                            viewModel.showContactsPicker = true
                        } label: {
                            Label("Import from Contacts", systemImage: "person.crop.circle.badge.plus")
                        }
                        Divider()
                        Button {
                            viewModel.showCreateSession = true
                        } label: {
                            Label("Start Live Session", systemImage: "play.circle.fill")
                        }
                        Button {
                            viewModel.showCreateChallenge = true
                        } label: {
                            Label("Challenge a Friend", systemImage: "figure.run")
                        }
                        Divider()
                        Button {
                            viewModel.showShareContent = true
                        } label: {
                            Label("Share Content", systemImage: "square.and.arrow.up")
                        }
                        Button {
                            viewModel.showShareStreak = true
                        } label: {
                            Label("Share My Streak", systemImage: "flame.fill")
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showAddFriend) {
                AddFriendSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $viewModel.showCreateSession) {
                CreateLiveSessionSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $viewModel.selectedSession) { session in
                LiveSessionView(session: session, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $viewModel.showShareStreak) {
                ShareStreakView(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $viewModel.showContactsPicker) {
                ContactsPickerView { contacts in
                    viewModel.importFromContacts(contacts)
                }
            }
            .sheet(isPresented: $viewModel.showCreateChallenge) {
                CreateFriendChallengeSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $viewModel.selectedFriend) { friend in
                FriendProfileSheet(friend: friend, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $viewModel.showVoiceChat) {
                if let friend = viewModel.voiceChatFriend {
                    VoiceChatView(
                        title: "Call with \(friend.firstName)",
                        accentColor: .orange,
                        participantNames: [(name: friend.name, emoji: friend.avatarEmoji)]
                    )
                    .presentationDetents([.large])
                }
            }
            .sheet(isPresented: $viewModel.showShareContent) {
                ShareContentSheet(
                    contextName: "Study Friends",
                    accentColor: .orange,
                    sharedHomework: viewModel.sharedHomework,
                    sharedClasses: viewModel.sharedClasses,
                    onShareHomework: { viewModel.shareHomework($0) },
                    onShareClass: { viewModel.shareClass($0) }
                )
                .presentationDetents([.large])
            }
            .sheet(isPresented: $viewModel.showFriendComparison) {
                if let friend = viewModel.comparisonFriend {
                    FriendComparisonSheet(friend: friend, viewModel: viewModel)
                        .presentationDetents([.large])
                }
            }
            .onAppear {
                withAnimation(.spring(duration: 0.8).delay(0.2)) {
                    animateStats = true
                }
                pulseOnline = true
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: true)) {
                    headerPhase = 1
                }
            }
        }
    }

    private var heroHeader: some View {
        ZStack {
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [Float(0.4 + headerPhase * 0.2), 0.5], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ],
                colors: [
                    .orange.opacity(0.3), .pink.opacity(0.15), .purple.opacity(0.2),
                    .orange.opacity(0.15), .orange.opacity(0.08), .blue.opacity(0.15),
                    .yellow.opacity(0.1), .orange.opacity(0.12), .mint.opacity(0.1)
                ]
            )
            .frame(height: 280)
            .overlay(.ultraThinMaterial.opacity(0.3))

            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Your Code")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        Text(viewModel.myFriendCode)
                            .font(.system(.title3, design: .monospaced).bold())
                            .foregroundStyle(.orange)
                    }

                    Spacer()

                    Button {
                        UIPasteboard.general.string = viewModel.myFriendCode
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: "doc.on.doc.fill")
                                .font(.system(size: 10))
                            Text("Copy")
                                .font(.caption2.bold())
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.orange.gradient)
                        .clipShape(Capsule())
                    }
                    .sensoryFeedback(.selection, trigger: false)
                }
                .padding(.horizontal, 20)

                miniPodium
                    .padding(.horizontal, 20)

                HStack(spacing: 4) {
                    HeroStatPill(
                        icon: "person.2.fill",
                        value: "\(viewModel.friends.count)",
                        label: "Friends",
                        color: .blue
                    )
                    HeroStatPill(
                        icon: "circle.fill",
                        value: "\(viewModel.onlineFriends.count)",
                        label: "Online",
                        color: .green,
                        pulse: pulseOnline && !viewModel.onlineFriends.isEmpty
                    )
                    HeroStatPill(
                        icon: "book.fill",
                        value: "\(viewModel.totalFriendsStudyingToday)",
                        label: "Studying",
                        color: .purple
                    )
                    HeroStatPill(
                        icon: "flame.fill",
                        value: "\(viewModel.averageGroupStreak)",
                        label: "Avg Streak",
                        color: .orange
                    )
                }
                .padding(.horizontal, 16)

                if let topFriend = viewModel.mostActiveToday, topFriend.todayMinutes > 0 {
                    HStack(spacing: 8) {
                        Text(topFriend.avatarEmoji)
                            .font(.caption)
                        Text("\(topFriend.firstName) is crushing it today — \(topFriend.todayMinutes) min!")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                }
            }
        }
    }

    private var miniPodium: some View {
        let top3 = viewModel.topThree
        return HStack(alignment: .bottom, spacing: 8) {
            if top3.count >= 2 {
                MiniPodiumSlot(friend: top3[1], place: 2, height: 36)
            }
            if top3.count >= 1 {
                MiniPodiumSlot(friend: top3[0], place: 1, height: 48)
            }
            if top3.count >= 3 {
                MiniPodiumSlot(friend: top3[2], place: 3, height: 28)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var moodAndQuickActions: some View {
        VStack(spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    Button {
                        showMoodPicker.toggle()
                    } label: {
                        HStack(spacing: 6) {
                            Text(viewModel.myMood.emoji)
                                .font(.body)
                            Text(viewModel.myMood.label)
                                .font(.caption.bold())
                                .foregroundStyle(.primary)
                            Image(systemName: "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(Capsule())
                    }

                    QuickActionChip(icon: "play.circle.fill", label: "Start Session", color: .green) {
                        viewModel.showCreateSession = true
                    }

                    QuickActionChip(icon: "figure.run", label: "Challenge", color: .orange) {
                        viewModel.showCreateChallenge = true
                    }

                    QuickActionChip(icon: "person.badge.plus", label: "Add Friend", color: .blue) {
                        viewModel.showAddFriend = true
                    }

                    QuickActionChip(icon: "square.and.arrow.up", label: "Share", color: .purple) {
                        viewModel.showShareContent = true
                    }
                }
            }
            .contentMargins(.horizontal, 16)

            if showMoodPicker {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(StudyMood.allCases, id: \.self) { mood in
                            Button {
                                withAnimation(.spring(duration: 0.3)) {
                                    viewModel.updateMood(mood)
                                    showMoodPicker = false
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(mood.emoji)
                                        .font(.caption)
                                    Text(mood.label)
                                        .font(.caption2.bold())
                                }
                                .foregroundStyle(viewModel.myMood == mood ? .white : .primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(viewModel.myMood == mood ? Color.orange : Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 16)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
    }

    @ViewBuilder
    private var studyingNowRibbon: some View {
        let studying = viewModel.studyingFriends
        if !studying.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.green)
                        .frame(width: 7, height: 7)
                        .scaleEffect(pulseOnline ? 1.4 : 1.0)
                        .opacity(pulseOnline ? 0.6 : 1.0)
                        .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulseOnline)
                    Text("Studying Right Now")
                        .font(.subheadline.bold())
                    Spacer()
                    Text("\(studying.count) friends")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(studying) { friend in
                            StudyingNowBubble(friend: friend) {
                                viewModel.selectedFriend = friend
                            } onNudge: {
                                viewModel.nudgeFriend(friend)
                            }
                        }
                    }
                }
                .contentMargins(.horizontal, 16)
            }
        }
    }

    private var tabPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(FriendsTab.allCases, id: \.self) { tab in
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            selectedTab = tab
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: tabIcon(for: tab))
                                .font(.caption2)
                            Text(tab.rawValue)
                                .font(.subheadline.weight(.semibold))
                            if tab == .live && !viewModel.activeSessions.isEmpty {
                                Text("\(viewModel.activeSessions.count)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(selectedTab == tab ? .white.opacity(0.3) : .green)
                                    .clipShape(Capsule())
                            }
                            if tab == .challenges && !viewModel.activeChallenges.isEmpty {
                                Text("\(viewModel.activeChallenges.count)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(selectedTab == tab ? .white.opacity(0.3) : .orange)
                                    .clipShape(Capsule())
                            }
                            if tab == .activity && !viewModel.activityFeed.isEmpty {
                                Circle()
                                    .fill(.red)
                                    .frame(width: 6, height: 6)
                            }
                        }
                        .foregroundStyle(selectedTab == tab ? .white : .secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(selectedTab == tab ? Color.orange : Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 10))
                    }
                }
            }
        }
        .contentMargins(.horizontal, 16)
    }

    private func tabIcon(for tab: FriendsTab) -> String {
        switch tab {
        case .activity: return "bolt.fill"
        case .friends: return "person.2.fill"
        case .leaderboard: return "trophy.fill"
        case .live: return "antenna.radiowaves.left.and.right"
        case .challenges: return "figure.run"
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .activity:
            activityFeedContent
        case .friends:
            friendsContent
        case .leaderboard:
            leaderboardContent
        case .live:
            liveSessionsContent
        case .challenges:
            challengesContent
        }
    }

    // MARK: - Activity Feed

    private var activityFeedContent: some View {
        VStack(spacing: 16) {
            if !viewModel.friendSuggestions.isEmpty {
                suggestionsSection
            }

            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.orange)
                    Text("Recent Activity")
                        .font(.headline)
                    Spacer()
                }
                .padding(.horizontal)

                if viewModel.activityFeed.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "tray")
                            .font(.system(size: 36))
                            .foregroundStyle(.tertiary)
                        Text("No activity yet")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                } else {
                    LazyVStack(spacing: 0) {
                        ForEach(viewModel.activityFeed) { activity in
                            ActivityFeedRow(activity: activity)
                        }
                    }
                    .padding(.horizontal)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 16))
                    .padding(.horizontal)
                }
            }
        }
    }

    private var suggestionsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "sparkle.magnifyingglass")
                    .foregroundStyle(.blue)
                Text("Suggested Friends")
                    .font(.headline)
                Spacer()
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.friendSuggestions) { suggestion in
                        SuggestionCard(suggestion: suggestion) {
                            withAnimation(.spring(duration: 0.3)) {
                                viewModel.addSuggestedFriend(suggestion)
                            }
                        } onDismiss: {
                            withAnimation(.spring(duration: 0.3)) {
                                viewModel.dismissSuggestion(suggestion)
                            }
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 16)
        }
    }

    // MARK: - Friends Tab

    private var friendsContent: some View {
        VStack(spacing: 12) {
            if !viewModel.onlineFriends.isEmpty {
                onlineNowSection
            }
            allFriendsSection
        }
    }

    private var onlineNowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                Text("Online Now")
                    .font(.headline)
                Text("(\(viewModel.onlineFriends.count))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.onlineFriends) { friend in
                        OnlineFriendBubble(friend: friend, isNudged: viewModel.nudgedFriendId == friend.id) {
                            viewModel.nudgeFriend(friend)
                        } onTap: {
                            viewModel.selectedFriend = friend
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 16)
        }
    }

    private var allFriendsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("All Friends")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.friends.count)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            if viewModel.filteredFriends.isEmpty {
                emptyFriendsState
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(viewModel.filteredFriends) { friend in
                        EnhancedFriendRow(friend: friend, viewModel: viewModel)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private var emptyFriendsState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.06))
                    .frame(width: 88, height: 88)
                Image(systemName: "person.2.slash")
                    .font(.system(size: 36))
                    .foregroundStyle(.tertiary)
            }
            Text("No friends yet")
                .font(.title3.bold())
            Text("Add friends with their friend code\nto study together")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                Button {
                    viewModel.showAddFriend = true
                } label: {
                    Label("Add by Code", systemImage: "person.badge.plus")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.orange)
                        .clipShape(Capsule())
                }
                Button {
                    viewModel.showContactsPicker = true
                } label: {
                    Label("Contacts", systemImage: "person.crop.circle.badge.plus")
                        .font(.subheadline.bold())
                        .foregroundStyle(.orange)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 12)
                        .background(Color.orange.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    // MARK: - Leaderboard Tab

    private var leaderboardContent: some View {
        VStack(spacing: 16) {
            leaderboardPodium
                .padding(.horizontal)

            VStack(alignment: .leading, spacing: 8) {
                Text("Full Rankings")
                    .font(.headline)
                    .padding(.horizontal)

                LazyVStack(spacing: 6) {
                    ForEach(Array(viewModel.leaderboard.enumerated()), id: \.element.id) { index, friend in
                        LeaderboardRow(friend: friend, rank: index + 1) {
                            viewModel.selectedFriend = friend
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private var leaderboardPodium: some View {
        let top3 = viewModel.topThree
        return VStack(spacing: 0) {
            HStack(alignment: .bottom, spacing: 12) {
                if top3.count >= 2 {
                    PodiumColumn(friend: top3[1], place: 2, barHeight: 80, color: .gray)
                }
                if top3.count >= 1 {
                    PodiumColumn(friend: top3[0], place: 1, barHeight: 110, color: .yellow)
                }
                if top3.count >= 3 {
                    PodiumColumn(friend: top3[2], place: 3, barHeight: 60, color: .orange.opacity(0.7))
                }
            }
            .padding(.top, 24)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [.orange.opacity(0.06), .yellow.opacity(0.04), .clear],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 20))
        }
    }

    // MARK: - Live Sessions Tab

    private var liveSessionsContent: some View {
        VStack(spacing: 12) {
            if viewModel.activeSessions.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.06))
                            .frame(width: 88, height: 88)
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 34))
                            .foregroundStyle(.green.opacity(0.5))
                            .symbolEffect(.variableColor.iterative)
                    }
                    Text("No Live Sessions")
                        .font(.title3.bold())
                    Text("Start a live study session\nand invite friends to join")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button {
                        viewModel.showCreateSession = true
                    } label: {
                        Label("Start Session", systemImage: "play.circle.fill")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.green)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.activeSessions) { session in
                        EnhancedLiveSessionCard(session: session) {
                            viewModel.selectedSession = session
                        }
                    }
                }
                .padding(.horizontal)
            }

            Button {
                viewModel.showCreateSession = true
            } label: {
                Label("Create New Session", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.green.opacity(0.1))
                    .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal)
        }
    }

    // MARK: - Challenges Tab

    private var challengesContent: some View {
        VStack(spacing: 12) {
            if viewModel.activeChallenges.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.orange.opacity(0.06))
                            .frame(width: 88, height: 88)
                        Image(systemName: "figure.run")
                            .font(.system(size: 34))
                            .foregroundStyle(.orange.opacity(0.5))
                    }
                    Text("No Active Challenges")
                        .font(.title3.bold())
                    Text("Challenge a friend to see\nwho can study more!")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button {
                        viewModel.showCreateChallenge = true
                    } label: {
                        Label("Start a Challenge", systemImage: "figure.run")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.orange)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.activeChallenges) { challenge in
                        FriendChallengeCard(challenge: challenge)
                    }
                }
                .padding(.horizontal)
            }

            Button {
                viewModel.showCreateChallenge = true
            } label: {
                Label("New Challenge", systemImage: "plus.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal)
        }
    }
}

// MARK: - Quick Action Chip

private struct QuickActionChip: View {
    let icon: String
    let label: String
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                    .foregroundStyle(color)
                Text(label)
                    .font(.caption.bold())
                    .foregroundStyle(.primary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(Capsule())
        }
    }
}

// MARK: - Activity Feed Row

private struct ActivityFeedRow: View {
    let activity: FriendActivity

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(activity.type.color.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: activity.type.icon)
                    .font(.system(size: 14))
                    .foregroundStyle(activity.type.color)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 4) {
                    Text(activity.friendEmoji)
                        .font(.caption)
                    Text(activity.friendName)
                        .font(.subheadline.bold())
                    Text(activity.type.verb)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text(activity.detail)
                    .font(.caption.bold())
                    .foregroundStyle(activity.type.color)
            }

            Spacer(minLength: 0)

            Text(activity.timeAgoText)
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
    }
}

// MARK: - Suggestion Card

private struct SuggestionCard: View {
    let suggestion: FriendSuggestion
    let onAdd: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Spacer()
                Button {
                    onDismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.tertiary)
                        .frame(width: 20, height: 20)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                }
            }

            Text(suggestion.emoji)
                .font(.system(size: 32))
                .frame(width: 56, height: 56)
                .background(Color(.tertiarySystemFill))
                .clipShape(Circle())

            VStack(spacing: 3) {
                Text(suggestion.name)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Text(suggestion.reason)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }

            if suggestion.mutualFriends > 0 {
                HStack(spacing: 3) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 8))
                    Text("\(suggestion.mutualFriends) mutual")
                        .font(.system(size: 9, weight: .semibold))
                }
                .foregroundStyle(.blue)
            }

            if !suggestion.subjects.isEmpty {
                HStack(spacing: 4) {
                    ForEach(suggestion.subjects.prefix(2), id: \.self) { subject in
                        Text(subject)
                            .font(.system(size: 8, weight: .semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.08))
                            .foregroundStyle(.blue)
                            .clipShape(Capsule())
                    }
                }
            }

            Button(action: onAdd) {
                Text("Add Friend")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.orange)
                    .clipShape(.rect(cornerRadius: 10))
            }
        }
        .padding(12)
        .frame(width: 160)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

// MARK: - Mini Podium Slot

private struct MiniPodiumSlot: View {
    let friend: Friend
    let place: Int
    let height: CGFloat

    private var medalColor: Color {
        switch place {
        case 1: return .yellow
        case 2: return .gray
        default: return .orange.opacity(0.7)
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .top) {
                Text(friend.avatarEmoji)
                    .font(.system(size: 20))
                    .frame(width: 36, height: 36)
                    .background(.ultraThinMaterial)
                    .clipShape(Circle())

                if place == 1 {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.yellow)
                        .offset(y: -10)
                }
            }

            Text(friend.firstName)
                .font(.system(size: 9, weight: .bold))
                .lineLimit(1)

            Text("\(friend.weeklyMinutes / 60)h")
                .font(.system(size: 8, weight: .semibold).monospacedDigit())
                .foregroundStyle(medalColor)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Hero Stat Pill

private struct HeroStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    var pulse: Bool = false

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundStyle(color)
                    .scaleEffect(pulse ? 1.2 : 1.0)
                    .animation(pulse ? .easeInOut(duration: 1).repeatForever(autoreverses: true) : .default, value: pulse)
                Text(value)
                    .font(.subheadline.bold().monospacedDigit())
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 12))
    }
}

// MARK: - Studying Now Bubble

private struct StudyingNowBubble: View {
    let friend: Friend
    let onTap: () -> Void
    let onNudge: () -> Void
    @State private var showRing: Bool = false

    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .strokeBorder(
                            AngularGradient(
                                colors: [.green, .mint, .green],
                                center: .center
                            ),
                            lineWidth: 2.5
                        )
                        .frame(width: 58, height: 58)
                        .rotationEffect(.degrees(showRing ? 360 : 0))
                        .animation(.linear(duration: 4).repeatForever(autoreverses: false), value: showRing)

                    Text(friend.avatarEmoji)
                        .font(.system(size: 26))
                        .frame(width: 48, height: 48)
                        .background(Color.green.opacity(0.1))
                        .clipShape(Circle())
                }

                VStack(spacing: 2) {
                    Text(friend.firstName)
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(friend.mood.emoji)
                        .font(.system(size: 10))
                }

                if let subject = friend.currentSubject {
                    Text(subject)
                        .font(.system(size: 9))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                }
            }
            .frame(width: 72)
        }
        .buttonStyle(.plain)
        .onAppear { showRing = true }
    }
}

// MARK: - Online Friend Bubble

private struct OnlineFriendBubble: View {
    let friend: Friend
    let isNudged: Bool
    let onNudge: () -> Void
    let onTap: () -> Void

    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 8) {
                ZStack(alignment: .bottomTrailing) {
                    Text(friend.avatarEmoji)
                        .font(.system(size: 28))
                        .frame(width: 52, height: 52)
                        .background(
                            friend.isStudying
                            ? Color.green.opacity(0.15)
                            : Color(.tertiarySystemFill)
                        )
                        .clipShape(Circle())

                    Circle()
                        .fill(.green)
                        .frame(width: 14, height: 14)
                        .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                }

                VStack(spacing: 2) {
                    Text(friend.firstName)
                        .font(.caption.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(friend.mood.emoji)
                        .font(.system(size: 10))
                }

                if friend.isStudying, let subject = friend.currentSubject {
                    Text(subject)
                        .font(.system(size: 9))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.12))
                        .clipShape(Capsule())
                } else {
                    Button {
                        onNudge()
                    } label: {
                        Text(isNudged ? "Nudged!" : "Nudge")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(isNudged ? .green : .orange)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isNudged ? Color.green.opacity(0.12) : Color.orange.opacity(0.12))
                            .clipShape(Capsule())
                    }
                    .sensoryFeedback(.impact(weight: .medium), trigger: isNudged)
                }
            }
            .frame(width: 72)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Enhanced Friend Row

private struct EnhancedFriendRow: View {
    let friend: Friend
    let viewModel: FriendsViewModel

    var body: some View {
        Button {
            viewModel.selectedFriend = friend
        } label: {
            HStack(spacing: 14) {
                ZStack(alignment: .bottomTrailing) {
                    Text(friend.avatarEmoji)
                        .font(.title2)
                        .frame(width: 48, height: 48)
                        .background(
                            friend.isStudying
                            ? Color.green.opacity(0.12)
                            : Color(.tertiarySystemFill)
                        )
                        .clipShape(Circle())

                    if friend.isOnline {
                        Circle()
                            .fill(.green)
                            .frame(width: 12, height: 12)
                            .overlay(Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 2))
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(friend.name)
                            .font(.subheadline.bold())
                            .foregroundStyle(.primary)

                        Text(friend.mood.emoji)
                            .font(.system(size: 11))

                        if friend.streakTier != .none {
                            HStack(spacing: 2) {
                                Image(systemName: friend.streakTier.icon)
                                    .font(.system(size: 9))
                                Text("\(friend.currentStreak)")
                                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                            }
                            .foregroundStyle(friend.streakTier.color)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(friend.streakTier.color.opacity(0.12))
                            .clipShape(Capsule())
                        }
                    }

                    HStack(spacing: 10) {
                        if !friend.bio.isEmpty {
                            Text(friend.bio)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        } else {
                            HStack(spacing: 3) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.blue)
                                Text(String(format: "%.0fh", friend.totalHours))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            if friend.mutualStreak > 0 {
                                HStack(spacing: 3) {
                                    Image(systemName: "person.2.fill")
                                        .font(.system(size: 9))
                                        .foregroundStyle(.purple)
                                    Text("\(friend.mutualStreak)d together")
                                        .font(.caption)
                                        .foregroundStyle(.purple)
                                }
                            }
                        }

                        if !friend.isOnline {
                            Text(friend.lastActiveText)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    if friend.todayMinutes > 0 {
                        GoalProgressBar(current: friend.todayMinutes, goal: friend.studyGoalMinutes)
                    }
                }

                Spacer(minLength: 0)

                VStack(alignment: .trailing, spacing: 6) {
                    WeeklySparkline(data: friend.weeklyBreakdown)
                        .frame(width: 44, height: 20)

                    if friend.todayMinutes > 0 {
                        Text("\(friend.todayMinutes)m")
                            .font(.system(size: 10, weight: .bold).monospacedDigit())
                            .foregroundStyle(.green)
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button {
                viewModel.startVoiceChat(with: friend)
            } label: {
                Label("Voice Call", systemImage: "phone.fill")
            }
            Button {
                viewModel.compareFriend(friend)
            } label: {
                Label("Compare Stats", systemImage: "chart.bar.fill")
            }
            if friend.isOnline {
                Button {
                    viewModel.nudgeFriend(friend)
                } label: {
                    Label("Nudge", systemImage: "hand.wave.fill")
                }
            }
            Button {
                viewModel.showCreateChallenge = true
            } label: {
                Label("Challenge", systemImage: "figure.run")
            }
            Divider()
            Button(role: .destructive) {
                viewModel.removeFriend(friend)
            } label: {
                Label("Remove", systemImage: "person.badge.minus")
            }
        }
    }
}

// MARK: - Goal Progress Bar

private struct GoalProgressBar: View {
    let current: Int
    let goal: Int

    private var progress: Double {
        guard goal > 0 else { return 0 }
        return min(Double(current) / Double(goal), 1.0)
    }

    var body: some View {
        HStack(spacing: 5) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(progress >= 1.0 ? Color.green.gradient : Color.blue.gradient)
                        .frame(width: geo.size.width * progress)
                }
            }
            .frame(height: 4)

            Text("\(Int(progress * 100))%")
                .font(.system(size: 8, weight: .bold).monospacedDigit())
                .foregroundStyle(progress >= 1.0 ? .green : .blue)
                .frame(width: 24, alignment: .trailing)
        }
    }
}

// MARK: - Weekly Sparkline

private struct WeeklySparkline: View {
    let data: [Int]

    var body: some View {
        let maxVal = CGFloat(max(data.max() ?? 1, 1))
        Canvas { context, size in
            guard data.count >= 2 else { return }
            let stepX = size.width / CGFloat(data.count - 1)
            var path = Path()
            for (index, value) in data.enumerated() {
                let x = CGFloat(index) * stepX
                let y = size.height - (CGFloat(value) / maxVal) * size.height
                if index == 0 {
                    path.move(to: CGPoint(x: x, y: y))
                } else {
                    path.addLine(to: CGPoint(x: x, y: y))
                }
            }
            context.stroke(path, with: .linearGradient(
                Gradient(colors: [.blue.opacity(0.4), .blue]),
                startPoint: .zero,
                endPoint: CGPoint(x: size.width, y: 0)
            ), lineWidth: 1.5)

            var fillPath = path
            fillPath.addLine(to: CGPoint(x: size.width, y: size.height))
            fillPath.addLine(to: CGPoint(x: 0, y: size.height))
            fillPath.closeSubpath()
            context.fill(fillPath, with: .linearGradient(
                Gradient(colors: [.blue.opacity(0.15), .blue.opacity(0.02)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))
        }
    }
}

// MARK: - Podium Column

private struct PodiumColumn: View {
    let friend: Friend
    let place: Int
    let barHeight: CGFloat
    let color: Color

    var body: some View {
        VStack(spacing: 8) {
            if place == 1 {
                Image(systemName: "crown.fill")
                    .font(.title3)
                    .foregroundStyle(.yellow)
            }

            Text(friend.avatarEmoji)
                .font(.system(size: place == 1 ? 36 : 28))
                .frame(width: place == 1 ? 64 : 52, height: place == 1 ? 64 : 52)
                .background(color.opacity(0.15))
                .clipShape(Circle())
                .overlay {
                    Circle()
                        .strokeBorder(color.opacity(0.4), lineWidth: 2)
                }

            Text(friend.firstName)
                .font(.caption.bold())
                .lineLimit(1)

            Text("\(friend.weeklyMinutes / 60)h \(friend.weeklyMinutes % 60)m")
                .font(.system(size: 10, weight: .semibold).monospacedDigit())
                .foregroundStyle(.secondary)

            RoundedRectangle(cornerRadius: 8)
                .fill(
                    LinearGradient(
                        colors: [color.opacity(0.5), color.opacity(0.25)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(height: barHeight)
                .overlay(alignment: .center) {
                    Text("#\(place)")
                        .font(.caption.weight(.black))
                        .foregroundStyle(color)
                }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Leaderboard Row

private struct LeaderboardRow: View {
    let friend: Friend
    let rank: Int
    let onTap: () -> Void

    private var rankColor: Color {
        switch rank {
        case 1: return .yellow
        case 2: return .gray
        case 3: return .orange
        default: return .secondary
        }
    }

    var body: some View {
        Button {
            onTap()
        } label: {
            HStack(spacing: 12) {
                Text("#\(rank)")
                    .font(.system(.subheadline, design: .rounded).bold().monospacedDigit())
                    .foregroundStyle(rank <= 3 ? rankColor : .secondary)
                    .frame(width: 32)

                Text(friend.avatarEmoji)
                    .font(.title3)
                    .frame(width: 40, height: 40)
                    .background(rank <= 3 ? rankColor.opacity(0.1) : Color(.tertiarySystemFill))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 3) {
                    Text(friend.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)

                    HStack(spacing: 8) {
                        if friend.streakTier != .none {
                            HStack(spacing: 2) {
                                Image(systemName: friend.streakTier.icon)
                                    .font(.system(size: 8))
                                Text(friend.streakTier.label)
                                    .font(.system(size: 9, weight: .semibold))
                            }
                            .foregroundStyle(friend.streakTier.color)
                        }

                        if friend.isOnline {
                            HStack(spacing: 3) {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 4, height: 4)
                                Text("Online")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text("\(friend.weeklyMinutes / 60)h \(friend.weeklyMinutes % 60)m")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.primary)
                    Text("this week")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }

                WeeklySparkline(data: friend.weeklyBreakdown)
                    .frame(width: 36, height: 18)
            }
            .padding(12)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Enhanced Live Session Card

private struct EnhancedLiveSessionCard: View {
    let session: LiveStudySession
    let onTap: () -> Void
    @State private var livePulse: Bool = false

    var body: some View {
        Button {
            onTap()
        } label: {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Text(session.hostEmoji)
                        .font(.title2)
                        .frame(width: 48, height: 48)
                        .background(
                            LinearGradient(
                                colors: [.green.opacity(0.2), .mint.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .clipShape(.rect(cornerRadius: 14))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(session.subject)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        Text("Hosted by \(session.hostName)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 6) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(.red)
                                .frame(width: 6, height: 6)
                                .scaleEffect(livePulse ? 1.4 : 1.0)
                                .opacity(livePulse ? 0.6 : 1.0)
                                .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: livePulse)
                            Text("LIVE")
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(.red)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.red.opacity(0.08))
                        .clipShape(Capsule())

                        Text("\(session.participants.count)/\(session.maxParticipants)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)

                Divider()
                    .padding(.horizontal, 16)

                HStack(spacing: 10) {
                    HStack(spacing: 0) {
                        ForEach(Array(session.participants.prefix(5).enumerated()), id: \.element.id) { index, participant in
                            Text(participant.avatarEmoji)
                                .font(.system(size: 14))
                                .frame(width: 26, height: 26)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())
                                .overlay { Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 1.5) }
                                .offset(x: CGFloat(-index * 8))
                        }
                        if session.participants.count > 5 {
                            Text("+\(session.participants.count - 5)")
                                .font(.system(size: 9).bold())
                                .foregroundStyle(.secondary)
                                .frame(width: 26, height: 26)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(Circle())
                                .offset(x: CGFloat(-5 * 8))
                        }
                    }

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 10))
                        Text("\(session.targetMinutes) min")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)

                    Text("\(Int(session.progress * 100))%")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.green)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color(.tertiarySystemFill))
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [.green.opacity(0.6), .green],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * session.progress)
                    }
                }
                .frame(height: 3)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .onAppear { livePulse = true }
    }
}

// MARK: - Friend Challenge Card

private struct FriendChallengeCard: View {
    let challenge: FriendChallenge
    @State private var animateProgress: Bool = false

    private var isYouWinning: Bool {
        if challenge.challengerName == "You" {
            return challenge.challengerMinutes >= challenge.opponentMinutes
        } else {
            return challenge.opponentMinutes >= challenge.challengerMinutes
        }
    }

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Text(challenge.title)
                    .font(.headline)
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "clock")
                        .font(.system(size: 10))
                    Text("\(challenge.daysRemaining)d left")
                        .font(.caption.bold())
                }
                .foregroundStyle(.secondary)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color(.tertiarySystemFill))
                .clipShape(Capsule())
            }

            HStack(spacing: 0) {
                VStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                            .frame(width: 56, height: 56)
                        Circle()
                            .trim(from: 0, to: animateProgress ? challenge.challengerProgress : 0)
                            .stroke(Color.blue, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .frame(width: 56, height: 56)
                            .rotationEffect(.degrees(-90))

                        Text(challenge.challengerEmoji)
                            .font(.system(size: 22))
                    }

                    Text(challenge.challengerName == "You" ? "You" : challenge.challengerName.components(separatedBy: " ").first ?? challenge.challengerName)
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text("\(challenge.challengerMinutes / 60)h \(challenge.challengerMinutes % 60)m")
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("VS")
                        .font(.caption.weight(.black))
                        .foregroundStyle(.orange)
                    Text("Goal: \(challenge.targetMinutes / 60)h")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 6) {
                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                            .frame(width: 56, height: 56)
                        Circle()
                            .trim(from: 0, to: animateProgress ? challenge.opponentProgress : 0)
                            .stroke(Color.purple, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .frame(width: 56, height: 56)
                            .rotationEffect(.degrees(-90))

                        Text(challenge.opponentEmoji)
                            .font(.system(size: 22))
                    }

                    Text(challenge.opponentName == "You" ? "You" : challenge.opponentName.components(separatedBy: " ").first ?? challenge.opponentName)
                        .font(.caption.bold())
                        .lineLimit(1)
                    Text("\(challenge.opponentMinutes / 60)h \(challenge.opponentMinutes % 60)m")
                        .font(.system(size: 10).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }

            HStack(spacing: 6) {
                Image(systemName: isYouWinning ? "arrow.up.right" : "arrow.down.right")
                    .font(.system(size: 10))
                    .foregroundStyle(isYouWinning ? .green : .red)
                Text(isYouWinning ? "You're in the lead!" : "You're behind — keep pushing!")
                    .font(.caption.bold())
                    .foregroundStyle(isYouWinning ? .green : .orange)
                Spacer()
                Text("\(Int(max(challenge.challengerProgress, challenge.opponentProgress) * 100))%")
                    .font(.system(size: 10, weight: .bold).monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .onAppear {
            withAnimation(.spring(duration: 0.8).delay(0.2)) {
                animateProgress = true
            }
        }
    }
}

// MARK: - Friend Profile Sheet

private struct FriendProfileSheet: View {
    let friend: Friend
    let viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var animateHeatmap: Bool = false
    @State private var showDirectChat: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    profileHeader
                    moodAndBio
                        .padding(.horizontal)
                    statsRow
                        .padding(.horizontal)

                    if !friend.achievements.isEmpty {
                        achievementsSection
                            .padding(.horizontal)
                    }

                    if friend.mutualStreak > 0 {
                        mutualStreakBanner
                            .padding(.horizontal)
                    }

                    if !friend.favoriteSubjects.isEmpty {
                        subjectsSection
                            .padding(.horizontal)
                    }

                    weeklyHeatmap
                        .padding(.horizontal)

                    studyCompatibility
                        .padding(.horizontal)

                    actionButtons
                        .padding(.horizontal)
                }
                .padding(.vertical, 20)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(friend.firstName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6).delay(0.3)) {
                    animateHeatmap = true
                }
            }
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange.opacity(0.15), .pink.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)

                    Text(friend.avatarEmoji)
                        .font(.system(size: 48))
                }

                if friend.isOnline {
                    Circle()
                        .fill(.green)
                        .frame(width: 22, height: 22)
                        .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 3))
                }
            }

            VStack(spacing: 6) {
                Text(friend.name)
                    .font(.title2.bold())

                HStack(spacing: 8) {
                    if friend.streakTier != .none {
                        HStack(spacing: 4) {
                            Image(systemName: friend.streakTier.icon)
                                .font(.caption)
                            Text(friend.streakTier.label)
                                .font(.caption.bold())
                            Text("· \(friend.currentStreak) day streak")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .foregroundStyle(friend.streakTier.color)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(friend.streakTier.color.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
            }

            HStack(spacing: 12) {
                if friend.isStudying, let subject = friend.currentSubject {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(.green)
                            .frame(width: 6, height: 6)
                        Text("Studying \(subject)")
                            .font(.subheadline)
                            .foregroundStyle(.green)
                    }
                } else if friend.isOnline {
                    Text("Online")
                        .font(.subheadline)
                        .foregroundStyle(.green)
                } else {
                    Text("Last active \(friend.lastActiveText)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Text("·")
                    .foregroundStyle(.tertiary)

                HStack(spacing: 3) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 10))
                    Text("Friends for \(friend.friendSinceText)")
                        .font(.caption)
                }
                .foregroundStyle(.secondary)
            }
        }
    }

    private var moodAndBio: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Text(friend.mood.emoji)
                    .font(.body)
                Text(friend.mood.label)
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.orange.opacity(0.08))
            .clipShape(Capsule())

            if !friend.bio.isEmpty {
                Text(friend.bio)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            ProfileStat(value: "\(friend.currentStreak)", label: "Streak", icon: "flame.fill", color: .orange)
            Divider().frame(height: 32)
            ProfileStat(value: String(format: "%.0f", friend.totalHours), label: "Hours", icon: "clock.fill", color: .blue)
            Divider().frame(height: 32)
            ProfileStat(value: "\(friend.longestStreak)", label: "Best Streak", icon: "crown.fill", color: .yellow)
            Divider().frame(height: 32)
            ProfileStat(value: "\(Int(friend.goalProgress * 100))%", label: "Goal", icon: "target", color: .green)
        }
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var achievementsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "medal.fill")
                    .foregroundStyle(.yellow)
                Text("Achievements")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(friend.achievements.count)")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(friend.achievements, id: \.self) { achievement in
                        VStack(spacing: 6) {
                            ZStack {
                                Circle()
                                    .fill(achievement.color.opacity(0.12))
                                    .frame(width: 44, height: 44)
                                Image(systemName: achievement.icon)
                                    .font(.system(size: 18))
                                    .foregroundStyle(achievement.color)
                            }
                            Text(achievement.label)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var subjectsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "book.fill")
                    .foregroundStyle(.blue)
                Text("Favorite Subjects")
                    .font(.subheadline.bold())
            }

            HStack(spacing: 8) {
                ForEach(friend.favoriteSubjects, id: \.self) { subject in
                    Text(subject)
                        .font(.caption.bold())
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.blue.opacity(0.08))
                        .foregroundStyle(.blue)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var mutualStreakBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.2.fill")
                .font(.body)
                .foregroundStyle(.purple)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(friend.mutualStreak)-day mutual streak")
                    .font(.subheadline.bold())
                Text("You've both studied every day for \(friend.mutualStreak) days!")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "flame.fill")
                .font(.title2)
                .foregroundStyle(.purple.opacity(0.5))
        }
        .padding(14)
        .background(Color.purple.opacity(0.06))
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var weeklyHeatmap: some View {
        let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let maxVal = CGFloat(max(friend.weeklyBreakdown.max() ?? 1, 1))

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "chart.bar.fill")
                    .foregroundStyle(.blue)
                Text("Weekly Activity")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(friend.weeklyMinutes / 60)h \(friend.weeklyMinutes % 60)m total")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let value = i < friend.weeklyBreakdown.count ? friend.weeklyBreakdown[i] : 0
                    let normalizedHeight = maxVal > 0 ? CGFloat(value) / maxVal : 0

                    VStack(spacing: 4) {
                        Text("\(value)m")
                            .font(.system(size: 8, weight: .semibold).monospacedDigit())
                            .foregroundStyle(.secondary)

                        RoundedRectangle(cornerRadius: 4)
                            .fill(
                                LinearGradient(
                                    colors: [.blue.opacity(0.7), .blue.opacity(0.4)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: animateHeatmap ? max(6, 60 * normalizedHeight) : 4)
                            .animation(.spring(duration: 0.5).delay(Double(i) * 0.05), value: animateHeatmap)

                        Text(days[i])
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 90)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var studyCompatibility: some View {
        let score = min(100, Int(Double(friend.mutualStreak * 10 + friend.todayMinutes + friend.currentStreak * 2).squareRoot() * 8))
        let level: String
        let color: Color
        if score >= 80 {
            level = "Study Soulmates"
            color = .green
        } else if score >= 50 {
            level = "Great Partners"
            color = .blue
        } else if score >= 25 {
            level = "Getting Started"
            color = .orange
        } else {
            level = "New Friends"
            color = .secondary
        }

        return VStack(spacing: 10) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundStyle(color)
                Text("Study Compatibility")
                    .font(.subheadline.bold())
                Spacer()
                Text(level)
                    .font(.caption.bold())
                    .foregroundStyle(color)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(color.gradient)
                        .frame(width: geo.size.width * Double(score) / 100.0)
                }
            }
            .frame(height: 8)

            HStack {
                Text("\(score)%")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(color)
                Spacer()
                Text("Based on mutual streaks & study overlap")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    showDirectChat = true
                } label: {
                    Label("Message", systemImage: "bubble.left.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.indigo)
                        .clipShape(.rect(cornerRadius: 14))
                }

                Button {
                    viewModel.startVoiceChat(with: friend)
                    dismiss()
                } label: {
                    Label("Call", systemImage: "phone.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.green)
                        .clipShape(.rect(cornerRadius: 14))
                }
            }

            Button {
                viewModel.compareFriend(friend)
                dismiss()
            } label: {
                Label("Compare Stats", systemImage: "chart.bar.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.blue)
                    .clipShape(.rect(cornerRadius: 14))
            }

            if friend.isOnline {
                Button {
                    viewModel.nudgeFriend(friend)
                } label: {
                    Label(viewModel.nudgedFriendId == friend.id ? "Nudged!" : "Nudge to Study", systemImage: "hand.wave.fill")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(viewModel.nudgedFriendId == friend.id ? Color.green : Color.orange)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.nudgedFriendId)
            }

            Button {
                dismiss()
                Task {
                    try? await Task.sleep(for: .seconds(0.3))
                    viewModel.showCreateChallenge = true
                }
            } label: {
                Label("Challenge", systemImage: "figure.run")
                    .font(.headline)
                    .foregroundStyle(.orange)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(.rect(cornerRadius: 14))
            }

            Button(role: .destructive) {
                viewModel.removeFriend(friend)
                dismiss()
            } label: {
                Label("Remove Friend", systemImage: "person.badge.minus")
                    .font(.subheadline)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
        .sheet(isPresented: $showDirectChat) {
            DirectChatView(
                recipientName: friend.name,
                recipientEmoji: friend.avatarEmoji,
                accentColor: .orange,
                isOnline: friend.isOnline,
                isStudying: friend.isStudying,
                currentSubject: friend.currentSubject
            )
            .presentationDetents([.large])
        }
    }
}

private struct ProfileStat: View {
    let value: String
    let label: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
            Text(value)
                .font(.headline.bold().monospacedDigit())
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Friend Comparison Sheet

private struct FriendComparisonSheet: View {
    let friend: Friend
    let viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var animateBars: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    HStack(spacing: 24) {
                        VStack(spacing: 8) {
                            Text("🎓")
                                .font(.system(size: 36))
                                .frame(width: 64, height: 64)
                                .background(Color.blue.opacity(0.1))
                                .clipShape(Circle())
                            Text("You")
                                .font(.subheadline.bold())
                        }

                        VStack(spacing: 4) {
                            Text("VS")
                                .font(.caption.weight(.black))
                                .foregroundStyle(.orange)
                            Image(systemName: "bolt.fill")
                                .font(.title3)
                                .foregroundStyle(.orange.opacity(0.5))
                        }

                        VStack(spacing: 8) {
                            Text(friend.avatarEmoji)
                                .font(.system(size: 36))
                                .frame(width: 64, height: 64)
                                .background(Color.orange.opacity(0.1))
                                .clipShape(Circle())
                            Text(friend.firstName)
                                .font(.subheadline.bold())
                        }
                    }
                    .padding(.top, 8)

                    VStack(spacing: 12) {
                        ComparisonBar(label: "Current Streak", yourValue: 7, theirValue: friend.currentStreak, unit: "days", animate: animateBars)
                        ComparisonBar(label: "Total Hours", yourValue: 85, theirValue: Int(friend.totalHours), unit: "hrs", animate: animateBars)
                        ComparisonBar(label: "This Week", yourValue: 320, theirValue: friend.weeklyMinutes, unit: "min", animate: animateBars)
                        ComparisonBar(label: "Today", yourValue: 45, theirValue: friend.todayMinutes, unit: "min", animate: animateBars)
                        ComparisonBar(label: "Longest Streak", yourValue: 14, theirValue: friend.longestStreak, unit: "days", animate: animateBars)
                        ComparisonBar(label: "Daily Goal", yourValue: 120, theirValue: friend.studyGoalMinutes, unit: "min", animate: animateBars)
                    }
                    .padding(.horizontal)

                    if !friend.favoriteSubjects.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Shared Interests")
                                .font(.headline)

                            let mySubjects = ["Math", "Physics", "CS"]
                            let shared = friend.favoriteSubjects.filter { mySubjects.contains($0) }
                            let unique = friend.favoriteSubjects.filter { !mySubjects.contains($0) }

                            if !shared.isEmpty {
                                HStack(spacing: 6) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                    ForEach(shared, id: \.self) { s in
                                        Text(s)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.green.opacity(0.1))
                                            .foregroundStyle(.green)
                                            .clipShape(Capsule())
                                    }
                                }
                            }

                            if !unique.isEmpty {
                                HStack(spacing: 6) {
                                    Image(systemName: "sparkle")
                                        .font(.caption)
                                        .foregroundStyle(.blue)
                                    ForEach(unique, id: \.self) { s in
                                        Text(s)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.blue.opacity(0.08))
                                            .foregroundStyle(.blue)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    Button {
                        dismiss()
                        Task {
                            try? await Task.sleep(for: .seconds(0.3))
                            viewModel.showCreateChallenge = true
                        }
                    } label: {
                        Label("Challenge \(friend.firstName)", systemImage: "figure.run")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.orange)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 16)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Compare")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6).delay(0.2)) {
                    animateBars = true
                }
            }
        }
    }
}

private struct ComparisonBar: View {
    let label: String
    let yourValue: Int
    let theirValue: Int
    let unit: String
    let animate: Bool

    private var maxVal: Int { max(max(yourValue, theirValue), 1) }
    private var youWinning: Bool { yourValue >= theirValue }

    var body: some View {
        VStack(spacing: 6) {
            HStack {
                Text("\(yourValue) \(unit)")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(youWinning ? .blue : .secondary)
                    .frame(width: 70, alignment: .trailing)

                Spacer()

                Text(label)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Text("\(theirValue) \(unit)")
                    .font(.caption.bold().monospacedDigit())
                    .foregroundStyle(!youWinning ? .orange : .secondary)
                    .frame(width: 70, alignment: .leading)
            }

            GeometryReader { geo in
                let half = geo.size.width / 2
                HStack(spacing: 2) {
                    HStack {
                        Spacer(minLength: 0)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Color.blue.gradient)
                            .frame(width: animate ? half * CGFloat(yourValue) / CGFloat(maxVal) : 0)
                    }

                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.orange.gradient)
                        .frame(width: animate ? half * CGFloat(theirValue) / CGFloat(maxVal) : 0)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .frame(height: 8)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

// MARK: - Add Friend Sheet

private struct AddFriendSheet: View {
    @Bindable var viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showContactsPicker: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "person.badge.plus")
                        .font(.system(size: 44))
                        .foregroundStyle(.orange)
                    Text("Add a Friend")
                        .font(.title3.bold())
                    Text("Enter a code or import from contacts")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 12) {
                    TextField("Friend Code", text: $viewModel.addFriendCode)
                        .font(.system(.title3, design: .monospaced))
                        .textInputAutocapitalization(.characters)
                        .multilineTextAlignment(.center)
                        .padding(14)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 12))

                    if let error = viewModel.addFriendError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Button {
                    viewModel.addFriend(code: viewModel.addFriendCode)
                    if viewModel.addFriendError == nil {
                        dismiss()
                    }
                } label: {
                    Text("Add Friend")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(viewModel.addFriendCode.trimmingCharacters(in: .whitespaces).isEmpty ? Color.gray : Color.orange)
                        .clipShape(.rect(cornerRadius: 14))
                }
                .disabled(viewModel.addFriendCode.trimmingCharacters(in: .whitespaces).isEmpty)

                HStack {
                    Rectangle()
                        .fill(Color(.separator))
                        .frame(height: 1)
                    Text("or")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    Rectangle()
                        .fill(Color(.separator))
                        .frame(height: 1)
                }

                Button {
                    showContactsPicker = true
                } label: {
                    Label("Import from Contacts", systemImage: "person.crop.circle.badge.plus")
                        .font(.headline)
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }

                VStack(spacing: 8) {
                    Text("Your Code")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(viewModel.myFriendCode)
                        .font(.system(.headline, design: .monospaced))
                        .foregroundStyle(.orange)
                }

                Spacer()
            }
            .padding(24)
            .navigationTitle("Add Friend")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .sheet(isPresented: $showContactsPicker) {
                ContactsPickerView { contacts in
                    viewModel.importFromContacts(contacts)
                    dismiss()
                }
            }
        }
    }
}

// MARK: - Create Live Session Sheet

private struct CreateLiveSessionSheet: View {
    @Bindable var viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var subject: String = ""
    @State private var targetMinutes: Int = 60
    @State private var selectedFocus: FocusStyle = .freeStudy

    private let minuteOptions = [15, 25, 30, 45, 60, 90, 120]

    enum FocusStyle: String, CaseIterable {
        case pomodoro = "Pomodoro"
        case deepWork = "Deep Work"
        case freeStudy = "Free Study"

        var icon: String {
            switch self {
            case .pomodoro: return "timer"
            case .deepWork: return "brain.fill"
            case .freeStudy: return "book.fill"
            }
        }

        var description: String {
            switch self {
            case .pomodoro: return "25/5 min intervals"
            case .deepWork: return "90 min deep focus"
            case .freeStudy: return "Study at your pace"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.green.opacity(0.08))
                                .frame(width: 80, height: 80)
                            Image(systemName: "play.circle.fill")
                                .font(.system(size: 44))
                                .foregroundStyle(.green)
                        }
                        Text("Start Live Session")
                            .font(.title3.bold())
                        Text("Study together with friends in real time")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Subject")
                            .font(.subheadline.bold())
                        TextField("What are you studying?", text: $subject)
                            .padding(14)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 12))
                    }
                    .padding(.horizontal)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Focus Mode")
                            .font(.subheadline.bold())
                            .padding(.horizontal)

                        HStack(spacing: 8) {
                            ForEach(FocusStyle.allCases, id: \.self) { style in
                                Button {
                                    selectedFocus = style
                                } label: {
                                    VStack(spacing: 6) {
                                        Image(systemName: style.icon)
                                            .font(.title3)
                                            .frame(height: 24)
                                        Text(style.rawValue)
                                            .font(.caption.bold())
                                        Text(style.description)
                                            .font(.system(size: 9))
                                            .foregroundStyle(.secondary)
                                    }
                                    .foregroundStyle(selectedFocus == style ? .white : .primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(selectedFocus == style ? Color.green : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 14))
                                }
                            }
                        }
                        .padding(.horizontal)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Session Length")
                            .font(.subheadline.bold())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(minuteOptions, id: \.self) { mins in
                                    Button {
                                        targetMinutes = mins
                                    } label: {
                                        Text("\(mins) min")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(targetMinutes == mins ? .white : .secondary)
                                            .padding(.horizontal, 16)
                                            .padding(.vertical, 10)
                                            .background(targetMinutes == mins ? Color.green : Color(.tertiarySystemFill))
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .contentMargins(.horizontal, 0)
                    }
                    .padding(.horizontal)

                    Button {
                        viewModel.createLiveSession(
                            subject: subject.isEmpty ? "Study Session" : subject,
                            targetMinutes: targetMinutes
                        )
                        dismiss()
                    } label: {
                        Label("Start Session", systemImage: "play.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.green)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("New Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Create Friend Challenge Sheet

private struct CreateFriendChallengeSheet: View {
    @Bindable var viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedFriend: Friend?
    @State private var title: String = ""
    @State private var targetHours: Int = 5
    @State private var durationDays: Int = 7

    private let challengeTitles = ["Study Sprint", "Weekend Warrior", "Focus Champion", "Hour Crusher", "Deep Work Duel"]
    private let hourOptions = [2, 3, 5, 8, 10, 15]
    private let dayOptions = [3, 5, 7, 14]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 8) {
                        Image(systemName: "figure.run")
                            .font(.system(size: 44))
                            .foregroundStyle(.orange)
                        Text("Challenge a Friend")
                            .font(.title3.bold())
                        Text("See who can study more!")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.top, 8)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Choose Opponent")
                            .font(.subheadline.bold())
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 10) {
                                ForEach(viewModel.friends) { friend in
                                    Button {
                                        selectedFriend = friend
                                    } label: {
                                        VStack(spacing: 6) {
                                            Text(friend.avatarEmoji)
                                                .font(.title2)
                                                .frame(width: 44, height: 44)
                                                .background(selectedFriend?.id == friend.id ? Color.orange.opacity(0.15) : Color(.tertiarySystemFill))
                                                .clipShape(Circle())
                                                .overlay {
                                                    if selectedFriend?.id == friend.id {
                                                        Circle().strokeBorder(Color.orange, lineWidth: 2)
                                                    }
                                                }
                                            Text(friend.firstName)
                                                .font(.caption)
                                                .foregroundStyle(selectedFriend?.id == friend.id ? .orange : .secondary)
                                                .lineLimit(1)
                                        }
                                        .frame(width: 60)
                                    }
                                }
                            }
                        }
                        .contentMargins(.horizontal, 0)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Challenge Name")
                            .font(.subheadline.bold())
                        TextField("Give it a name", text: $title)
                            .padding(14)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 12))

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(challengeTitles, id: \.self) { t in
                                    Button {
                                        title = t
                                    } label: {
                                        Text(t)
                                            .font(.caption)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(title == t ? Color.orange.opacity(0.15) : Color(.tertiarySystemFill))
                                            .foregroundStyle(title == t ? .orange : .secondary)
                                            .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .contentMargins(.horizontal, 0)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Study Goal")
                            .font(.subheadline.bold())
                        HStack(spacing: 8) {
                            ForEach(hourOptions, id: \.self) { h in
                                Button {
                                    targetHours = h
                                } label: {
                                    Text("\(h)h")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(targetHours == h ? .white : .secondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(targetHours == h ? Color.orange : Color(.tertiarySystemFill))
                                        .clipShape(.rect(cornerRadius: 10))
                                }
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Duration")
                            .font(.subheadline.bold())
                        HStack(spacing: 8) {
                            ForEach(dayOptions, id: \.self) { d in
                                Button {
                                    durationDays = d
                                } label: {
                                    Text("\(d) days")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(durationDays == d ? .white : .secondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(durationDays == d ? Color.orange : Color(.tertiarySystemFill))
                                        .clipShape(.rect(cornerRadius: 10))
                                }
                            }
                        }
                    }

                    Button {
                        guard let opponent = selectedFriend else { return }
                        let challengeTitle = title.isEmpty ? "Study Challenge" : title
                        viewModel.createChallenge(opponent: opponent, title: challengeTitle, targetHours: targetHours, durationDays: durationDays)
                        dismiss()
                    } label: {
                        Label("Send Challenge", systemImage: "paperplane.fill")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(selectedFriend != nil ? Color.orange : Color(.tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .disabled(selectedFriend == nil)
                }
                .padding(24)
            }
            .navigationTitle("New Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
