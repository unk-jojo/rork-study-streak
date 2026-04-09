import SwiftUI

struct AccountabilityPartnerView: View {
    @State private var viewModel = AccountabilityPartnerViewModel()
    @State private var selectedTab: PartnerTab = .partners
    @State private var animateHeader: Bool = false
    @State private var showLeaderboard: Bool = false
    @State private var showScheduleSession: Bool = false

    enum PartnerTab: String, CaseIterable {
        case partners = "Partners"
        case sessions = "Sessions"
        case challenges = "Challenges"
        case pacts = "Pacts"
        case activity = "Activity"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    heroHeader
                    liveStudyBanner
                        .padding(.top, 8)
                    quickStatsRow
                        .padding(.top, 14)
                    leaderboardPreview
                        .padding(.top, 16)
                    tabPicker
                        .padding(.top, 20)
                    tabContent
                        .padding(.top, 12)
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Study Partners")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            viewModel.showPairSheet = true
                        } label: {
                            Label("Add Partner", systemImage: "person.badge.plus")
                        }
                        Button {
                            showScheduleSession = true
                        } label: {
                            Label("Schedule Session", systemImage: "calendar.badge.plus")
                        }
                        Button {
                            viewModel.showCreatePact = true
                        } label: {
                            Label("New Study Pact", systemImage: "handshake.fill")
                        }
                        Button {
                            viewModel.showCreateChallenge = true
                        } label: {
                            Label("New Challenge", systemImage: "figure.run")
                        }
                        Button {
                            viewModel.showShareContent = true
                        } label: {
                            Label("Share Content", systemImage: "square.and.arrow.up")
                        }
                        if viewModel.unreadReminders > 0 {
                            Divider()
                            Button {
                                viewModel.markAllRemindersRead()
                            } label: {
                                Label("Mark All Read", systemImage: "checkmark.circle")
                            }
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.unreadReminders > 0 {
                        Button {
                            viewModel.showReminderSheet = true
                        } label: {
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "bell.fill")
                                    .foregroundStyle(.orange)
                                    .symbolEffect(.bounce, value: viewModel.unreadReminders)
                                Text("\(viewModel.unreadReminders)")
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .frame(width: 16, height: 16)
                                    .background(.red)
                                    .clipShape(Circle())
                                    .offset(x: 6, y: -6)
                            }
                        }
                    }
                }
            }
            .sheet(isPresented: $viewModel.showPairSheet) {
                PairPartnerSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $viewModel.showReminderSheet) {
                RemindersSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $viewModel.showCreatePact) {
                CreatePactSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $viewModel.showCreateChallenge) {
                CreateChallengeSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $viewModel.selectedPartner) { partner in
                PartnerDetailSheet(partner: partner, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showLeaderboard) {
                LeaderboardSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $viewModel.quickMessagePartner) { partner in
                QuickMessageSheet(partner: partner, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .popover(isPresented: $viewModel.showMoodPicker) {
                MoodPickerPopover(selectedMood: $viewModel.myMood)
                    .presentationCompactAdaptation(.popover)
            }
            .sheet(isPresented: $viewModel.showVoiceChat) {
                if let partner = viewModel.voiceChatPartner {
                    VoiceChatView(
                        title: "Call with \(partner.firstName)",
                        accentColor: .orange,
                        participantNames: [(name: partner.name, emoji: partner.avatarEmoji)]
                    )
                    .presentationDetents([.large])
                }
            }
            .sheet(isPresented: $viewModel.showShareContent) {
                ShareContentSheet(
                    contextName: "Study Partners",
                    accentColor: .orange,
                    sharedHomework: viewModel.sharedHomework,
                    sharedClasses: viewModel.sharedClasses,
                    onShareHomework: { viewModel.shareHomework($0) },
                    onShareClass: { viewModel.shareClass($0) }
                )
                .presentationDetents([.large])
            }
            .sheet(isPresented: $showScheduleSession) {
                ScheduleSessionSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .onAppear {
                withAnimation(.spring(duration: 0.8).delay(0.1)) {
                    animateHeader = true
                }
            }
        }
    }

    private var heroHeader: some View {
        VStack(spacing: 0) {
            HStack(spacing: 16) {
                Button {
                    viewModel.showMoodPicker.toggle()
                } label: {
                    ZStack(alignment: .bottomTrailing) {
                        ZStack {
                            Circle()
                                .fill(
                                    AngularGradient(
                                        colors: [.orange, .red, .pink, .purple, .orange],
                                        center: .center
                                    )
                                )
                                .frame(width: 60, height: 60)

                            Circle()
                                .fill(Color(.secondarySystemGroupedBackground))
                                .frame(width: 52, height: 52)

                            Text(viewModel.myMood.emoji)
                                .font(.system(size: 26))
                        }

                        ZStack {
                            Circle()
                                .fill(Color(.secondarySystemGroupedBackground))
                                .frame(width: 22, height: 22)
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 16))
                                .foregroundStyle(.orange)
                        }
                        .offset(x: 2, y: 2)
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .symbolEffect(.bounce, value: animateHeader)
                        Text("\(viewModel.myCurrentStreak)-day streak")
                            .font(.title3.bold())
                    }

                    HStack(spacing: 8) {
                        HStack(spacing: 3) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 9))
                                .foregroundStyle(.blue)
                            Text("\(viewModel.myTodayMinutes)m today")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                        Text("·")
                            .foregroundStyle(.quaternary)
                        Text(viewModel.myMood.label)
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(spacing: 2) {
                    Text("\(viewModel.partners.count)")
                        .font(.system(.title, design: .rounded, weight: .bold))
                        .foregroundStyle(.orange)
                    Text("Partners")
                        .font(.system(size: 10).weight(.medium))
                        .foregroundStyle(.secondary)
                }

                if viewModel.myStreakFreezes > 0 {
                    VStack(spacing: 2) {
                        Text("🧊")
                            .font(.system(size: 18))
                        Text("\(viewModel.myStreakFreezes)")
                            .font(.system(size: 10, design: .rounded).bold())
                            .foregroundStyle(.cyan)
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            weeklyInsightStrip
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var weeklyInsightStrip: some View {
        let insight = viewModel.weeklyInsight
        return HStack(spacing: 10) {
            Image(systemName: insight.trend.icon)
                .font(.caption.bold())
                .foregroundStyle(insight.trend.color)
                .frame(width: 24, height: 24)
                .background(insight.trend.color.opacity(0.12))
                .clipShape(Circle())

            Text(insight.trend.label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(insight.trend.color)

            Spacer()

            HStack(spacing: 10) {
                HStack(spacing: 3) {
                    Circle().fill(.orange).frame(width: 5, height: 5)
                    Text("\(insight.myMinutes / 60)h \(insight.myMinutes % 60)m")
                        .font(.system(size: 11, design: .rounded).weight(.semibold).monospacedDigit())
                }
                HStack(spacing: 3) {
                    Circle().fill(.blue).frame(width: 5, height: 5)
                    Text("\(insight.avgPartnerMinutes / 60)h \(insight.avgPartnerMinutes % 60)m")
                        .font(.system(size: 11, design: .rounded).weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(insight.trend.color.opacity(0.04))
    }

    @ViewBuilder
    private var liveStudyBanner: some View {
        let studying = viewModel.studyingNowPartners
        if !studying.isEmpty {
            HStack(spacing: 12) {
                HStack(spacing: -8) {
                    ForEach(studying.prefix(3)) { partner in
                        Text(partner.avatarEmoji)
                            .font(.system(size: 16))
                            .frame(width: 30, height: 30)
                            .background(Color.green.opacity(0.15))
                            .clipShape(Circle())
                            .overlay {
                                Circle().strokeBorder(Color(.systemGroupedBackground), lineWidth: 2)
                            }
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(.green)
                            .frame(width: 6, height: 6)
                            .overlay {
                                Circle()
                                    .fill(.green.opacity(0.3))
                                    .frame(width: 14, height: 14)
                            }
                        Text("\(studying.count) studying now")
                            .font(.subheadline.weight(.semibold))
                    }
                    if let first = studying.first, let subject = first.currentSessionSubject {
                        Text("\(first.firstName) · \(subject)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Button {
                    if let partner = studying.first {
                        viewModel.selectedPartner = partner
                    }
                } label: {
                    Text("JOIN")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            LinearGradient(colors: [.green, .mint], startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(Capsule())
                }
                .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.selectedPartner?.id)
            }
            .padding(14)
            .background(
                LinearGradient(
                    colors: [.green.opacity(0.06), .mint.opacity(0.02)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
            .padding(.horizontal)
        }
    }

    private var quickStatsRow: some View {
        HStack(spacing: 0) {
            PartnerStatPill(icon: "clock.fill", value: String(format: "%.0fh", viewModel.totalPartnerHours), label: "Combined", tint: .blue)
            Divider().frame(height: 30)
            PartnerStatPill(icon: "handshake.fill", value: "\(viewModel.activePacts.count)", label: "Pacts", tint: .green)
            Divider().frame(height: 30)
            PartnerStatPill(icon: "figure.run", value: "\(viewModel.activeChallenges.count)", label: "Challenges", tint: .purple)
            Divider().frame(height: 30)
            PartnerStatPill(icon: "heart.fill", value: "\(viewModel.avgCompatibility)%", label: "Match", tint: .pink)
        }
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .padding(.horizontal)
    }

    private var leaderboardPreview: some View {
        let entries = viewModel.leaderboard(for: viewModel.selectedLeaderboardMetric)
        return VStack(spacing: 12) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "trophy.fill")
                        .foregroundStyle(.yellow)
                        .font(.subheadline)
                    Text("Leaderboard")
                        .font(.headline)
                }

                Spacer()

                Picker("", selection: $viewModel.selectedLeaderboardMetric) {
                    ForEach(AccountabilityPartnerViewModel.LeaderboardMetric.allCases, id: \.self) { metric in
                        Text(metric.rawValue).tag(metric)
                    }
                }
                .pickerStyle(.segmented)
                .frame(width: 200)

                Button {
                    showLeaderboard = true
                } label: {
                    Image(systemName: "chevron.right")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 4) {
                ForEach(Array(entries.prefix(3).enumerated()), id: \.element.id) { index, entry in
                    HStack(spacing: 10) {
                        Text(rankBadge(index))
                            .font(.system(size: 18))
                            .frame(width: 28)

                        Text(entry.emoji)
                            .font(.system(size: 18))
                            .frame(width: 36, height: 36)
                            .background(entry.isMe ? Color.orange.opacity(0.12) : Color(.tertiarySystemFill))
                            .clipShape(Circle())
                            .overlay {
                                if index == 0 {
                                    Circle().strokeBorder(.yellow.opacity(0.4), lineWidth: 1.5)
                                }
                            }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(entry.name)
                                .font(.subheadline.weight(entry.isMe ? .bold : .medium))
                                .foregroundStyle(entry.isMe ? .orange : .primary)
                            if index == 0 {
                                Text("Leading")
                                    .font(.system(size: 9).weight(.semibold))
                                    .foregroundStyle(.yellow)
                            }
                        }

                        Spacer()

                        Text(formattedValue(entry.value, metric: viewModel.selectedLeaderboardMetric))
                            .font(.system(.subheadline, design: .rounded, weight: .bold))
                            .foregroundStyle(index == 0 ? .orange : .primary)
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 10)
                    .background(entry.isMe ? Color.orange.opacity(0.05) : .clear)
                    .clipShape(.rect(cornerRadius: 10))
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .padding(.horizontal)
    }

    private func rankBadge(_ index: Int) -> String {
        switch index {
        case 0: return "\u{1F947}"
        case 1: return "\u{1F948}"
        case 2: return "\u{1F949}"
        default: return "\(index + 1)."
        }
    }

    private func formattedValue(_ value: Int, metric: AccountabilityPartnerViewModel.LeaderboardMetric) -> String {
        switch metric {
        case .streak: return "\(value)d"
        case .weekly: return "\(value / 60)h \(value % 60)m"
        case .today: return "\(value)m"
        }
    }

    private var tabPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(PartnerTab.allCases, id: \.self) { tab in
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
                            if let badge = tabBadge(for: tab) {
                                Text(badge)
                                    .font(.system(size: 9).bold())
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(selectedTab == tab ? .white.opacity(0.3) : badgeColor(for: tab))
                                    .clipShape(Capsule())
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
            .padding(.horizontal)
        }
        .contentMargins(.horizontal, 0)
    }

    private func tabIcon(for tab: PartnerTab) -> String {
        switch tab {
        case .partners: return "person.2.fill"
        case .sessions: return "calendar.badge.clock"
        case .challenges: return "figure.run"
        case .pacts: return "handshake.fill"
        case .activity: return "bell.fill"
        }
    }

    private func tabBadge(for tab: PartnerTab) -> String? {
        switch tab {
        case .activity where viewModel.unreadReminders > 0:
            return "\(viewModel.unreadReminders)"
        case .challenges where !viewModel.activeChallenges.isEmpty:
            return "\(viewModel.activeChallenges.count)"
        case .sessions where !viewModel.upcomingSessions.isEmpty:
            return "\(viewModel.upcomingSessions.count)"
        default:
            return nil
        }
    }

    private func badgeColor(for tab: PartnerTab) -> Color {
        switch tab {
        case .activity: return .red
        case .challenges: return .purple
        case .sessions: return .cyan
        default: return .orange
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch selectedTab {
        case .partners:
            partnersContent
        case .sessions:
            sessionsContent
        case .challenges:
            challengesContent
        case .pacts:
            pactsContent
        case .activity:
            activityContent
        }
    }

    private var partnersContent: some View {
        VStack(spacing: 12) {
            if viewModel.partners.isEmpty {
                emptyPartnersState
            } else {
                ForEach(viewModel.partners) { partner in
                    PartnerCardView(partner: partner, viewModel: viewModel)
                }
            }
        }
        .padding(.horizontal)
    }

    private var emptyPartnersState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 80, height: 80)
                Image(systemName: "person.2.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.orange.opacity(0.6))
            }
            Text("No Study Partners Yet")
                .font(.headline)
            Text("Pair up with friends to hold each other accountable and build streaks together")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Button {
                viewModel.showPairSheet = true
            } label: {
                Label("Add a Partner", systemImage: "person.badge.plus")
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
    }

    private var sessionsContent: some View {
        VStack(spacing: 16) {
            if !viewModel.upcomingSessions.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.caption)
                            .foregroundStyle(.cyan)
                        Text("Upcoming")
                            .font(.subheadline.weight(.semibold))
                    }
                    .padding(.leading, 4)

                    ForEach(viewModel.upcomingSessions) { session in
                        SessionTimelineCard(session: session, isUpcoming: true)
                    }
                }
            }

            if !viewModel.recentSessions.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Recent")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.leading, 4)

                    ForEach(viewModel.recentSessions.prefix(5)) { session in
                        SessionTimelineCard(session: session, isUpcoming: false)
                    }
                }
            }

            if viewModel.upcomingSessions.isEmpty && viewModel.recentSessions.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.cyan.opacity(0.08))
                            .frame(width: 80, height: 80)
                        Image(systemName: "calendar.badge.plus")
                            .font(.system(size: 32))
                            .foregroundStyle(.cyan.opacity(0.6))
                    }
                    Text("No Sessions Yet")
                        .font(.headline)
                    Text("Schedule study sessions with your partners to stay on track")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button {
                        showScheduleSession = true
                    } label: {
                        Label("Schedule Session", systemImage: "calendar.badge.plus")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.cyan)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                Button {
                    showScheduleSession = true
                } label: {
                    Label("Schedule New Session", systemImage: "plus.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.cyan.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                Text("Session Stats")
                    .font(.subheadline.weight(.semibold))
                    .padding(.leading, 4)

                HStack(spacing: 10) {
                    SessionStatBadge(icon: "person.2.fill", value: "\(viewModel.studySessions.filter(\.isCompleted).count)", label: "Completed", tint: .green)
                    SessionStatBadge(icon: "clock.fill", value: "\(viewModel.totalSessionMinutes / 60)h", label: "Total Time", tint: .blue)
                    SessionStatBadge(icon: "star.fill", value: "\(viewModel.upcomingSessions.count)", label: "Upcoming", tint: .cyan)
                }
            }
        }
        .padding(.horizontal)
    }

    private var challengesContent: some View {
        VStack(spacing: 12) {
            if viewModel.activeChallenges.isEmpty && viewModel.completedChallenges.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.purple.opacity(0.08))
                            .frame(width: 80, height: 80)
                        Image(systemName: "figure.run")
                            .font(.system(size: 32))
                            .foregroundStyle(.purple.opacity(0.6))
                    }
                    Text("No Challenges Yet")
                        .font(.headline)
                    Text("Challenge your partners to see who can study more, maintain longer streaks, or achieve higher focus scores")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button {
                        viewModel.showCreateChallenge = true
                    } label: {
                        Label("Start a Challenge", systemImage: "figure.run")
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.purple)
                            .clipShape(Capsule())
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                if !viewModel.activeChallenges.isEmpty {
                    ForEach(viewModel.activeChallenges) { challenge in
                        ChallengeCard(challenge: challenge, viewModel: viewModel)
                    }
                }

                if !viewModel.completedChallenges.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Completed")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.leading, 4)

                        ForEach(viewModel.completedChallenges) { challenge in
                            ChallengeCard(challenge: challenge, viewModel: viewModel)
                                .opacity(0.7)
                        }
                    }
                    .padding(.top, 8)
                }

                Button {
                    viewModel.showCreateChallenge = true
                } label: {
                    Label("New Challenge", systemImage: "plus.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.purple)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }
            }
        }
        .padding(.horizontal)
    }

    private var pactsContent: some View {
        VStack(spacing: 12) {
            if viewModel.activePacts.isEmpty {
                VStack(spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(Color.green.opacity(0.08))
                            .frame(width: 80, height: 80)
                        Image(systemName: "handshake.fill")
                            .font(.system(size: 32))
                            .foregroundStyle(.green.opacity(0.6))
                    }
                    Text("No Active Pacts")
                        .font(.headline)
                    Text("Create a study pact with a partner to commit to daily goals together")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Button {
                        viewModel.showCreatePact = true
                    } label: {
                        Label("Create a Pact", systemImage: "handshake.fill")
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
                ForEach(viewModel.activePacts) { pact in
                    StudyPactCard(pact: pact)
                }
            }

            if !viewModel.activePacts.isEmpty {
                Button {
                    viewModel.showCreatePact = true
                } label: {
                    Label("New Study Pact", systemImage: "plus.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.green)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.green.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }
            }
        }
        .padding(.horizontal)
    }

    private var activityContent: some View {
        VStack(spacing: 12) {
            if viewModel.reminders.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "bell.slash")
                        .font(.system(size: 40))
                        .foregroundStyle(.tertiary)
                    Text("No Activity Yet")
                        .font(.headline)
                    Text("Nudges, celebrations, and milestones will appear here")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(viewModel.reminders) { reminder in
                    ActivityRow(reminder: reminder) {
                        viewModel.markReminderRead(reminder)
                    }
                }
            }
        }
        .padding(.horizontal)
    }
}

// MARK: - Stat Pill

private struct PartnerStatPill: View {
    let icon: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 10))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.subheadline.bold().monospacedDigit())
            }
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Session Timeline Card

private struct SessionTimelineCard: View {
    let session: PartnerStudySession
    let isUpcoming: Bool

    var body: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(session.date, format: .dateTime.hour().minute())
                    .font(.system(size: 11, design: .rounded).weight(.semibold).monospacedDigit())
                Text(session.date, format: .dateTime.weekday(.abbreviated))
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 44)

            RoundedRectangle(cornerRadius: 2)
                .fill(isUpcoming ? session.type.color : Color(.tertiarySystemFill))
                .frame(width: 3, height: 44)

            Text(session.partnerEmoji)
                .font(.system(size: 18))
                .frame(width: 36, height: 36)
                .background(session.type.color.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(session.subject)
                        .font(.subheadline.weight(.semibold))
                    Text(session.type.rawValue)
                        .font(.system(size: 9).weight(.semibold))
                        .foregroundStyle(session.type.color)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(session.type.color.opacity(0.1))
                        .clipShape(Capsule())
                }
                HStack(spacing: 6) {
                    Text("with \(session.partnerName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("·")
                        .foregroundStyle(.quaternary)
                    Text(session.formattedDuration)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            if isUpcoming {
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            } else {
                Image(systemName: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Session Stat Badge

private struct SessionStatBadge: View {
    let icon: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(tint)
                .frame(width: 32, height: 32)
                .background(tint.opacity(0.12))
                .clipShape(Circle())
            Text(value)
                .font(.system(.headline, design: .rounded))
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Partner Card

private struct PartnerCardView: View {
    let partner: AccountabilityPartner
    let viewModel: AccountabilityPartnerViewModel

    private var isNudged: Bool {
        viewModel.nudgedPartnerId == partner.id
    }

    private var isEncouraged: Bool {
        viewModel.encouragedPartnerId == partner.id
    }

    var body: some View {
        Button {
            viewModel.selectedPartner = partner
        } label: {
            VStack(spacing: 0) {
                if partner.isStudyingNow {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(.green)
                            .frame(width: 6, height: 6)
                        Text("Studying \(partner.currentSessionSubject ?? "now")")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.green)
                        Spacer()
                        Text("LIVE")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(.green)
                            .clipShape(Capsule())
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.06))
                }

                VStack(spacing: 14) {
                    HStack(spacing: 14) {
                        ZStack(alignment: .bottomTrailing) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: statusGradient,
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 56, height: 56)

                                Text(partner.avatarEmoji)
                                    .font(.system(size: 28))
                            }

                            ZStack {
                                Circle()
                                    .fill(statusColor)
                                    .frame(width: 20, height: 20)
                                Image(systemName: partner.streakStatus.icon)
                                    .font(.system(size: 8).bold())
                                    .foregroundStyle(.white)
                            }
                            .overlay { Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: 2).frame(width: 20, height: 20) }
                        }

                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 6) {
                                Text(partner.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(partner.mood.emoji)
                                    .font(.caption)
                            }

                            HStack(spacing: 8) {
                                Label("\(partner.partnerStreak)d", systemImage: "flame.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)

                                Label("\(partner.weeklyMinutes / 60)h/wk", systemImage: "clock.fill")
                                    .font(.caption)
                                    .foregroundStyle(.blue)

                                if !partner.sharedSubjects.isEmpty {
                                    Text(partner.sharedSubjects.first ?? "")
                                        .font(.caption)
                                        .foregroundStyle(.purple)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.purple.opacity(0.1))
                                        .clipShape(Capsule())
                                }
                            }

                            if let msg = partner.lastMessagePreview {
                                Text(msg)
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                    .lineLimit(1)
                            }
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(partner.todayMinutes)m")
                                .font(.system(.subheadline, design: .rounded, weight: .bold))
                                .foregroundStyle(partner.todayMinutes > 0 ? Color.green : Color(.tertiaryLabel))
                            Text("today")
                                .font(.system(size: 9))
                                .foregroundStyle(.secondary)
                        }
                    }

                    HStack(spacing: 6) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color(.tertiarySystemFill))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [statusColor.opacity(0.6), statusColor],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: geo.size.width * partner.todayGoalProgress)
                            }
                        }
                        .frame(height: 5)

                        Text("\(Int(partner.todayGoalProgress * 100))%")
                            .font(.system(size: 9).bold().monospacedDigit())
                            .foregroundStyle(partner.todayGoalProgress >= 1.0 ? .green : .secondary)
                            .frame(width: 28, alignment: .trailing)
                    }

                    HStack(spacing: 8) {
                        WeekDotRow(history: partner.weeklyHistory, goalMinutes: partner.pactGoalMinutes)

                        Spacer()

                        HStack(spacing: 6) {
                            Button {
                                viewModel.startVoiceChat(with: partner)
                            } label: {
                                Image(systemName: "phone.fill")
                                    .font(.caption)
                                    .foregroundStyle(.green)
                                    .frame(width: 32, height: 32)
                                    .background(Color.green.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .sensoryFeedback(.impact(weight: .light), trigger: viewModel.showVoiceChat)

                            Button {
                                viewModel.quickMessagePartner = partner
                            } label: {
                                Image(systemName: "bubble.left.fill")
                                    .font(.caption)
                                    .foregroundStyle(.indigo)
                                    .frame(width: 32, height: 32)
                                    .background(Color.indigo.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .sensoryFeedback(.impact(weight: .light), trigger: viewModel.quickMessagePartner?.id)

                            Button {
                                viewModel.sendEncouragement(to: partner)
                            } label: {
                                Image(systemName: isEncouraged ? "heart.fill" : "hand.thumbsup.fill")
                                    .font(.caption)
                                    .foregroundStyle(isEncouraged ? .pink : .blue)
                                    .frame(width: 32, height: 32)
                                    .background(isEncouraged ? Color.pink.opacity(0.12) : Color.blue.opacity(0.1))
                                    .clipShape(Circle())
                            }
                            .sensoryFeedback(.impact(weight: .light), trigger: isEncouraged)

                            Button {
                                viewModel.nudgePartner(partner)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: isNudged ? "checkmark" : "hand.wave.fill")
                                        .font(.caption)
                                    Text(isNudged ? "Sent!" : "Nudge")
                                        .font(.caption.bold())
                                }
                                .foregroundStyle(isNudged ? .green : .orange)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(isNudged ? Color.green.opacity(0.12) : Color.orange.opacity(0.12))
                                .clipShape(Capsule())
                            }
                            .sensoryFeedback(.impact(weight: .medium), trigger: isNudged)
                        }
                    }
                }
                .padding(16)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button { viewModel.startVoiceChat(with: partner) } label: {
                Label("Voice Call", systemImage: "phone.fill")
            }
            Button { viewModel.nudgePartner(partner) } label: {
                Label("Nudge", systemImage: "hand.wave.fill")
            }
            Button { viewModel.sendEncouragement(to: partner) } label: {
                Label("Encourage", systemImage: "hand.thumbsup.fill")
            }
            Button { viewModel.quickMessagePartner = partner } label: {
                Label("Quick Message", systemImage: "bubble.left.fill")
            }
            Divider()
            Button(role: .destructive) {
                withAnimation(.spring(duration: 0.4)) {
                    viewModel.unpairPartner(partner)
                }
            } label: {
                Label("Unpair", systemImage: "person.badge.minus")
            }
        }
    }

    private var statusColor: Color {
        switch partner.streakStatus {
        case .onFire: return .orange
        case .growing: return .green
        case .started: return .mint
        case .cold: return .blue
        }
    }

    private var statusGradient: [Color] {
        switch partner.streakStatus {
        case .onFire: return [.orange.opacity(0.2), .red.opacity(0.15)]
        case .growing: return [.green.opacity(0.2), .mint.opacity(0.15)]
        case .started: return [.mint.opacity(0.2), .cyan.opacity(0.15)]
        case .cold: return [Color(.tertiarySystemFill), Color(.tertiarySystemFill)]
        }
    }
}

