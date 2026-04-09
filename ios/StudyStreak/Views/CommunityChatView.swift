import SwiftUI

struct CommunityChatView: View {
    @State private var viewModel = CommunityChatViewModel()
    @State private var selectedChannel: CommunityChannel?
    @State private var animateHeader: Bool = false
    @State private var showCreatePost: Bool = false
    @State private var showCreateChannel: Bool = false
    @State private var showOnlineUsers: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 0) {
                    communityHeader
                        .padding(.bottom, 20)

                    onlineNowSection
                        .padding(.bottom, 20)

                    if !viewModel.trendingChannels.isEmpty {
                        trendingSection
                            .padding(.bottom, 20)
                    }

                    categoryPicker
                        .padding(.bottom, 16)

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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showCreatePost = true
                        } label: {
                            Label("New Post", systemImage: "square.and.pencil")
                        }
                        Button {
                            showCreateChannel = true
                        } label: {
                            Label("New Channel", systemImage: "plus.bubble")
                        }
                    } label: {
                        Image(systemName: "plus.bubble.fill")
                            .symbolRenderingMode(.hierarchical)
                    }
                }
            }
            .sheet(isPresented: $showCreatePost) {
                CreatePostSheet(viewModel: viewModel)
            }
            .sheet(isPresented: $showCreateChannel) {
                CreateChannelSheet(viewModel: viewModel)
            }
            .onAppear {
                withAnimation(.spring(duration: 0.6)) {
                    animateHeader = true
                }
            }
        }
    }

    private var communityHeader: some View {
        VStack(spacing: 0) {
            ZStack {
                MeshGradient(
                    width: 3, height: 3,
                    points: [
                        [0, 0], [0.5, 0], [1, 0],
                        [0, 0.5], [0.5, 0.5], [1, 0.5],
                        [0, 1], [0.5, 1], [1, 1]
                    ],
                    colors: [
                        .blue.opacity(0.3), .purple.opacity(0.2), .indigo.opacity(0.3),
                        .cyan.opacity(0.2), .blue.opacity(0.25), .purple.opacity(0.2),
                        .indigo.opacity(0.15), .blue.opacity(0.2), .cyan.opacity(0.15)
                    ]
                )
                .frame(height: 140)
                .clipShape(.rect(cornerRadius: 20))

                VStack(spacing: 12) {
                    HStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Student Hub")
                                .font(.title2.bold())
                                .foregroundStyle(.primary)
                            HStack(spacing: 10) {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(.green)
                                        .frame(width: 7, height: 7)
                                        .shadow(color: .green.opacity(0.5), radius: 3)
                                    Text("\(viewModel.onlineUsersCount) online")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.green)
                                }
                                Text("·")
                                    .foregroundStyle(.tertiary)
                                Text("\(viewModel.totalMembers.formatted()) members")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                    }

                    HStack(spacing: 0) {
                        CommunityStatPill(icon: "number", value: "\(viewModel.channels.count)", label: "Channels", color: .blue)
                        CommunityStatPill(icon: "message.fill", value: "\(viewModel.totalUnread)", label: "Unread", color: .orange)
                        CommunityStatPill(icon: "person.2.fill", value: viewModel.totalMembers.formatted(.number.notation(.compactName)), label: "Students", color: .purple)
                        CommunityStatPill(icon: "circle.fill", value: "\(viewModel.onlineUsersCount)", label: "Online", color: .green)
                    }
                    .padding(.vertical, 10)
                    .background(.ultraThinMaterial)
                    .clipShape(.rect(cornerRadius: 14))
                }
                .padding(16)
            }
        }
        .padding(.horizontal)
        .opacity(animateHeader ? 1 : 0)
        .offset(y: animateHeader ? 0 : 12)
    }

    private var onlineNowSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Circle()
                    .fill(.green)
                    .frame(width: 6, height: 6)
                Text("Online Now")
                    .font(.subheadline.bold())
                Spacer()
                Button {
                    showOnlineUsers = true
                } label: {
                    Text("See All")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.blue)
                }
            }
            .padding(.horizontal)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    ForEach(viewModel.onlineUsers) { user in
                        VStack(spacing: 6) {
                            ZStack(alignment: .bottomTrailing) {
                                Text(user.emoji)
                                    .font(.title2)
                                    .frame(width: 50, height: 50)
                                    .background(
                                        LinearGradient(
                                            colors: [Color.fromName(user.colorName).opacity(0.15), Color.fromName(user.colorName).opacity(0.05)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .clipShape(Circle())

                                Circle()
                                    .fill(.green)
                                    .frame(width: 12, height: 12)
                                    .overlay(
                                        Circle().stroke(Color(.systemGroupedBackground), lineWidth: 2)
                                    )
                            }

                            Text(user.name.components(separatedBy: " ").first ?? user.name)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)

                            if let activity = user.activity {
                                Text(activity)
                                    .font(.system(size: 8).weight(.medium))
                                    .foregroundStyle(Color.fromName(user.colorName))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 2)
                                    .background(Color.fromName(user.colorName).opacity(0.1))
                                    .clipShape(Capsule())
                            }
                        }
                        .frame(width: 64)
                    }
                }
            }
            .contentMargins(.horizontal, 16)
        }
    }

    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .foregroundStyle(.orange)
                    .symbolEffect(.pulse, options: .repeating.speed(0.5))
                Text("Trending")
                    .font(.subheadline.bold())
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
                    icon: "square.grid.2x2",
                    isSelected: viewModel.selectedCategory == nil
                ) {
                    withAnimation(.spring(duration: 0.3)) {
                        viewModel.selectedCategory = nil
                    }
                }

                ForEach(CommunityChannel.ChannelCategory.allCases, id: \.self) { category in
                    CategoryChip(
                        title: category.rawValue,
                        icon: category.icon,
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
        LazyVStack(spacing: 6) {
            ForEach(viewModel.filteredChannels) { channel in
                Button {
                    selectedChannel = channel
                } label: {
                    ChannelRowView(channel: channel)
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact(weight: .light), trigger: selectedChannel?.id)
            }
        }
        .padding(.horizontal)
    }
}

