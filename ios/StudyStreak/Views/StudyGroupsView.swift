import SwiftUI

struct StudyGroupsView: View {
    @State private var viewModel = StudyGroupViewModel()
    @State private var selectedGroup: StudyGroup?
    @State private var showLeaderboardSheet: Bool = false
    @State private var animateHeader: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    heroStatsCard

                    liveNowBanner

                    if !viewModel.joinedGroups.isEmpty {
                        myGroupsSection
                    }

                    activeChallengesSection

                    filterPicker

                    if viewModel.filteredGroups.isEmpty {
                        emptyState
                    } else {
                        groupsList
                    }

                    recentActivitySection
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Study Groups")
            .searchable(text: $viewModel.searchText, prompt: "Search groups or subjects")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showLeaderboardSheet = true
                    } label: {
                        Image(systemName: "trophy.fill")
                            .foregroundStyle(.orange)
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        viewModel.showJoinByCode = true
                    } label: {
                        Image(systemName: "ticket.fill")
                            .font(.subheadline)
                    }
                    Button {
                        viewModel.showCreateGroup = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $viewModel.showCreateGroup) {
                CreateGroupSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
            }
            .sheet(item: $selectedGroup) { group in
                GroupDetailView(group: group, viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $showLeaderboardSheet) {
                GlobalLeaderboardSheet(viewModel: viewModel)
                    .presentationDetents([.large])
            }
            .sheet(isPresented: $viewModel.showJoinByCode) {
                JoinByCodeSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6)) {
                    animateHeader = true
                }
            }
        }
    }

    private var heroStatsCard: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Your Study Network")
                        .font(.title3.bold())
                    Text("\(viewModel.joinedGroups.count) groups · \(viewModel.onlineCount) online now")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()

                ZStack {
                    Circle()
                        .fill(.orange.opacity(0.12))
                        .frame(width: 52, height: 52)
                    let totalHours = viewModel.joinedGroups.flatMap(\.members).filter(\.isCurrentUser).reduce(0) { $0 + $1.weeklyMinutes } / 60
                    VStack(spacing: 0) {
                        Text("\(totalHours)")
                            .font(.title3.bold())
                            .foregroundStyle(.orange)
                        Text("hrs")
                            .font(.system(size: 9).weight(.semibold))
                            .foregroundStyle(.orange.opacity(0.7))
                    }
                }
            }

            HStack(spacing: 0) {
                HeroStatItem(icon: "person.3.fill", value: "\(viewModel.groups.reduce(0) { $0 + $1.memberCount })", label: "Students", color: .blue)
                HeroStatDivider()
                HeroStatItem(icon: "circle.fill", value: "\(viewModel.onlineCount)", label: "Online", color: .green)
                HeroStatDivider()
                HeroStatItem(icon: "flame.fill", value: "\(topGlobalStreak)", label: "Top Streak", color: .orange)
                HeroStatDivider()
                HeroStatItem(icon: "flag.checkered", value: "\(totalActiveChallenges)", label: "Challenges", color: .purple)
            }
            .padding(.vertical, 12)
            .background(Color(.tertiarySystemFill).opacity(0.5))
            .clipShape(.rect(cornerRadius: 14))

            if !viewModel.joinedGroups.isEmpty {
                let avgProgress = viewModel.joinedGroups.reduce(0.0) { $0 + $1.groupGoalProgress } / Double(viewModel.joinedGroups.count)
                VStack(spacing: 6) {
                    HStack {
                        Text("Average Goal Progress")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(avgProgress * 100))%")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.quaternarySystemFill))
                            Capsule()
                                .fill(
                                    LinearGradient(colors: [.orange.opacity(0.7), .orange], startPoint: .leading, endPoint: .trailing)
                                )
                                .frame(width: max(0, geo.size.width * avgProgress))
                        }
                    }
                    .frame(height: 6)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal)
        .opacity(animateHeader ? 1 : 0)
        .offset(y: animateHeader ? 0 : 12)
    }

    private var totalActiveChallenges: Int {
        viewModel.joinedGroups.flatMap(\.activeChallenges).count
    }

    @ViewBuilder
    private var liveNowBanner: some View {
        let liveGroups = viewModel.joinedGroups.filter { $0.liveSession != nil }
        if !liveGroups.isEmpty {
            VStack(spacing: 8) {
                ForEach(liveGroups) { group in
                    if let session = group.liveSession {
                        Button {
                            selectedGroup = group
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(.red.opacity(0.2))
                                        .frame(width: 32, height: 32)
                                    Circle()
                                        .fill(.red)
                                        .frame(width: 10, height: 10)
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text("LIVE")
                                            .font(.caption2.bold())
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(.red)
                                            .clipShape(Capsule())

                                        Text("\(session.elapsedMinutes) min")
                                            .font(.caption2.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                    }
                                    Text("\(group.emoji) \(group.name) — \(session.topic)")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }

                                Spacer()

                                HStack(spacing: -6) {
                                    ForEach(Array(session.activeParticipants.prefix(3).enumerated()), id: \.offset) { _, _ in
                                        Circle()
                                            .fill(Color(.tertiarySystemFill))
                                            .frame(width: 24, height: 24)
                                            .overlay {
                                                Circle().strokeBorder(Color(.secondarySystemGroupedBackground), lineWidth: 1.5)
                                            }
                                    }
                                }

                                Image(systemName: "chevron.right")
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(14)
                            .background(
                                LinearGradient(colors: [.red.opacity(0.06), .orange.opacity(0.04)], startPoint: .leading, endPoint: .trailing)
                            )
                            .background(Color(.secondarySystemGroupedBackground))
                            .clipShape(.rect(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal)
        }
    }

    private var topGlobalStreak: Int {
        viewModel.groups.flatMap(\.members).map(\.currentStreak).max() ?? 0
    }

    private var myGroupsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "person.3.fill")
                    .foregroundStyle(.orange)
                Text("My Groups")
                    .font(.title3.bold())
                Spacer()
                Text("\(viewModel.joinedGroups.count) groups")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.joinedGroups) { group in
                        Button {
                            selectedGroup = group
                        } label: {
                            MyGroupCard(group: group, viewModel: viewModel)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .contentMargins(.horizontal, 16)
        }
    }

    @ViewBuilder
    private var activeChallengesSection: some View {
        let allChallenges = viewModel.joinedGroups.flatMap { group in
            group.activeChallenges.map { (group: group, challenge: $0) }
        }

        if !allChallenges.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "flag.checkered")
                        .foregroundStyle(.purple)
                    Text("Active Challenges")
                        .font(.title3.bold())
                    Spacer()
                    Text("\(allChallenges.count) active")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(allChallenges, id: \.challenge.id) { item in
                            ChallengeCard(challenge: item.challenge, groupName: item.group.name, groupEmoji: item.group.emoji, accentColor: Color.fromName(item.group.colorName))
                        }
                    }
                }
                .contentMargins(.horizontal, 16)
            }
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 10) {
            ForEach(StudyGroupViewModel.GroupFilter.allCases, id: \.self) { filter in
                Button {
                    withAnimation(.spring(duration: 0.3)) {
                        viewModel.selectedFilter = filter
                    }
                } label: {
                    Text(filter.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(viewModel.selectedFilter == filter ? .white : .secondary)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(viewModel.selectedFilter == filter ? Color.orange : Color(.tertiarySystemFill))
                        .clipShape(Capsule())
                }
                .sensoryFeedback(.selection, trigger: viewModel.selectedFilter)
            }
            Spacer()
        }
        .padding(.horizontal)
    }

    private var groupsList: some View {
        LazyVStack(spacing: 12) {
            ForEach(viewModel.filteredGroups) { group in
                Button {
                    selectedGroup = group
                } label: {
                    GroupRowCard(group: group, viewModel: viewModel)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
    }

    @ViewBuilder
    private var recentActivitySection: some View {
        if !viewModel.activities.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.blue)
                    Text("Recent Activity")
                        .font(.title3.bold())
                    Spacer()
                }
                .padding(.horizontal)

                LazyVStack(spacing: 8) {
                    ForEach(viewModel.activities.prefix(6)) { activity in
                        CompactActivityRow(activity: activity)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 80, height: 80)
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 32))
                    .foregroundStyle(.orange.opacity(0.5))
            }
            Text("No groups found")
                .font(.headline)
            Text("Try a different search or create your own group")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