// MARK: - Week Dot Row

private struct WeekDotRow: View {
    let history: [Int]
    let goalMinutes: Int
    private let days = ["M", "T", "W", "T", "F", "S", "S"]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<min(7, history.count), id: \.self) { i in
                let met = history[i] >= goalMinutes
                VStack(spacing: 2) {
                    Circle()
                        .fill(met ? Color.green : Color(.tertiarySystemFill))
                        .frame(width: 8, height: 8)
                    Text(days[i])
                        .font(.system(size: 7))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }
}

// MARK: - Challenge Card

private struct ChallengeCard: View {
    let challenge: PartnerChallenge
    let viewModel: AccountabilityPartnerViewModel
    @State private var animateProgress: Bool = false

    var body: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.purple.opacity(0.2), .indigo.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 40, height: 40)
                    Image(systemName: challenge.type.icon)
                        .font(.body.bold())
                        .foregroundStyle(.purple)
                }

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(challenge.title)
                            .font(.headline)
                        if let winner = challenge.winner {
                            Text(winner == "You" ? "WON" : "LOST")
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(winner == "You" ? Color.green : Color.red)
                                .clipShape(Capsule())
                        }
                    }
                    HStack(spacing: 6) {
                        Text(challenge.type.rawValue)
                            .font(.caption)
                            .foregroundStyle(.purple)
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text("\(challenge.daysRemaining)d left")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(challenge.reward)
                    .font(.title2)
            }

            HStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("You")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)

                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: animateProgress ? challenge.myProgressRatio : 0)
                            .stroke(
                                LinearGradient(colors: [.orange, .red], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 52, height: 52)
                    .overlay {
                        Text("\(challenge.myProgress)")
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .monospacedDigit()
                    }

                    Text("\(challenge.myProgress)/\(challenge.targetValue) \(challenge.type.unit)")
                        .font(.system(size: 9).weight(.medium))
                        .foregroundStyle(.secondary)
                }

                VStack(spacing: 4) {
                    Text("VS")
                        .font(.system(size: 11, weight: .heavy).width(.condensed))
                        .foregroundStyle(.tertiary)

                    let myAhead = challenge.myProgress >= challenge.partnerProgress
                    Image(systemName: myAhead ? "chevron.left" : "chevron.right")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(myAhead ? .orange : .blue)
                }

                VStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Text(challenge.partnerEmoji)
                            .font(.system(size: 11))
                        Text(challenge.partnerName.components(separatedBy: " ").first ?? "")
                            .font(.caption2.bold())
                            .foregroundStyle(.secondary)
                    }

                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 5)
                        Circle()
                            .trim(from: 0, to: animateProgress ? challenge.partnerProgressRatio : 0)
                            .stroke(
                                LinearGradient(colors: [.blue, .cyan], startPoint: .topLeading, endPoint: .bottomTrailing),
                                style: StrokeStyle(lineWidth: 5, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 52, height: 52)
                    .overlay {
                        Text("\(challenge.partnerProgress)")
                            .font(.system(.caption, design: .rounded, weight: .bold))
                            .monospacedDigit()
                    }

                    Text("\(challenge.partnerProgress)/\(challenge.targetValue) \(challenge.type.unit)")
                        .font(.system(size: 9).weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)

            GeometryReader { geo in
                let total = max(1, challenge.myProgress + challenge.partnerProgress)
                let myWidth = geo.size.width * CGFloat(challenge.myProgress) / CGFloat(total)

                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(
                            LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: max(4, myWidth))

                    RoundedRectangle(cornerRadius: 3)
                        .fill(
                            LinearGradient(colors: [.blue.opacity(0.8), .cyan], startPoint: .leading, endPoint: .trailing)
                        )
                }
            }
            .frame(height: 6)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .onAppear {
            withAnimation(.spring(duration: 0.8).delay(0.2)) {
                animateProgress = true
            }
        }
        .contextMenu {
            if challenge.isActive {
                Button(role: .destructive) {
                    viewModel.forfeitChallenge(challenge)
                } label: {
                    Label("Forfeit Challenge", systemImage: "flag.fill")
                }
            }
        }
    }
}