private struct CommunityStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            HStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 8))
                    .foregroundStyle(color)
                Text(value)
                    .font(.caption2.bold().monospacedDigit())
            }
            Text(label)
                .font(.system(size: 8))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct TrendingChannelCard: View {
    let channel: CommunityChannel

    private var accentColor: Color {
        Color.fromName(channel.colorName)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Spacer()
                Image(systemName: channel.icon)
                    .font(.system(size: 40).weight(.ultraLight))
                    .foregroundStyle(accentColor.opacity(0.12))
                    .offset(x: 8, y: -4)
            }
            .frame(height: 30)

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: channel.icon)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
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
            .padding(.horizontal, 14)
            .padding(.bottom, 14)
        }
        .frame(width: 230)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct CategoryChip: View {
    let title: String
    let icon: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 11))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .foregroundStyle(isSelected ? .white : .secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(isSelected ? Color.blue : Color(.tertiarySystemFill))
            .clipShape(Capsule())
        }
    }
}

private struct CreatePostSheet: View {
    @Bindable var viewModel: CommunityChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var postText: String = ""
    @State private var selectedChannelId: UUID?
    @FocusState private var isTextFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Post to Channel")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(viewModel.channels) { channel in
                                    let isSelected = selectedChannelId == channel.id
                                    Button {
                                        selectedChannelId = channel.id
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: channel.icon)
                                                .font(.system(size: 11))
                                            Text(channel.name)
                                                .font(.subheadline.weight(.medium))
                                        }
                                        .foregroundStyle(isSelected ? .white : .primary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(isSelected ? Color.fromName(channel.colorName) : Color(.tertiarySystemFill))
                                        .clipShape(Capsule())
                                    }
                                }
                            }
                        }
                        .contentMargins(.horizontal, 0)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your Message")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        TextField("What's on your mind?", text: $postText, axis: .vertical)
                            .font(.body)
                            .lineLimit(3...10)
                            .padding(14)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 14))
                            .focused($isTextFocused)
                    }
                }
                .padding(20)

                Spacer()
            }
            .navigationTitle("New Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        guard let channelId = selectedChannelId else { return }
                        let trimmed = postText.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        viewModel.createPost(channelId: channelId, text: trimmed)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedChannelId == nil || postText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                if selectedChannelId == nil {
                    selectedChannelId = viewModel.channels.first?.id
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    isTextFocused = true
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
        .presentationContentInteraction(.scrolls)
    }
}