private struct HeroStatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 9))
                    .foregroundStyle(color)
                Text(value)
                    .font(.subheadline.bold().monospacedDigit())
            }
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct HeroStatDivider: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color(.separator).opacity(0.3))
            .frame(width: 1, height: 24)
    }
}

private struct MyGroupCard: View {
    let group: StudyGroup
    let viewModel: StudyGroupViewModel

    private var yourRank: Int? {
        let ranked = viewModel.leaderboard(for: group)
        guard let idx = ranked.firstIndex(where: \.isCurrentUser) else { return nil }
        return idx + 1
    }

    private var onlineMembers: Int {
        group.members.filter(\.isOnline).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(group.emoji)
                    .font(.system(size: 28))
                    .frame(width: 44, height: 44)
                    .background(Color.fromName(group.colorName).opacity(0.15))
                    .clipShape(.rect(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 2) {
                    Text(group.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    HStack(spacing: 6) {
                        Text("\(group.memberCount) members")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        if onlineMembers > 0 {
                            HStack(spacing: 2) {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 5, height: 5)
                                Text("\(onlineMembers)")
                                    .font(.caption2)
                                    .foregroundStyle(.green)
                            }
                        }
                    }
                }
            }

            if group.liveSession != nil {
                HStack(spacing: 6) {
                    Circle()
                        .fill(.red)
                        .frame(width: 6, height: 6)
                    Text("Live session active")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.red)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.red.opacity(0.08))
                .clipShape(Capsule())
            } else if group.studyRoom?.isActive == true {
                HStack(spacing: 6) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8))
                    Text("Study room open")
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(.blue)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.blue.opacity(0.08))
                .clipShape(Capsule())
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(Color.fromName(group.colorName).opacity(0.6))
                        .frame(width: max(0, geo.size.width * group.groupGoalProgress))
                }
            }
            .frame(height: 4)

            HStack(spacing: 0) {
                let topMembers = viewModel.leaderboard(for: group).prefix(3)
                ForEach(Array(topMembers.enumerated()), id: \.element.id) { index, member in
                    Text(member.avatarEmoji)
                        .font(.system(size: 18))
                        .frame(width: 28, height: 28)
                        .background(Color(.tertiarySystemFill))
                        .clipShape(Circle())
                        .offset(x: CGFloat(-index * 8))
                }
                Spacer()

                if let rank = yourRank {
                    HStack(spacing: 3) {
                        Image(systemName: "medal.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                        Text("#\(rank)")
                            .font(.caption.bold())
                            .foregroundStyle(.orange)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.12))
                    .clipShape(Capsule())
                }
            }
        }
        .padding(14)
        .frame(width: 240)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