// MARK: - Study Pact Card

private struct StudyPactCard: View {
    let pact: StudyPact

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.green.opacity(0.15), .mint.opacity(0.1)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 40, height: 40)
                    Image(systemName: "handshake.fill")
                        .font(.body.bold())
                        .foregroundStyle(.green)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("Pact with \(pact.partnerName)")
                        .font(.headline)
                    HStack(spacing: 6) {
                        Label("\(pact.dailyGoalMinutes)m daily", systemImage: "target")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("\u{00B7}")
                            .foregroundStyle(.tertiary)
                        Label("\(pact.daysRemaining)d left", systemImage: "calendar")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Text(pact.partnerEmoji)
                    .font(.title3)
            }

            HStack(spacing: 16) {
                VStack(spacing: 6) {
                    Text("You")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)

                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: pact.myProgress)
                            .stroke(Color.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 44, height: 44)
                    .overlay {
                        Text("\(pact.myCompletedDays.count)/\(pact.totalDays)")
                            .font(.system(size: 10).bold().monospacedDigit())
                    }
                }

                VStack(spacing: 4) {
                    HStack(spacing: 0) {
                        ForEach(0..<pact.totalDays, id: \.self) { day in
                            let myDone = day < pact.myCompletedDays.count
                            let partnerDone = day < pact.partnerCompletedDays.count
                            VStack(spacing: 2) {
                                Circle()
                                    .fill(myDone ? Color.orange : Color(.tertiarySystemFill))
                                    .frame(width: 6, height: 6)
                                Circle()
                                    .fill(partnerDone ? Color.green : Color(.tertiarySystemFill))
                                    .frame(width: 6, height: 6)
                            }
                            .frame(maxWidth: .infinity)
                        }
                    }

                    HStack {
                        HStack(spacing: 3) {
                            Circle().fill(.orange).frame(width: 5, height: 5)
                            Text("You")
                                .font(.system(size: 8))
                                .foregroundStyle(.secondary)
                        }
                        HStack(spacing: 3) {
                            Circle().fill(.green).frame(width: 5, height: 5)
                            Text(pact.partnerName.components(separatedBy: " ").first ?? pact.partnerName)
                                .font(.system(size: 8))
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                VStack(spacing: 6) {
                    Text(pact.partnerName.components(separatedBy: " ").first ?? "")
                        .font(.caption2.bold())
                        .foregroundStyle(.secondary)

                    ZStack {
                        Circle()
                            .stroke(Color(.tertiarySystemFill), lineWidth: 4)
                        Circle()
                            .trim(from: 0, to: pact.partnerProgress)
                            .stroke(Color.green, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                    }
                    .frame(width: 44, height: 44)
                    .overlay {
                        Text("\(pact.partnerCompletedDays.count)/\(pact.totalDays)")
                            .font(.system(size: 10).bold().monospacedDigit())
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

// MARK: - Activity Row

private struct ActivityRow: View {
    let reminder: PartnerReminder
    let onTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if !reminder.isRead {
                Circle()
                    .fill(.orange)
                    .frame(width: 8, height: 8)
            }

            ZStack {
                Text(reminder.fromEmoji)
                    .font(.title3)
                    .frame(width: 40, height: 40)
                    .background(typeColor.opacity(0.12))
                    .clipShape(Circle())

                Image(systemName: reminder.type.icon)
                    .font(.system(size: 8).bold())
                    .foregroundStyle(.white)
                    .frame(width: 16, height: 16)
                    .background(typeColor)
                    .clipShape(Circle())
                    .offset(x: 14, y: 14)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(reminder.fromPartnerName)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)

                    Text(reminder.sentDate, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
                Text(reminder.message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer()
        }
        .padding(12)
        .background(
            reminder.isRead
            ? Color(.secondarySystemGroupedBackground)
            : typeColor.opacity(0.04)
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .onAppear { onTap() }
    }

    private var typeColor: Color {
        switch reminder.type {
        case .nudge: return .orange
        case .celebration: return .green
        case .pactReminder: return .blue
        case .streakWarning: return .red
        case .milestone: return .yellow
        }
    }
}

// MARK: - Quick Message Sheet

private struct QuickMessageSheet: View {
    let partner: AccountabilityPartner
    let viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var customText: String = ""
    @FocusState private var isCustomFocused: Bool

    private let categories = ["Invite", "Celebrate", "Motivate", "Remind"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HStack(spacing: 12) {
                        Text(partner.avatarEmoji)
                            .font(.system(size: 28))
                            .frame(width: 48, height: 48)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(Circle())

                        VStack(alignment: .leading, spacing: 2) {
                            Text("Message \(partner.firstName)")
                                .font(.headline)
                            Text(partner.isStudyingNow ? "Studying now" : "Last active \(partner.lastActiveDate, style: .relative) ago")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()
                    }
                    .padding(.horizontal)

                    ForEach(categories, id: \.self) { category in
                        let templates = QuickMessageTemplate.allCases.filter { $0.category == category }
                        if !templates.isEmpty {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(category)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .padding(.horizontal)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(templates, id: \.rawValue) { template in
                                            Button {
                                                viewModel.sendQuickMessage(template, to: partner)
                                                dismiss()
                                            } label: {
                                                Text(template.rawValue)
                                                    .font(.subheadline)
                                                    .foregroundStyle(.primary)
                                                    .padding(.horizontal, 14)
                                                    .padding(.vertical, 10)
                                                    .background(Color(.tertiarySystemFill))
                                                    .clipShape(.rect(cornerRadius: 14))
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                                .contentMargins(.horizontal, 16)
                            }
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Custom Message")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            TextField("Type a message...", text: $customText)
                                .textFieldStyle(.plain)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .background(Color(.tertiarySystemFill))
                                .clipShape(.rect(cornerRadius: 14))
                                .focused($isCustomFocused)

                            Button {
                                viewModel.sendCustomMessage(customText, to: partner)
                                dismiss()
                            } label: {
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(!customText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .orange : Color(.quaternaryLabel))
                            }
                            .disabled(customText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.vertical, 12)
            }
            .navigationTitle("Quick Message")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Mood Picker

private struct MoodPickerPopover: View {
    @Binding var selectedMood: PartnerMood
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            Text("How are you feeling?")
                .font(.headline)
                .padding(.top, 8)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))], spacing: 10) {
                ForEach(PartnerMood.allCases, id: \.self) { mood in
                    Button {
                        selectedMood = mood
                        dismiss()
                    } label: {
                        VStack(spacing: 6) {
                            Text(mood.emoji)
                                .font(.system(size: 28))
                            Text(mood.label)
                                .font(.caption2.bold())
                                .foregroundStyle(selectedMood == mood ? .orange : .primary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(selectedMood == mood ? Color.orange.opacity(0.12) : Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(selectedMood == mood ? .orange : .clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding()
        .frame(width: 280)
    }
}

// MARK: - Leaderboard Sheet

private struct LeaderboardSheet: View {
    let viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var metric: AccountabilityPartnerViewModel.LeaderboardMetric = .streak

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    HStack(spacing: 4) {
                        ForEach(AccountabilityPartnerViewModel.LeaderboardMetric.allCases, id: \.self) { m in
                            Button {
                                withAnimation(.spring(duration: 0.25)) {
                                    metric = m
                                }
                            } label: {
                                Text(m.rawValue)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(metric == m ? .white : .secondary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(metric == m ? Color.orange : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(.horizontal)

                    let entries = viewModel.leaderboard(for: metric)
                    if let first = entries.first {
                        VStack(spacing: 8) {
                            Text("\u{1F3C6}")
                                .font(.system(size: 40))
                            Text(first.emoji)
                                .font(.system(size: 36))
                                .frame(width: 72, height: 72)
                                .background(
                                    LinearGradient(colors: [.yellow.opacity(0.2), .orange.opacity(0.15)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .clipShape(Circle())
                                .overlay {
                                    Circle().strokeBorder(.orange.opacity(0.3), lineWidth: 2)
                                }
                            Text(first.name)
                                .font(.title3.bold())
                            Text(formattedValue(first.value))
                                .font(.system(.headline, design: .rounded))
                                .foregroundStyle(.orange)
                        }
                        .padding(.vertical, 8)
                    }

                    VStack(spacing: 4) {
                        ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                            HStack(spacing: 14) {
                                Text("\(index + 1)")
                                    .font(.headline.monospacedDigit())
                                    .foregroundStyle(index < 3 ? .orange : .secondary)
                                    .frame(width: 30)

                                Text(entry.emoji)
                                    .font(.title3)
                                    .frame(width: 40, height: 40)
                                    .background(entry.isMe ? Color.orange.opacity(0.12) : Color(.tertiarySystemFill))
                                    .clipShape(Circle())

                                Text(entry.name)
                                    .font(.body.weight(entry.isMe ? .bold : .medium))
                                    .foregroundStyle(entry.isMe ? .orange : .primary)

                                Spacer()

                                Text(formattedValue(entry.value))
                                    .font(.system(.body, design: .rounded, weight: .semibold))
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, 14)
                            .background(entry.isMe ? Color.orange.opacity(0.06) : .clear)
                            .clipShape(.rect(cornerRadius: 12))
                        }
                    }
                    .padding(.horizontal)
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Leaderboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func formattedValue(_ value: Int) -> String {
        switch metric {
        case .streak: return "\(value) days"
        case .weekly: return "\(value / 60)h \(value % 60)m"
        case .today: return "\(value)m"
        }
    }
}

// MARK: - Partner Detail Sheet

private struct PartnerDetailSheet: View {
    let partner: AccountabilityPartner
    let viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    profileHeader
                    compatibilityBadge
                    studyStyleCard
                    statsGrid
                    streakVisualization
                    milestonesSection
                    sharedSubjectsSection
                    weeklyComparisonChart
                    recentSessionsSection
                    quickActions
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(partner.firstName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var profileHeader: some View {
        VStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                ZStack {
                    Circle()
                        .fill(
                            AngularGradient(
                                colors: [.orange.opacity(0.3), .pink.opacity(0.2), .purple.opacity(0.2), .orange.opacity(0.3)],
                                center: .center
                            )
                        )
                        .frame(width: 100, height: 100)

                    Text(partner.avatarEmoji)
                        .font(.system(size: 48))
                }

                Image(systemName: partner.streakStatus.icon)
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(streakColor)
                    .clipShape(Circle())
                    .overlay { Circle().strokeBorder(Color(.systemGroupedBackground), lineWidth: 3) }
            }

            Text(partner.name)
                .font(.title2.bold())

            HStack(spacing: 10) {
                Text(partner.mood.emoji)
                Text(partner.mood.label)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                if partner.isStudyingNow {
                    HStack(spacing: 4) {
                        Circle().fill(.green).frame(width: 6, height: 6)
                        Text("Studying now")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.1))
                    .clipShape(Capsule())
                } else if partner.isActiveToday {
                    HStack(spacing: 4) {
                        Circle().fill(.green).frame(width: 6, height: 6)
                        Text("Active today")
                            .font(.caption)
                            .foregroundStyle(.green)
                    }
                }
            }

            HStack(spacing: 6) {
                Text(partner.streakStatus.label)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(streakColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(streakColor.opacity(0.12))
                    .clipShape(Capsule())

                if let subject = partner.lastStudiedSubject {
                    Text(subject)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.purple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(Color.purple.opacity(0.12))
                        .clipShape(Capsule())
                }
            }

            Text("Partners since \(partner.joinedDate, format: .dateTime.month().day())")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.top, 12)
    }

    private var compatibilityBadge: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .stroke(Color(.tertiarySystemFill), lineWidth: 5)
                    .frame(width: 50, height: 50)
                Circle()
                    .trim(from: 0, to: Double(partner.compatibilityScore) / 100.0)
                    .stroke(
                        LinearGradient(colors: [.pink, .orange], startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 5, lineCap: .round)
                    )
                    .frame(width: 50, height: 50)
                    .rotationEffect(.degrees(-90))
                Text("\(partner.compatibilityScore)")
                    .font(.system(.caption, design: .rounded, weight: .bold))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("Compatibility Score")
                    .font(.subheadline.bold())
                Text("Based on study habits, subjects & schedule overlap")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .padding(.horizontal)
    }

    private var studyStyleCard: some View {
        HStack(spacing: 14) {
            Image(systemName: partner.studyStyle.icon)
                .font(.title3)
                .foregroundStyle(partner.studyStyle.color)
                .frame(width: 44, height: 44)
                .background(partner.studyStyle.color.opacity(0.12))
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(partner.studyStyle.rawValue)
                    .font(.subheadline.bold())
                HStack(spacing: 8) {
                    Text("Total time together:")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(partner.formattedTotalTime)
                        .font(.caption.bold())
                        .foregroundStyle(partner.studyStyle.color)
                }
            }

            Spacer()

            if partner.streakFreezes > 0 {
                VStack(spacing: 2) {
                    Text("🧊")
                        .font(.system(size: 16))
                    Text("\(partner.streakFreezes)")
                        .font(.system(size: 10, design: .rounded).bold())
                        .foregroundStyle(.cyan)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .padding(.horizontal)
    }

    private var statsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            DetailStatCard(icon: "flame.fill", title: "Partner Streak", value: "\(partner.partnerStreak) days", tint: .orange)
            DetailStatCard(icon: "trophy.fill", title: "Best Streak", value: "\(partner.bestStreak) days", tint: .yellow)
            DetailStatCard(icon: "clock.fill", title: "This Week", value: "\(partner.weeklyMinutes / 60)h \(partner.weeklyMinutes % 60)m", tint: .blue)
            DetailStatCard(icon: "person.2.fill", title: "Sessions Together", value: "\(partner.totalSessionsTogether)", tint: .purple)
        }
        .padding(.horizontal)
    }

    private var streakVisualization: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                Text("Streak History")
                    .font(.headline)
                Spacer()
                Text("\(partner.partnerStreak) days active")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            }

            HStack(spacing: 3) {
                ForEach(0..<min(14, max(7, partner.weeklyHistory.count + 7)), id: \.self) { i in
                    let hasData = i < partner.weeklyHistory.count
                    let minutes = hasData ? partner.weeklyHistory[i % partner.weeklyHistory.count] : Int.random(in: 0...90)
                    let intensity = min(1.0, Double(minutes) / Double(max(1, partner.pactGoalMinutes)))

                    RoundedRectangle(cornerRadius: 3)
                        .fill(intensity > 0.7 ? Color.green : (intensity > 0.3 ? Color.green.opacity(0.5) : Color(.tertiarySystemFill)))
                        .frame(height: 20)
                }
            }

            HStack {
                Text("Less")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
                HStack(spacing: 2) {
                    RoundedRectangle(cornerRadius: 2).fill(Color(.tertiarySystemFill)).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).fill(Color.green.opacity(0.3)).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).fill(Color.green.opacity(0.5)).frame(width: 10, height: 10)
                    RoundedRectangle(cornerRadius: 2).fill(Color.green).frame(width: 10, height: 10)
                }
                Text("More")
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .padding(.horizontal)
    }

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            milestonesHeader
            milestonesScroll
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .padding(.horizontal)
    }

    private var milestonesHeader: some View {
        let unlockedCount = viewModel.milestones.filter(\.isUnlocked).count
        let totalCount = viewModel.milestones.count
        return HStack {
            Image(systemName: "medal.fill")
                .foregroundStyle(.yellow)
            Text("Milestones")
                .font(.headline)
            Spacer()
            Text("\(unlockedCount)/\(totalCount)")
                .font(.caption.bold())
                .foregroundStyle(.secondary)
        }
    }

    private var milestonesScroll: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(viewModel.milestones) { milestone in
                    MilestoneItem(milestone: milestone)
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    @ViewBuilder
    private var sharedSubjectsSection: some View {
        if !partner.sharedSubjects.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("Shared Subjects")
                    .font(.headline)

                HStack(spacing: 8) {
                    ForEach(partner.sharedSubjects, id: \.self) { subject in
                        HStack(spacing: 5) {
                            Image(systemName: "book.fill")
                                .font(.caption2)
                            Text(subject)
                                .font(.caption.bold())
                        }
                        .foregroundStyle(.purple)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.purple.opacity(0.1))
                        .clipShape(Capsule())
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
            .padding(.horizontal)
        }
    }

    private var weeklyComparisonChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Weekly Comparison")
                .font(.headline)

            let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
            let myHistory = [45, 60, 30, 75, 90, 20, 55]

            HStack(alignment: .bottom, spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let partnerVal = i < partner.weeklyHistory.count ? partner.weeklyHistory[i] : 0
                    let myVal = myHistory[i]
                    let maxVal = max(90, max(partnerVal, myVal))

                    VStack(spacing: 4) {
                        HStack(alignment: .bottom, spacing: 2) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(
                                    LinearGradient(colors: [.orange.opacity(0.5), .orange], startPoint: .bottom, endPoint: .top)
                                )
                                .frame(width: 12, height: max(4, CGFloat(myVal) / CGFloat(maxVal) * 60))

                            RoundedRectangle(cornerRadius: 3)
                                .fill(
                                    LinearGradient(colors: [.blue.opacity(0.4), .blue.opacity(0.7)], startPoint: .bottom, endPoint: .top)
                                )
                                .frame(width: 12, height: max(4, CGFloat(partnerVal) / CGFloat(maxVal) * 60))
                        }

                        Text(days[i])
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 80)

            HStack(spacing: 16) {
                HStack(spacing: 4) {
                    Circle().fill(.orange).frame(width: 8, height: 8)
                    Text("You").font(.caption).foregroundStyle(.secondary)
                }
                HStack(spacing: 4) {
                    Circle().fill(.blue.opacity(0.7)).frame(width: 8, height: 8)
                    Text(partner.firstName).font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .padding(.horizontal)
    }

    private var recentSessionsSection: some View {
        let partnerSessions = viewModel.studySessions.filter { $0.partnerName == partner.name }.prefix(3)
        return Group {
            if !partnerSessions.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "clock.arrow.circlepath")
                            .foregroundStyle(.blue)
                        Text("Recent Sessions")
                            .font(.headline)
                        Spacer()
                    }

                    ForEach(Array(partnerSessions)) { session in
                        HStack(spacing: 12) {
                            Image(systemName: session.type.icon)
                                .font(.caption)
                                .foregroundStyle(session.type.color)
                                .frame(width: 28, height: 28)
                                .background(session.type.color.opacity(0.12))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(session.subject)
                                    .font(.subheadline.weight(.medium))
                                Text("\(session.type.rawValue) · \(session.formattedDuration)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            Text(session.date, style: .relative)
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
                .padding(.horizontal)
            }
        }
    }

    @State private var showDirectChat: Bool = false

    private var quickActions: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    showDirectChat = true
                } label: {
                    Label("Chat", systemImage: "bubble.left.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.indigo)
                        .clipShape(.rect(cornerRadius: 14))
                }

                Button {
                    viewModel.startVoiceChat(with: partner)
                    dismiss()
                } label: {
                    Label("Call", systemImage: "phone.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.green)
                        .clipShape(.rect(cornerRadius: 14))
                }
            }

            HStack(spacing: 10) {
                Button {
                    viewModel.nudgePartner(partner)
                } label: {
                    Label("Nudge", systemImage: "hand.wave.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }

                Button {
                    viewModel.sendEncouragement(to: partner)
                } label: {
                    Label("Encourage", systemImage: "hand.thumbsup.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.blue)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(.rect(cornerRadius: 14))
                }
            }

            Button {
                viewModel.quickMessagePartner = partner
                dismiss()
            } label: {
                Label("Quick Message", systemImage: "bolt.bubble.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.purple)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.purple.opacity(0.1))
                    .clipShape(.rect(cornerRadius: 14))
            }

            Button(role: .destructive) {
                withAnimation {
                    viewModel.unpairPartner(partner)
                }
                dismiss()
            } label: {
                Label("Unpair Partner", systemImage: "person.badge.minus")
                    .font(.subheadline.bold())
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(Color.red.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 14))
            }
        }
        .padding(.horizontal)
        .sheet(isPresented: $showDirectChat) {
            DirectChatView(
                recipientName: partner.name,
                recipientEmoji: partner.avatarEmoji,
                accentColor: .orange,
                isOnline: partner.isActiveToday,
                isStudying: partner.isStudyingNow,
                currentSubject: partner.currentSessionSubject
            )
            .presentationDetents([.large])
        }
    }

    private var streakColor: Color {
        switch partner.streakStatus {
        case .onFire: return .orange
        case .growing: return .green
        case .started: return .mint
        case .cold: return .blue
        }
    }
}

// MARK: - Detail Stat Card

private struct MilestoneItem: View {
    let milestone: PartnerMilestone

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(milestone.isUnlocked ? Color.yellow.opacity(0.15) : Color(.tertiarySystemFill))
                    .frame(width: 48, height: 48)
                Image(systemName: milestone.icon)
                    .font(.body.bold())
                    .foregroundStyle(milestone.isUnlocked ? Color.yellow : Color.gray)
            }

            Text(milestone.title)
                .font(.caption2.bold())
                .foregroundStyle(milestone.isUnlocked ? Color.primary : Color.gray)
                .lineLimit(1)

            Text(milestone.requirement)
                .font(.system(size: 8))
                .foregroundStyle(.tertiary)
        }
        .frame(width: 80)
        .padding(.vertical, 10)
        .background(milestone.isUnlocked ? Color.yellow.opacity(0.04) : Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(milestone.isUnlocked ? Color.yellow.opacity(0.3) : .clear, lineWidth: 1)
        )
    }
}

private struct DetailStatCard: View {
    let icon: String
    let title: String
    let value: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.12))
                .clipShape(Circle())

            Text(value)
                .font(.system(.headline, design: .rounded))

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Pair Partner Sheet

private struct PairPartnerSheet: View {
    @Bindable var viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if viewModel.filteredAvailableFriends.isEmpty {
                    ContentUnavailableView(
                        "No Friends Available",
                        systemImage: "person.2.slash",
                        description: Text("All your friends are already paired.")
                    )
                } else {
                    Section {
                        ForEach(viewModel.filteredAvailableFriends) { friend in
                            Button {
                                withAnimation {
                                    viewModel.pairWithFriend(friend)
                                }
                                dismiss()
                            } label: {
                                HStack(spacing: 14) {
                                    Text(friend.avatarEmoji)
                                        .font(.title2)
                                        .frame(width: 44, height: 44)
                                        .background(Circle().fill(Color(.tertiarySystemFill)))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(friend.name)
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                        HStack(spacing: 6) {
                                            Image(systemName: "flame.fill")
                                                .font(.caption2)
                                                .foregroundStyle(.orange)
                                            Text("\(friend.currentStreak)-day streak")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                            Text("\u{00B7}")
                                                .foregroundStyle(.tertiary)
                                            Text(String(format: "%.0fh total", friend.totalHours))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                    }

                                    Spacer()

                                    Image(systemName: "plus.circle.fill")
                                        .font(.title3)
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    } header: {
                        Text("Available Friends")
                    }
                }
            }
            .searchable(text: $viewModel.searchText, prompt: "Find a friend")
            .navigationTitle("Add Partner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Reminders Sheet

private struct RemindersSheet: View {
    @Bindable var viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if viewModel.reminders.isEmpty {
                    ContentUnavailableView(
                        "No Activity",
                        systemImage: "bell.slash",
                        description: Text("Nudge your partner to get started!")
                    )
                } else {
                    ForEach(viewModel.reminders) { reminder in
                        HStack(spacing: 12) {
                            if !reminder.isRead {
                                Circle()
                                    .fill(.orange)
                                    .frame(width: 8, height: 8)
                            }

                            Text(reminder.fromEmoji)
                                .font(.title3)
                                .frame(width: 36, height: 36)
                                .background(reminderColor(for: reminder.type).opacity(0.12))
                                .clipShape(Circle())

                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(reminder.fromPartnerName)
                                        .font(.subheadline.weight(.semibold))
                                    Spacer()
                                    Text(reminder.sentDate, style: .relative)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(reminder.message)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onAppear {
                            viewModel.markReminderRead(reminder)
                        }
                    }
                }
            }
            .navigationTitle("Activity")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarLeading) {
                    if viewModel.unreadReminders > 0 {
                        Button("Read All") {
                            viewModel.markAllRemindersRead()
                        }
                    }
                }
            }
        }
    }

    private func reminderColor(for type: ReminderType) -> Color {
        switch type {
        case .nudge: return .orange
        case .celebration: return .green
        case .pactReminder: return .blue
        case .streakWarning: return .red
        case .milestone: return .yellow
        }
    }
}

// MARK: - Create Pact Sheet

private struct CreatePactSheet: View {
    @Bindable var viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPartner: AccountabilityPartner?
    @State private var dailyGoal: Int = 60
    @State private var durationDays: Int = 7

    var body: some View {
        NavigationStack {
            Form {
                Section("Partner") {
                    if viewModel.partners.isEmpty {
                        Text("Add a partner first")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.partners) { partner in
                            Button {
                                selectedPartner = partner
                            } label: {
                                HStack(spacing: 12) {
                                    Text(partner.avatarEmoji)
                                        .font(.title3)
                                        .frame(width: 36, height: 36)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Circle())

                                    Text(partner.name)
                                        .font(.body)
                                        .foregroundStyle(.primary)

                                    Spacer()

                                    if selectedPartner?.id == partner.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.orange)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Daily Goal") {
                    Stepper("\(dailyGoal) minutes per day", value: $dailyGoal, in: 15...180, step: 15)
                }

                Section("Duration") {
                    Picker("Duration", selection: $durationDays) {
                        Text("3 days").tag(3)
                        Text("7 days").tag(7)
                        Text("14 days").tag(14)
                        Text("30 days").tag(30)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "handshake.fill")
                            .font(.title)
                            .foregroundStyle(.green)
                        Text("Study Pact")
                            .font(.headline)
                        Text("Both partners commit to studying \(dailyGoal) minutes daily for \(durationDays) days. Track each other's progress!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.green.opacity(0.05))
                }
            }
            .navigationTitle("New Study Pact")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        if let partner = selectedPartner {
                            viewModel.createPact(with: partner, dailyGoal: dailyGoal, days: durationDays)
                        }
                        dismiss()
                    }
                    .disabled(selectedPartner == nil)
                    .bold()
                }
            }
        }
    }
}

// MARK: - Create Challenge Sheet

private struct CreateChallengeSheet: View {
    @Bindable var viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPartner: AccountabilityPartner?
    @State private var title: String = ""
    @State private var challengeType: ChallengeType = .totalMinutes
    @State private var target: Int = 300
    @State private var durationDays: Int = 7

    private var targetRange: ClosedRange<Int> {
        switch challengeType {
        case .totalMinutes: return 60...1200
        case .sessions: return 5...50
        case .streak: return 3...30
        case .focusScore: return 50...100
        }
    }

    private var targetStep: Int {
        switch challengeType {
        case .totalMinutes: return 30
        case .sessions: return 1
        case .streak: return 1
        case .focusScore: return 5
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Opponent") {
                    if viewModel.partners.isEmpty {
                        Text("Add a partner first")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.partners) { partner in
                            Button {
                                selectedPartner = partner
                            } label: {
                                HStack(spacing: 12) {
                                    Text(partner.avatarEmoji)
                                        .font(.title3)
                                        .frame(width: 36, height: 36)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Circle())

                                    Text(partner.name)
                                        .font(.body)
                                        .foregroundStyle(.primary)

                                    Spacer()

                                    if selectedPartner?.id == partner.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.purple)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Challenge Details") {
                    TextField("Challenge Name", text: $title)

                    Picker("Type", selection: $challengeType) {
                        ForEach(ChallengeType.allCases, id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }

                    Stepper("Target: \(target) \(challengeType.unit)", value: $target, in: targetRange, step: targetStep)
                }

                Section("Duration") {
                    Picker("Duration", selection: $durationDays) {
                        Text("3 days").tag(3)
                        Text("7 days").tag(7)
                        Text("14 days").tag(14)
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "figure.run")
                            .font(.title)
                            .foregroundStyle(.purple)
                        Text("Study Challenge")
                            .font(.headline)
                        Text("Race against your partner to hit \(target) \(challengeType.unit) in \(durationDays) days!")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.purple.opacity(0.05))
                }
            }
            .navigationTitle("New Challenge")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Challenge!") {
                        if let partner = selectedPartner {
                            let name = title.isEmpty ? "\(challengeType.rawValue) Challenge" : title
                            viewModel.createChallenge(with: partner, title: name, type: challengeType, target: target, days: durationDays)
                        }
                        dismiss()
                    }
                    .disabled(selectedPartner == nil)
                    .bold()
                }
            }
            .onChange(of: challengeType) { _, newValue in
                switch newValue {
                case .totalMinutes: target = 300
                case .sessions: target = 15
                case .streak: target = 7
                case .focusScore: target = 80
                }
            }
        }
    }
}

// MARK: - Schedule Session Sheet

private struct ScheduleSessionSheet: View {
    let viewModel: AccountabilityPartnerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPartner: AccountabilityPartner?
    @State private var subject: String = ""
    @State private var sessionDate: Date = Date().addingTimeInterval(3600)
    @State private var duration: Int = 45
    @State private var sessionType: PartnerStudySession.SessionType = .coStudy

    var body: some View {
        NavigationStack {
            Form {
                Section("Partner") {
                    if viewModel.partners.isEmpty {
                        Text("Add a partner first")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.partners) { partner in
                            Button {
                                selectedPartner = partner
                            } label: {
                                HStack(spacing: 12) {
                                    Text(partner.avatarEmoji)
                                        .font(.title3)
                                        .frame(width: 36, height: 36)
                                        .background(Color(.tertiarySystemFill))
                                        .clipShape(Circle())

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(partner.name)
                                            .font(.body)
                                            .foregroundStyle(.primary)
                                        if partner.isStudyingNow {
                                            Text("Studying now")
                                                .font(.caption)
                                                .foregroundStyle(.green)
                                        }
                                    }

                                    Spacer()

                                    if selectedPartner?.id == partner.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.cyan)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Session Details") {
                    TextField("Subject", text: $subject)

                    Picker("Type", selection: $sessionType) {
                        ForEach([PartnerStudySession.SessionType.coStudy, .quiz, .review, .tutoring, .scheduled], id: \.self) { type in
                            Label(type.rawValue, systemImage: type.icon)
                                .tag(type)
                        }
                    }

                    DatePicker("Date & Time", selection: $sessionDate, in: Date()...)

                    Stepper("\(duration) minutes", value: $duration, in: 15...180, step: 15)
                }

                Section {
                    VStack(spacing: 8) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.title)
                            .foregroundStyle(.cyan)
                        Text("Study Session")
                            .font(.headline)
                        if let partner = selectedPartner {
                            Text("Schedule a \(duration)-minute \(sessionType.rawValue.lowercased()) session with \(partner.firstName)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        } else {
                            Text("Select a partner and subject to schedule")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.cyan.opacity(0.05))
                }
            }
            .navigationTitle("Schedule Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Schedule") {
                        if let partner = selectedPartner, !subject.isEmpty {
                            viewModel.scheduleSession(with: partner, subject: subject, date: sessionDate, duration: duration, type: sessionType)
                        }
                        dismiss()
                    }
                    .disabled(selectedPartner == nil || subject.isEmpty)
                    .bold()
                }
            }
        }
    }
}
