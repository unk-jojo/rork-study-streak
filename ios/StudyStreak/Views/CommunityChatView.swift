import SwiftUI

struct CommunityChatView: View {
    @State private var viewModel = CommunityChatViewModel()
    @State private var selectedChannel: CommunityChannel?
    @State private var animateHeader: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    communityHeader
                    trendingSection
                    categoryPicker
                    channelsList
                }
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Community")
            .navigationBarTitleDisplayMode(.large)
            .searchable(text: $viewModel.searchText, prompt: "Search channels")
            .navigationDestination(item: $selectedChannel) { channel in
                CommunityChannelView(channel: channel, viewModel: viewModel)
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6)) {
                    animateHeader = true
                }
            }
        }
    }

    private var communityHeader: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Student Community")
                        .font(.title3.bold())
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(.green)
                                .frame(width: 7, height: 7)
                            Text("\(viewModel.onlineUsersCount) online")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                        Text("·")
                            .foregroundStyle(.tertiary)
                        Text("\(viewModel.totalMembers) members")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()

                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [.orange.opacity(0.2), .pink.opacity(0.15)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 52, height: 52)
                    Image(systemName: "bubble.left.and.bubble.right.fill")
                        .font(.title3)
                        .foregroundStyle(.orange)
                }
            }

            HStack(spacing: 0) {
                CommunityStatItem(icon: "number", value: "\(viewModel.channels.count)", label: "Channels", color: .blue)
                CommunityStatDivider()
                CommunityStatItem(icon: "person.2.fill", value: "\(viewModel.totalMembers)", label: "Students", color: .purple)
                CommunityStatDivider()
                CommunityStatItem(icon: "message.fill", value: "\(viewModel.totalUnread)", label: "Unread", color: .orange)
                CommunityStatDivider()
                CommunityStatItem(icon: "circle.fill", value: "\(viewModel.onlineUsersCount)", label: "Online", color: .green)
            }
            .padding(.vertical, 12)
            .background(Color(.tertiarySystemFill).opacity(0.5))
            .clipShape(.rect(cornerRadius: 14))
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal)
        .opacity(animateHeader ? 1 : 0)
        .offset(y: animateHeader ? 0 : 12)
    }

    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                Text("Trending")
                    .font(.title3.bold())
                Spacer()
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(viewModel.trendingChannels) { channel in
                        Button {
                            selectedChannel = channel
                        } label: {
                            TrendingChannelCard(channel: channel)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .contentMargins(.horizontal, 16)
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                CategoryChip(
                    title: "All",
                    isSelected: viewModel.selectedCategory == nil
                ) {
                    withAnimation(.spring(duration: 0.3)) {
                        viewModel.selectedCategory = nil
                    }
                }

                ForEach(CommunityChannel.ChannelCategory.allCases, id: \.self) { category in
                    CategoryChip(
                        title: category.rawValue,
                        isSelected: viewModel.selectedCategory == category
                    ) {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.selectedCategory = category
                        }
                    }
                }
            }
        }
        .contentMargins(.horizontal, 16)
        .sensoryFeedback(.selection, trigger: viewModel.selectedCategory)
    }

    private var channelsList: some View {
        LazyVStack(spacing: 8) {
            ForEach(viewModel.filteredChannels) { channel in
                Button {
                    selectedChannel = channel
                } label: {
                    ChannelRowView(channel: channel)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal)
    }
}

private struct CommunityStatItem: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 3) {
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

private struct CommunityStatDivider: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 1)
            .fill(Color(.separator).opacity(0.3))
            .frame(width: 1, height: 24)
    }
}

private struct TrendingChannelCard: View {
    let channel: CommunityChannel

    private var accentColor: Color {
        Color.fromName(channel.colorName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: channel.icon)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(accentColor.gradient)
                    .clipShape(.rect(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 2) {
                    Text(channel.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 8))
                        Text("\(channel.memberCount)")
                            .font(.caption2)
                    }
                    .foregroundStyle(.secondary)
                }
            }

            Text(channel.lastMessagePreview)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                if channel.unreadCount > 0 {
                    Text("\(channel.unreadCount) new")
                        .font(.system(size: 10).bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(accentColor)
                        .clipShape(Capsule())
                }
                Spacer()
                Text(channel.lastMessageTime, style: .relative)
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .frame(width: 220)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isSelected ? .white : .secondary)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(isSelected ? Color.orange : Color(.tertiarySystemFill))
                .clipShape(Capsule())
        }
    }
}

private struct ChannelRowView: View {
    let channel: CommunityChannel

    private var accentColor: Color {
        Color.fromName(channel.colorName)
    }

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: channel.icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(accentColor.gradient)
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(channel.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)

                    if channel.isPinned {
                        Image(systemName: "pin.fill")
                            .font(.system(size: 8))
                            .foregroundStyle(.orange)
                            .rotationEffect(.degrees(45))
                    }

                    Text(channel.category.rawValue)
                        .font(.system(size: 9).weight(.medium))
                        .foregroundStyle(accentColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(accentColor.opacity(0.1))
                        .clipShape(Capsule())
                }

                Text(channel.lastMessagePreview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    Label("\(channel.memberCount)", systemImage: "person.2.fill")
                        .font(.caption2)
                        .foregroundStyle(.secondary)

                    Text(channel.lastMessageTime, style: .relative)
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 6) {
                if channel.unreadCount > 0 {
                    Text("\(channel.unreadCount)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .frame(minWidth: 20)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(accentColor)
                        .clipShape(Capsule())
                }

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}