private struct ChallengeCard: View {
    let challenge: GroupChallenge
    let groupName: String
    let groupEmoji: String
    let accentColor: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: challenge.icon)
                    .font(.body.bold())
                    .foregroundStyle(accentColor)
                    .frame(width: 32, height: 32)
                    .background(accentColor.opacity(0.12))
                    .clipShape(Circle())

                VStack(alignment: .leading, spacing: 1) {
                    Text(challenge.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text("\(groupEmoji) \(groupName)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            Text(challenge.description)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(accentColor)
                        .frame(width: max(0, geo.size.width * challenge.progress))
                }
            }
            .frame(height: 6)

            HStack {
                Text("\(Int(challenge.progress * 100))%")
                    .font(.caption2.bold())
                    .foregroundStyle(accentColor)

                Spacer()

                HStack(spacing: 3) {
                    Image(systemName: "clock")
                        .font(.system(size: 9))
                    Text("\(challenge.daysRemaining)d left")
                        .font(.caption2)
                }
                .foregroundStyle(.secondary)

                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 9))
                        .foregroundStyle(.yellow)
                    Text(challenge.reward)
                        .font(.caption2.bold())
                        .foregroundStyle(.primary)
                }
            }
        }
        .padding(14)
        .frame(width: 220)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct GroupRowCard: View {
    let group: StudyGroup
    let viewModel: StudyGroupViewModel

    private var onlineMembers: Int {
        group.members.filter(\.isOnline).count
    }

    var body: some View {
        HStack(spacing: 14) {
            ZStack(alignment: .bottomTrailing) {
                Text(group.emoji)
                    .font(.system(size: 30))
                    .frame(width: 52, height: 52)
                    .background(Color.fromName(group.colorName).opacity(0.12))
                    .clipShape(.rect(cornerRadius: 14))

                if group.liveSession != nil {
                    Circle()
                        .fill(.red)
                        .frame(width: 10, height: 10)
                        .overlay {
                            Circle().stroke(.white, lineWidth: 2)
                        }
                        .offset(x: 2, y: 2)
                } else if group.studyRoom?.isActive == true {
                    Circle()
                        .fill(.blue)
                        .frame(width: 10, height: 10)
                        .overlay {
                            Circle().stroke(.white, lineWidth: 2)
                        }
                        .offset(x: 2, y: 2)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(group.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    if group.groupLevel > 1 {
                        Text("Lv.\(group.groupLevel)")
                            .font(.system(size: 8).bold())
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.fromName(group.colorName).gradient)
                            .clipShape(Capsule())
                    }

                    if !group.activeChallenges.isEmpty {
                        Image(systemName: "flag.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.purple)
                    }
                }

                Text(group.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 12) {
                    Label("\(group.memberCount)", systemImage: "person.2.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if onlineMembers > 0 {
                        HStack(spacing: 3) {
                            Circle()
                                .fill(.green)
                                .frame(width: 5, height: 5)
                            Text("\(onlineMembers) online")
                                .font(.caption2)
                                .foregroundStyle(.green)
                        }
                    }

                    Label("\(group.weeklyGoalMinutes / 60)h/wk", systemImage: "target")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    if let topStreak = group.members.map(\.currentStreak).max(), topStreak > 0 {
                        Label("\(topStreak)d", systemImage: "flame.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            if group.isJoined {
                VStack(spacing: 4) {
                    Text("Joined")
                        .font(.caption.bold())
                        .foregroundStyle(.orange)
                    if !group.messages.isEmpty {
                        HStack(spacing: 2) {
                            Image(systemName: "bubble.left.fill")
                                .font(.system(size: 8))
                            Text("\(group.messages.count)")
                                .font(.caption2)
                        }
                        .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.orange.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))
            } else {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
    }
}

private struct CompactActivityRow: View {
    let activity: GroupActivity

    private var activityIcon: String {
        switch activity.type {
        case .session: return "clock.fill"
        case .streak: return "flame.fill"
        case .badge: return "trophy.fill"
        case .joined: return "person.badge.plus"
        case .challenge: return "flag.checkered"
        case .milestone: return "star.fill"
        }
    }

    private var activityColor: Color {
        switch activity.type {
        case .session: return .blue
        case .streak: return .orange
        case .badge: return .yellow
        case .joined: return .green
        case .challenge: return .purple
        case .milestone: return .pink
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: activityIcon)
                .font(.caption)
                .foregroundStyle(activityColor)
                .frame(width: 28, height: 28)
                .background(activityColor.opacity(0.1))
                .clipShape(Circle())

            Text(activity.memberEmoji)
                .font(.caption)

            Text("\(activity.memberName) \(activity.message)")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer()

            Text(activity.timestamp, style: .relative)
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.vertical, 6)
        .padding(.horizontal, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }
}

private struct GlobalLeaderboardSheet: View {
    let viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var sortBy: SortOption = .hours

    enum SortOption: String, CaseIterable {
        case hours = "Hours"
        case streak = "Streak"
        case xp = "XP"
    }

    private var allMembers: [(member: GroupMember, groupName: String)] {
        viewModel.groups.flatMap { group in
            group.members.map { (member: $0, groupName: group.name) }
        }
    }

    private var sortedMembers: [(member: GroupMember, groupName: String)] {
        switch sortBy {
        case .hours:
            return allMembers.sorted { $0.member.weeklyMinutes > $1.member.weeklyMinutes }
        case .streak:
            return allMembers.sorted { $0.member.currentStreak > $1.member.currentStreak }
        case .xp:
            return allMembers.sorted { $0.member.xpPoints > $1.member.xpPoints }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                topThreePodium

                HStack(spacing: 4) {
                    ForEach(SortOption.allCases, id: \.self) { option in
                        Button {
                            withAnimation(.spring(duration: 0.25)) {
                                sortBy = option
                            }
                        } label: {
                            Text(option.rawValue)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(sortBy == option ? .white : .secondary)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 8)
                                .background(sortBy == option ? Color.orange : Color(.tertiarySystemFill))
                                .clipShape(Capsule())
                        }
                        .sensoryFeedback(.selection, trigger: sortBy)
                    }
                }
                .padding(.vertical, 12)

                List {
                    ForEach(Array(sortedMembers.enumerated()), id: \.element.member.id) { index, item in
                        HStack(spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.bold().monospacedDigit())
                                .foregroundStyle(index < 3 ? .orange : .secondary)
                                .frame(width: 28)

                            ZStack(alignment: .bottomTrailing) {
                                Text(item.member.avatarEmoji)
                                    .font(.title3)
                                    .frame(width: 36, height: 36)
                                    .background(Color(.tertiarySystemFill))
                                    .clipShape(Circle())

                                if item.member.isOnline {
                                    Circle()
                                        .fill(.green)
                                        .frame(width: 8, height: 8)
                                        .overlay { Circle().stroke(.white, lineWidth: 1.5) }
                                }
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 4) {
                                    Text(item.member.isCurrentUser ? "You" : item.member.name)
                                        .font(.subheadline.bold())
                                    if item.member.isCurrentUser {
                                        Text("(you)")
                                            .font(.caption2)
                                            .foregroundStyle(.orange)
                                    }
                                    Text("Lv.\(item.member.level)")
                                        .font(.system(size: 9).bold())
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(.orange.gradient)
                                        .clipShape(Capsule())
                                }
                                Text(item.groupName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                switch sortBy {
                                case .hours:
                                    Text(String(format: "%.1fh", item.member.weeklyHours))
                                        .font(.subheadline.bold())
                                case .streak:
                                    Text("\(item.member.currentStreak)d")
                                        .font(.subheadline.bold())
                                case .xp:
                                    Text("\(item.member.xpPoints) XP")
                                        .font(.subheadline.bold())
                                }
                                HStack(spacing: 2) {
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 8))
                                        .foregroundStyle(.orange)
                                    Text("\(item.member.currentStreak)")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .listRowBackground(
                            item.member.isCurrentUser
                            ? Color.orange.opacity(0.08)
                            : Color(.secondarySystemGroupedBackground)
                        )
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Global Leaderboard")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var topThreePodium: some View {
        let top = Array(sortedMembers.prefix(3))
        return HStack(alignment: .bottom, spacing: 12) {
            if top.count >= 2 {
                PodiumEntry(rank: 2, member: top[1].member, height: 70, color: Color(.systemGray4))
            }
            if top.count >= 1 {
                PodiumEntry(rank: 1, member: top[0].member, height: 100, color: .orange)
            }
            if top.count >= 3 {
                PodiumEntry(rank: 3, member: top[2].member, height: 50, color: Color.brown.opacity(0.6))
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 16)
        .padding(.bottom, 8)
    }
}

private struct PodiumEntry: View {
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
        VStack(spacing: 4) {
            Text(member.avatarEmoji)
                .font(.system(size: 24))
            Text(medal)
                .font(.body)
            Text(member.name.components(separatedBy: " ").first ?? member.name)
                .font(.caption.bold())
                .lineLimit(1)
            Text(String(format: "%.1fh", member.weeklyHours))
                .font(.caption2)
                .foregroundStyle(.secondary)
            RoundedRectangle(cornerRadius: 8)
                .fill(color.gradient)
                .frame(height: height)
                .overlay(alignment: .top) {
                    Text("#\(rank)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .padding(.top, 6)
                }
        }
        .frame(maxWidth: .infinity)
    }
}

private struct JoinByCodeSheet: View {
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var code: String = ""
    @State private var showError: Bool = false
    @State private var showSuccess: Bool = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "ticket.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.orange)

                    Text("Join with Invite Code")
                        .font(.title3.bold())

                    Text("Enter the 6-character code shared by your group")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 12)

                TextField("Enter code", text: $code)
                    .font(.title2.bold().monospaced())
                    .multilineTextAlignment(.center)
                    .textInputAutocapitalization(.characters)
                    .padding()
                    .background(Color(.tertiarySystemFill))
                    .clipShape(.rect(cornerRadius: 14))
                    .padding(.horizontal, 40)
                    .onChange(of: code) { _, newValue in
                        code = String(newValue.prefix(6))
                    }

                if showError {
                    Text("Invalid code or already joined")
                        .font(.caption)
                        .foregroundStyle(.red)
                }

                if showSuccess {
                    Label("Joined successfully!", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold())
                        .foregroundStyle(.green)
                }

                Button {
                    let success = viewModel.joinByCode(code)
                    if success {
                        showSuccess = true
                        showError = false
                        Task {
                            try? await Task.sleep(for: .seconds(1))
                            dismiss()
                        }
                    } else {
                        showError = true
                        showSuccess = false
                    }
                } label: {
                    Text("Join Group")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(code.count >= 4 ? Color.orange : Color(.tertiarySystemFill))
                        .clipShape(.rect(cornerRadius: 14))
                }
                .disabled(code.count < 4)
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

private struct CreateGroupSheet: View {
    @Bindable var viewModel: StudyGroupViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var description: String = ""
    @State private var selectedEmoji: String = "📚"
    @State private var selectedColor: String = "blue"
    @State private var weeklyGoalHours: Int = 5
    @State private var subject: String = "General"

    private let emojis = ["📚", "📐", "🔬", "💻", "🎨", "🎵", "🩺", "📖", "🧮", "🌍", "⚡", "🧠"]
    private let subjects = ["General", "Mathematics", "Science", "Literature", "Computer Science", "History", "Languages", "Art", "Music", "Biology", "Chemistry", "Physics"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Group Info") {
                    TextField("Group Name", text: $name)
                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)
                    Picker("Subject", selection: $subject) {
                        ForEach(subjects, id: \.self) { s in
                            Text(s).tag(s)
                        }
                    }
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(emojis, id: \.self) { emoji in
                            Button {
                                selectedEmoji = emoji
                            } label: {
                                Text(emoji)
                                    .font(.title2)
                                    .frame(width: 44, height: 44)
                                    .background(selectedEmoji == emoji ? Color.fromName(selectedColor).opacity(0.2) : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 10))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 10)
                                            .strokeBorder(selectedEmoji == emoji ? Color.fromName(selectedColor) : .clear, lineWidth: 2)
                                    )
                            }
                        }
                    }
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 6), spacing: 12) {
                        ForEach(Subject.availableColors, id: \.self) { color in
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(Color.fromName(color))
                                    .frame(width: 36, height: 36)
                                    .overlay(
                                        Circle()
                                            .strokeBorder(.white, lineWidth: selectedColor == color ? 3 : 0)
                                    )
                                    .shadow(color: selectedColor == color ? Color.fromName(color).opacity(0.5) : .clear, radius: 4)
                            }
                        }
                    }
                }

                Section("Weekly Goal") {
                    Stepper("\(weeklyGoalHours) hours per week", value: $weeklyGoalHours, in: 1...40)
                }
            }
            .navigationTitle("New Group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        viewModel.createGroup(
                            name: name,
                            description: description,
                            emoji: selectedEmoji,
                            colorName: selectedColor,
                            weeklyGoal: weeklyGoalHours * 60,
                            subject: subject
                        )
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                    .bold()
                }
            }
        }
    }
}