private struct CreateChannelSheet: View {
    @Bindable var viewModel: CommunityChatViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var channelName: String = ""
    @State private var channelDescription: String = ""
    @State private var selectedIcon: String = "bubble.left.fill"
    @State private var selectedColor: String = "blue"
    @State private var selectedCategory: CommunityChannel.ChannelCategory = .general

    private let iconOptions = [
        "bubble.left.fill", "book.fill", "lightbulb.fill", "flask.fill",
        "music.note", "paintbrush.fill", "gamecontroller.fill", "globe",
        "heart.fill", "star.fill", "bolt.fill", "leaf.fill",
        "graduationcap.fill", "laptopcomputer", "pencil.and.outline", "trophy.fill"
    ]

    private let colorOptions = [
        "blue", "purple", "orange", "green", "red", "pink", "teal", "indigo", "cyan", "yellow"
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Channel Name", text: $channelName)
                    TextField("Description", text: $channelDescription, axis: .vertical)
                        .lineLimit(2...4)
                }

                Section("Category") {
                    Picker("Category", selection: $selectedCategory) {
                        ForEach(CommunityChannel.ChannelCategory.allCases, id: \.self) { cat in
                            Label(cat.rawValue, systemImage: cat.icon)
                                .tag(cat)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                        ForEach(iconOptions, id: \.self) { icon in
                            let isSelected = selectedIcon == icon
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.body)
                                    .foregroundStyle(isSelected ? .white : .primary)
                                    .frame(width: 36, height: 36)
                                    .background(isSelected ? Color.fromName(selectedColor) : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                        }
                    }
                }

                Section("Color") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 10), spacing: 10) {
                        ForEach(colorOptions, id: \.self) { color in
                            let isSelected = selectedColor == color
                            Button {
                                selectedColor = color
                            } label: {
                                Circle()
                                    .fill(Color.fromName(color))
                                    .frame(width: 28, height: 28)
                                    .overlay {
                                        if isSelected {
                                            Circle()
                                                .strokeBorder(.white, lineWidth: 2.5)
                                        }
                                    }
                                    .shadow(color: isSelected ? Color.fromName(color).opacity(0.4) : .clear, radius: 4)
                            }
                        }
                    }
                }

                Section {
                    HStack(spacing: 14) {
                        Image(systemName: selectedIcon)
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Color.fromName(selectedColor).gradient)
                            .clipShape(.rect(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 3) {
                            Text(channelName.isEmpty ? "Channel Name" : channelName)
                                .font(.subheadline.bold())
                                .foregroundStyle(channelName.isEmpty ? .tertiary : .primary)
                            Text(channelDescription.isEmpty ? "Channel description" : channelDescription)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                    }
                } header: {
                    Text("Preview")
                }
            }
            .navigationTitle("New Channel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let name = channelName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let desc = channelDescription.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !name.isEmpty else { return }
                        viewModel.createChannel(
                            name: name,
                            description: desc.isEmpty ? "A new community channel" : desc,
                            icon: selectedIcon,
                            colorName: selectedColor,
                            category: selectedCategory
                        )
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(channelName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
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
                }

                Text(channel.lastMessagePreview)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                HStack(spacing: 10) {
                    Label("\(channel.memberCount)", systemImage: "person.2.fill")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)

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
                    .foregroundStyle(.quaternary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }
}
