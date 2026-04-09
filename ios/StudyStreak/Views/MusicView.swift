import SwiftUI
import MusicKit

struct MusicView: View {
    @State private var viewModel = MusicViewModel()
    @State private var showConnectionSheet: Bool = false
    @State private var showPlaylistDetail: StudyPlaylist?
    @State private var searchDebounceTask: Task<Void, Never>?
    @State private var selectedSpotifyPlaylist: SpotifyPlaylistResult?
    @State private var appearAnimation: Bool = false
    @State private var showAppleMusicPlaylistDetail: MusicPlaylistResult?
    @State private var showLibraryPlaylistDetail: AppleMusicLibraryPlaylist?
    @State private var showArtistDetail: AppleMusicLibraryArtist?
    @State private var selectedSpotifyCategoryForSheet: SpotifyCategoryResult?
    @State private var showAlbumDetail: AppleMusicLibraryAlbum?
    @State private var selectedSpotifyAlbum: SpotifyAlbumResult?

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                ScrollView {
                    VStack(spacing: 0) {
                        headerSection
                            .padding(.bottom, 20)

                        if !viewModel.hasAnyConnection && !viewModel.musicService.hasSpotifyCredentials && !viewModel.spotifyAuth.isAuthenticated {
                            connectBanner
                                .padding(.horizontal, 16)
                                .padding(.bottom, 20)
                        }

                        sourcePickerSection
                            .padding(.horizontal, 16)
                            .padding(.bottom, 24)

                        Group {
                            switch viewModel.searchSource {
                            case .curated:
                                curatedContent
                            case .appleMusic:
                                appleMusicContent
                            case .spotify:
                                spotifyContent
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, (viewModel.nowPlayingPlaylist != nil || viewModel.isPlayingMusic) ? 130 : 32)
                }
                .scrollIndicators(.hidden)

                if viewModel.isPlayingMusic || viewModel.nowPlayingPlaylist != nil || viewModel.spotifyPreviewPlayer.isLoading {
                    nowPlayingBar
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .background(Color(.systemBackground))
            .searchable(text: Bindable(viewModel).searchText, prompt: searchPrompt)
            .onChange(of: viewModel.searchText) { _, newValue in
                searchDebounceTask?.cancel()
                searchDebounceTask = Task {
                    try? await Task.sleep(for: .milliseconds(500))
                    guard !Task.isCancelled else { return }
                    await viewModel.performSearch()
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showConnectionSheet = true
                    } label: {
                        HStack(spacing: 5) {
                            if viewModel.isAppleMusicAuthorized {
                                Circle()
                                    .fill(.pink)
                                    .frame(width: 7, height: 7)
                            }
                            if viewModel.spotifyAuth.isAuthenticated || viewModel.musicService.hasSpotifyCredentials {
                                Circle()
                                    .fill(.green)
                                    .frame(width: 7, height: 7)
                            }
                            Image(systemName: "gearshape.fill")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .sheet(isPresented: $showConnectionSheet) {
                MusicConnectionSheet(viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $showPlaylistDetail) { playlist in
                PlaylistDetailSheet(playlist: playlist, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(item: $selectedSpotifyPlaylist) { playlist in
                SpotifyPlaylistDetailSheet(playlist: playlist, viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $viewModel.showNowPlayingSheet) {
                NowPlayingSheet(viewModel: viewModel)
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $showAppleMusicPlaylistDetail) { playlist in
                AppleMusicPlaylistDetailSheet(playlist: playlist, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $showLibraryPlaylistDetail) { playlist in
                LibraryPlaylistDetailSheet(playlist: playlist, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $showArtistDetail) { artist in
                ArtistDetailSheet(artist: artist, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $selectedSpotifyCategoryForSheet) { category in
                SpotifyCategoryDetailSheet(category: category, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $showAlbumDetail) { album in
                AlbumDetailSheet(album: album, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .sheet(item: $selectedSpotifyAlbum) { album in
                SpotifyAlbumDetailSheet(album: album, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .alert("Playback Error", isPresented: Bindable(viewModel).showPlaybackError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.playbackError ?? "An unknown error occurred")
            }
            .task {
                if viewModel.isAppleMusicAuthorized {
                    await viewModel.checkSubscription()
                    async let recs: () = viewModel.loadAppleMusicRecommendations()
                    async let lib: () = viewModel.loadAppleMusicLibrary()
                    _ = await (recs, lib)
                }
                if viewModel.spotifyAuth.isAuthenticated {
                    await viewModel.loadUserSpotifyData()
                }
                if viewModel.musicService.hasSpotifyCredentials || viewModel.spotifyAuth.isAuthenticated {
                    await viewModel.loadSpotifyPlaylists()
                    async let featured: () = viewModel.loadSpotifyFeatured()
                    async let releases: () = viewModel.loadSpotifyNewReleases()
                    async let categories: () = viewModel.loadSpotifyCategories()
                    _ = await (featured, releases, categories)
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.6)) {
                    appearAnimation = true
                }
            }
        }
    }

    private var searchPrompt: String {
        switch viewModel.searchSource {
        case .curated: return "Search curated playlists..."
        case .appleMusic: return "Search Apple Music..."
        case .spotify: return "Search Spotify..."
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .bottomLeading) {
                MeshGradient(width: 3, height: 3, points: [
                    [0.0, 0.0], [0.5, 0.0], [1.0, 0.0],
                    [0.0, 0.5], [0.5, 0.5], [1.0, 0.5],
                    [0.0, 1.0], [0.5, 1.0], [1.0, 1.0]
                ], colors: [
                    .indigo, .purple, .pink,
                    .purple.opacity(0.8), .orange.opacity(0.6), .green.opacity(0.5),
                    .blue.opacity(0.3), .purple.opacity(0.3), .indigo.opacity(0.4)
                ])
                .frame(height: 200)
                .overlay {
                    VStack {
                        Spacer()
                        LinearGradient(colors: [.clear, Color(.systemBackground)], startPoint: .top, endPoint: .bottom)
                            .frame(height: 60)
                    }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 10) {
                        Image(systemName: "waveform")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundStyle(.white)
                            .symbolEffect(.variableColor.iterative, options: .repeating)

                        Image(systemName: "headphones")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                    .padding(.bottom, 2)

                    Text("Study Music")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.white)

                    Text("Focus sounds & playlists")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
                .opacity(appearAnimation ? 1 : 0)
                .offset(y: appearAnimation ? 0 : 12)
            }
        }
    }

    // MARK: - Source Picker

    private var sourcePickerSection: some View {
        HStack(spacing: 6) {
            ForEach(MusicSearchSource.allCases, id: \.self) { source in
                let isActive = viewModel.searchSource == source
                Button {
                    withAnimation(.snappy(duration: 0.3)) {
                        viewModel.searchSource = source
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: iconForSource(source))
                            .font(.caption.weight(.medium))
                        Text(source.rawValue)
                            .font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(isActive ? .white : .secondary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(isActive ? colorForSource(source) : Color(.secondarySystemFill))
                    .clipShape(Capsule())
                }
                .sensoryFeedback(.selection, trigger: isActive)
            }
            Spacer()
        }
    }

    private func iconForSource(_ source: MusicSearchSource) -> String {
        switch source {
        case .curated: return "music.note.list"
        case .appleMusic: return "applelogo"
        case .spotify: return "waveform.circle.fill"
        }
    }

    private func colorForSource(_ source: MusicSearchSource) -> Color {
        switch source {
        case .curated: return .orange
        case .appleMusic: return .pink
        case .spotify: return .green
        }
    }

    // MARK: - Curated Content

    private var curatedContent: some View {
        VStack(spacing: 28) {
            if !viewModel.recentlyPlayed.isEmpty {
                recentSection
            }

            if !viewModel.spotifyPlaylists.isEmpty {
                spotifyDiscoverSection
            }

            if !viewModel.musicService.appleMusicRecommendations.isEmpty {
                appleMusicPicksSection
            }

            moodGridSection

            curatedPlaylistsSection
        }
    }

    // MARK: - Recently Played

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Text("Continue Listening")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(viewModel.recentlyPlayed) { playlist in
                        RecentCard(playlist: playlist) {
                            viewModel.playPlaylist(playlist)
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    // MARK: - Spotify Discover

    private var spotifyDiscoverSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "waveform.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Spotify Playlists")
                    .font(.headline)
                Spacer()
                if viewModel.isLoadingSpotifyPlaylists {
                    ProgressView()
                        .tint(.green)
                }
            }

            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(viewModel.spotifyPlaylists.prefix(10)) { playlist in
                        SpotifyDiscoverCard(playlist: playlist) {
                            selectedSpotifyPlaylist = playlist
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    // MARK: - Apple Music Picks

    private var appleMusicPicksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "applelogo")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.pink)
                Text("Apple Music")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(viewModel.musicService.appleMusicRecommendations) { playlist in
                        AppleMusicCard(playlist: playlist) {
                            showAppleMusicPlaylistDetail = playlist
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    // MARK: - Mood Grid

    private var moodGridSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "sparkles")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.purple)
                Text("Find Your Mood")
                    .font(.headline)
                Spacer()
                if viewModel.selectedCategory != nil {
                    Button {
                        withAnimation(.snappy) { viewModel.selectedCategory = nil }
                    } label: {
                        Text("Clear")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(PlaylistCategory.allCases, id: \.self) { category in
                    MoodTile(
                        category: category,
                        isSelected: viewModel.selectedCategory == category
                    ) {
                        withAnimation(.snappy) {
                            viewModel.selectedCategory = viewModel.selectedCategory == category ? nil : category
                        }
                    }
                }
            }
        }
    }

    // MARK: - Curated Playlists Grid

    private var curatedPlaylistsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(viewModel.selectedCategory?.rawValue ?? "All Playlists")
                        .font(.headline)
                    Text("\(viewModel.filteredPlaylists.count) playlists")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    withAnimation(.snappy) {
                        viewModel.showFavoritesOnly.toggle()
                    }
                } label: {
                    Image(systemName: viewModel.showFavoritesOnly ? "heart.fill" : "heart")
                        .font(.subheadline)
                        .foregroundStyle(viewModel.showFavoritesOnly ? .white : .secondary)
                        .frame(width: 36, height: 36)
                        .background(viewModel.showFavoritesOnly ? Color.pink : Color(.tertiarySystemFill))
                        .clipShape(Circle())
                }
                .sensoryFeedback(.selection, trigger: viewModel.showFavoritesOnly)
            }

            if viewModel.filteredPlaylists.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "music.note.list")
                        .font(.system(size: 36))
                        .foregroundStyle(.quaternary)
                    Text("No playlists found")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 14) {
                    ForEach(viewModel.filteredPlaylists) { playlist in
                        CuratedPlaylistCard(
                            playlist: playlist,
                            isFavorite: viewModel.isFavorite(playlist),
                            onPlay: { viewModel.playPlaylist(playlist) },
                            onFavorite: { viewModel.toggleFavorite(playlist) },
                            onDetail: { showPlaylistDetail = playlist }
                        )
                    }
                }
            }
        }
    }

    // MARK: - Apple Music Content

    private var appleMusicContent: some View {
        VStack(spacing: 16) {
            if !viewModel.isAppleMusicAuthorized {
                ServiceConnectPrompt(
                    icon: "applelogo",
                    title: "Apple Music",
                    subtitle: "Authorize access to search and play\nfrom the Apple Music catalog",
                    color: .pink,
                    buttonLabel: "Authorize",
                    buttonIcon: "lock.open.fill"
                ) {
                    Task { await viewModel.requestAppleMusicAccess() }
                }
            } else if viewModel.searchText.isEmpty {
                appleMusicBrowse
            } else if viewModel.musicService.isSearchingAppleMusic {
                SearchLoadingView(color: .pink)
            } else if viewModel.musicService.appleMusicSearchResults.isEmpty {
                EmptySearchResultView(service: "Apple Music")
            } else {
                appleMusicResults
            }
        }
    }

    private var appleMusicBrowse: some View {
        VStack(spacing: 20) {
            if viewModel.isAppleMusicAuthorized && !viewModel.hasAppleMusicSubscription {
                subscriptionBanner
            }

            if !viewModel.musicService.libraryRecentlyPlayed.isEmpty {
                libraryRecentlyPlayedSection
            }

            libraryBrowserSection

            appleMusicGenreChips

            if !viewModel.musicService.appleMusicRecommendations.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Label("For You", systemImage: "sparkles")
                        .font(.headline)
                        .foregroundStyle(.pink)

                    ForEach(viewModel.musicService.appleMusicRecommendations) { playlist in
                        AppleMusicListRow(playlist: playlist) {
                            showAppleMusicPlaylistDetail = playlist
                        }
                    }
                }
            }

            if viewModel.musicService.isLoadingLibrary {
                ProgressView()
                    .tint(.pink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            }

            SearchPromptView(icon: "magnifyingglass", title: "Search Apple Music", subtitle: "Find tracks, artists, and albums")
        }
    }

    private var libraryBrowserSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "square.stack.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.pink)
                Text("Your Library")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 6) {
                    ForEach(MusicViewModel.LibraryBrowseSection.allCases, id: \.self) { section in
                        let isActive = viewModel.libraryBrowseSection == section
                        Button {
                            withAnimation(.snappy(duration: 0.25)) {
                                viewModel.libraryBrowseSection = section
                            }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: libraryIconFor(section))
                                    .font(.caption2.weight(.medium))
                                Text(section.rawValue)
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(isActive ? .white : .secondary)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(isActive ? Color.pink : Color(.secondarySystemFill))
                            .clipShape(Capsule())
                        }
                        .sensoryFeedback(.selection, trigger: isActive)
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)

            Group {
                switch viewModel.libraryBrowseSection {
                case .playlists:
                    libraryPlaylistsGrid
                case .albums:
                    libraryAlbumsGrid
                case .songs:
                    librarySongsGrid
                case .artists:
                    libraryArtistsGrid
                }
            }
            .transition(.opacity.combined(with: .move(edge: .trailing)))
        }
    }

    private func libraryIconFor(_ section: MusicViewModel.LibraryBrowseSection) -> String {
        switch section {
        case .playlists: return "music.note.list"
        case .albums: return "square.stack"
        case .songs: return "music.note"
        case .artists: return "music.mic"
        }
    }

    private var libraryPlaylistsGrid: some View {
        Group {
            if viewModel.musicService.libraryPlaylists.isEmpty {
                libraryEmptyState(icon: "music.note.list", text: "No playlists in your library")
            } else {
                let items = viewModel.showAllLibraryPlaylists
                    ? viewModel.musicService.libraryPlaylists
                    : Array(viewModel.musicService.libraryPlaylists.prefix(6))

                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(items) { playlist in
                        LibraryPlaylistGridCard(playlist: playlist) {
                            showLibraryPlaylistDetail = playlist
                        }
                    }
                }

                if viewModel.musicService.libraryPlaylists.count > 6 {
                    seeAllButton(showing: viewModel.showAllLibraryPlaylists) {
                        withAnimation(.snappy) {
                            viewModel.showAllLibraryPlaylists.toggle()
                        }
                    }
                }
            }
        }
    }

    private var libraryAlbumsGrid: some View {
        Group {
            if viewModel.musicService.libraryRecentlyAdded.isEmpty {
                libraryEmptyState(icon: "square.stack", text: "No albums in your library")
            } else {
                let items = viewModel.showAllLibraryAlbums
                    ? viewModel.musicService.libraryRecentlyAdded
                    : Array(viewModel.musicService.libraryRecentlyAdded.prefix(6))

                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 12),
                    GridItem(.flexible(), spacing: 12)
                ], spacing: 12) {
                    ForEach(items) { album in
                        LibraryAlbumGridCard(album: album) {
                            showAlbumDetail = album
                        }
                    }
                }

                if viewModel.musicService.libraryRecentlyAdded.count > 6 {
                    seeAllButton(showing: viewModel.showAllLibraryAlbums) {
                        withAnimation(.snappy) {
                            viewModel.showAllLibraryAlbums.toggle()
                        }
                    }
                }
            }
        }
    }

    private var librarySongsGrid: some View {
        Group {
            if viewModel.musicService.isLoadingSongs {
                ProgressView()
                    .tint(.pink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else if viewModel.musicService.librarySongs.isEmpty {
                libraryEmptyState(icon: "music.note", text: "No songs in your library")
            } else {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        Button {
                            Task { await viewModel.playAllLibrarySongs(shuffle: false) }
                        } label: {
                            Label("Play All", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(.pink.gradient)
                                .clipShape(.rect(cornerRadius: 12))
                        }
                        .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.isPlayingMusic)

                        Button {
                            Task { await viewModel.playAllLibrarySongs(shuffle: true) }
                        } label: {
                            Label("Shuffle", systemImage: "shuffle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.pink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(.pink.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 12))
                        }
                        .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.isPlayingMusic)
                    }

                    Text("\(viewModel.musicService.librarySongs.count) songs")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    let items = viewModel.showAllLibrarySongs
                        ? viewModel.musicService.librarySongs
                        : Array(viewModel.musicService.librarySongs.prefix(15))

                    VStack(spacing: 2) {
                        ForEach(Array(items.enumerated()), id: \.element.id) { index, track in
                            LibrarySongRow(
                                index: index + 1,
                                track: track,
                                isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                                onTap: {
                                    Task { await viewModel.playAppleMusicTrack(track) }
                                }
                            )
                        }
                    }

                    if viewModel.musicService.librarySongs.count > 15 {
                        seeAllButton(showing: viewModel.showAllLibrarySongs) {
                            withAnimation(.snappy) {
                                viewModel.showAllLibrarySongs.toggle()
                            }
                        }
                    }
                }
            }
        }
    }

    private var libraryArtistsGrid: some View {
        Group {
            if viewModel.musicService.isLoadingArtists {
                ProgressView()
                    .tint(.pink)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 28)
            } else if viewModel.musicService.libraryArtists.isEmpty {
                libraryEmptyState(icon: "music.mic", text: "No artists in your library")
            } else {
                let items = viewModel.showAllLibraryArtists
                    ? viewModel.musicService.libraryArtists
                    : Array(viewModel.musicService.libraryArtists.prefix(8))

                LazyVGrid(columns: [
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14),
                    GridItem(.flexible(), spacing: 14)
                ], spacing: 16) {
                    ForEach(items) { artist in
                        LibraryArtistCard(artist: artist) {
                            showArtistDetail = artist
                        }
                    }
                }

                if viewModel.musicService.libraryArtists.count > 8 {
                    seeAllButton(showing: viewModel.showAllLibraryArtists) {
                        withAnimation(.snappy) {
                            viewModel.showAllLibraryArtists.toggle()
                        }
                    }
                }
            }
        }
    }

    private func libraryEmptyState(icon: String, text: String) -> some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 28))
                .foregroundStyle(.quaternary)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private func seeAllButton(showing: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(showing ? "Show Less" : "See All")
                    .font(.subheadline.weight(.semibold))
                Image(systemName: showing ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.bold))
            }
            .foregroundStyle(.pink)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(.pink.opacity(0.08))
            .clipShape(.rect(cornerRadius: 12))
        }
    }

    private var libraryRecentlyPlayedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "play.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.pink)
                Text("Recently Played")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(viewModel.musicService.libraryRecentlyPlayed.prefix(12)) { track in
                        Button {
                            Task { await viewModel.playAppleMusicTrack(track) }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                if let artworkURL = track.artworkURL, let url = URL(string: artworkURL) {
                                    Color(.tertiarySystemFill)
                                        .frame(width: 120, height: 120)
                                        .overlay {
                                            AsyncImage(url: url) { phase in
                                                if let image = phase.image {
                                                    image.resizable().aspectRatio(contentMode: .fill)
                                                }
                                            }
                                            .allowsHitTesting(false)
                                        }
                                        .clipShape(.rect(cornerRadius: 12))
                                } else {
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(.pink.opacity(0.15))
                                        .frame(width: 120, height: 120)
                                        .overlay {
                                            Image(systemName: "music.note")
                                                .font(.title2)
                                                .foregroundStyle(.pink)
                                        }
                                }
                                Text(track.title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.primary)
                                    .lineLimit(1)
                                Text(track.artist)
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            .frame(width: 120)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }



    private var appleMusicGenreChips: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quick Search", systemImage: "bolt.fill")
                .font(.headline)
                .foregroundStyle(.pink)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(AppleMusicGenreChip.studyGenres) { genre in
                        Button {
                            viewModel.searchText = genre.query
                            Task { await viewModel.performSearch() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: genre.icon)
                                    .font(.caption2.weight(.medium))
                                Text(genre.label)
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(.pink)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(.pink.opacity(0.1))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private var subscriptionBanner: some View {
        HStack(spacing: 12) {
            Image(systemName: "music.note.tv.fill")
                .font(.title2)
                .foregroundStyle(.pink)
                .frame(width: 44, height: 44)
                .background(.pink.opacity(0.12))
                .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 2) {
                Text("Apple Music Subscription")
                    .font(.subheadline.weight(.semibold))
                Text("Subscribe to play full tracks in-app")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "arrow.up.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.pink)
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var appleMusicResults: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(viewModel.musicService.appleMusicSearchResults.count) results")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(viewModel.musicService.appleMusicSearchResults) { track in
                TrackRow(
                    title: track.title,
                    artist: track.artist,
                    album: track.albumName,
                    artworkURL: track.artworkURL,
                    duration: track.formattedDuration,
                    accentColor: .pink,
                    isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                    onTap: {
                        Task { await viewModel.playSearchResultsStartingAt(track, from: viewModel.musicService.appleMusicSearchResults) }
                    }
                )
            }
        }
    }

    // MARK: - Spotify Content

    private var spotifyContent: some View {
        VStack(spacing: 16) {
            if !viewModel.musicService.hasSpotifyCredentials && !viewModel.spotifyAuth.isAuthenticated {
                spotifyConnectAccountPrompt
            } else if viewModel.searchText.isEmpty {
                spotifyBrowse
            } else if viewModel.musicService.isSearchingSpotify {
                SearchLoadingView(color: .green)
            } else if viewModel.musicService.spotifySearchResults.isEmpty {
                EmptySearchResultView(service: "Spotify")
            } else {
                spotifyResults
            }
        }
    }

    private var spotifyConnectAccountPrompt: some View {
        VStack(spacing: 0) {
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.11, green: 0.73, blue: 0.33), Color(red: 0.07, green: 0.5, blue: 0.22)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 140)
                .overlay {
                    HStack {
                        Spacer()
                        Image(systemName: "waveform")
                            .font(.system(size: 80, weight: .ultraLight))
                            .foregroundStyle(.white.opacity(0.12))
                            .rotationEffect(.degrees(-12))
                            .offset(x: 20, y: -10)
                    }
                }
                .clipped()

                VStack(spacing: 6) {
                    Image(systemName: "waveform.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
                    Text("Spotify")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                    Text("Your music, your way")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
            }

            VStack(spacing: 16) {
                VStack(spacing: 10) {
                    SpotifyFeatureRow(icon: "music.note.list", text: "Access your playlists & liked songs")
                    SpotifyFeatureRow(icon: "clock.fill", text: "See recently played & top tracks")
                    SpotifyFeatureRow(icon: "magnifyingglass", text: "Search the entire Spotify catalog")
                }

                Button {
                    Task { await viewModel.authenticateSpotify() }
                } label: {
                    HStack(spacing: 10) {
                        if viewModel.spotifyAuth.isAuthenticating {
                            ProgressView()
                                .tint(.white)
                        } else {
                            Image(systemName: "link.circle.fill")
                                .font(.body.weight(.semibold))
                        }
                        Text(viewModel.spotifyAuth.isAuthenticating ? "Connecting..." : "Continue with Spotify")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(Color(red: 0.11, green: 0.73, blue: 0.33))
                    .foregroundStyle(.white)
                    .clipShape(.rect(cornerRadius: 14))
                }
                .disabled(viewModel.spotifyAuth.isAuthenticating)
                .sensoryFeedback(.impact(weight: .medium), trigger: viewModel.spotifyAuth.isAuthenticating)

                if let error = viewModel.spotifyAuth.authError {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                        Text(error)
                            .font(.caption)
                    }
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                }

                Text("We'll never post without your permission")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            .padding(20)
            .background(Color(.secondarySystemGroupedBackground))
        }
        .clipShape(.rect(cornerRadius: 20))
    }

    private var spotifyBrowse: some View {
        VStack(spacing: 24) {
            if viewModel.spotifyAuth.isAuthenticated {
                spotifyUserAccountHeader
            }

            if viewModel.spotifyAuth.isAuthenticated && !viewModel.userSpotifyPlaylists.isEmpty {
                spotifyUserPlaylistsSection
            }

            if viewModel.spotifyAuth.isAuthenticated && !viewModel.userRecentlyPlayed.isEmpty {
                spotifyRecentlyPlayedSection
            }

            if viewModel.spotifyAuth.isAuthenticated && !viewModel.userTopTracks.isEmpty {
                spotifyTopTracksSection
            }

            if viewModel.spotifyAuth.isAuthenticated && !viewModel.userSavedTracks.isEmpty {
                spotifySavedTracksSection
            }

            if viewModel.spotifyAuth.isAuthenticated && (viewModel.isLoadingUserPlaylists || viewModel.isLoadingUserSavedTracks || viewModel.isLoadingUserRecentlyPlayed || viewModel.isLoadingUserTopTracks) {
                ProgressView()
                    .tint(.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }

            spotifyGenreChips

            if !viewModel.spotifyFeaturedPlaylists.isEmpty {
                spotifyFeaturedSection
            }

            if !viewModel.spotifyNewReleases.isEmpty {
                spotifyNewReleasesSection
            }

            if !viewModel.spotifyPlaylists.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 8) {
                        Image(systemName: "book.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.green)
                        Text("Study Playlists")
                            .font(.headline)
                        Spacer()
                    }

                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 14) {
                        ForEach(viewModel.spotifyPlaylists) { playlist in
                            SpotifyBrowseCard(playlist: playlist) {
                                selectedSpotifyPlaylist = playlist
                            }
                        }
                    }
                }
            }

            if !viewModel.spotifyCategories.isEmpty {
                spotifyCategoriesSection
            }

            if viewModel.isLoadingSpotifyFeatured || viewModel.isLoadingSpotifyNewReleases || viewModel.isLoadingSpotifyCategories {
                ProgressView()
                    .tint(.green)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
            }

            SearchPromptView(icon: "magnifyingglass", title: "Search Spotify", subtitle: "Find tracks from the Spotify catalog")
        }
    }

    private var spotifyUserAccountHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                if let avatarURL = viewModel.spotifyAuth.userProfile?.avatarURL, let url = URL(string: avatarURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 48, height: 48)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(Color(red: 0.11, green: 0.73, blue: 0.33).opacity(0.15))
                        .frame(width: 48, height: 48)
                        .overlay {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                                .foregroundStyle(Color(red: 0.11, green: 0.73, blue: 0.33))
                        }
                }

                Circle()
                    .fill(.green)
                    .frame(width: 12, height: 12)
                    .overlay {
                        Circle().stroke(Color(.secondarySystemGroupedBackground), lineWidth: 2)
                    }
                    .offset(x: 17, y: 17)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(viewModel.spotifyAuth.userProfile?.displayName ?? "Spotify User")
                        .font(.subheadline.weight(.semibold))
                    if viewModel.spotifyAuth.userProfile?.isPremium == true {
                        Text("PREMIUM")
                            .font(.system(size: 7, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color(red: 0.11, green: 0.73, blue: 0.33))
                            .clipShape(Capsule())
                    }
                }
                Text("Spotify · Connected")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                Task { await viewModel.loadUserSpotifyData() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Color(red: 0.11, green: 0.73, blue: 0.33))
                    .padding(8)
                    .background(Color(red: 0.11, green: 0.73, blue: 0.33).opacity(0.1))
                    .clipShape(Circle())
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var spotifyUserPlaylistsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "music.note.list")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Your Playlists")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.userSpotifyPlaylists.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(viewModel.userSpotifyPlaylists.prefix(15)) { playlist in
                        SpotifyDiscoverCard(playlist: playlist) {
                            selectedSpotifyPlaylist = playlist
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private var spotifyRecentlyPlayedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "clock.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Recently Played")
                    .font(.headline)
                Spacer()
            }

            ForEach(viewModel.userRecentlyPlayed.prefix(8)) { track in
                SpotifyTrackRow(
                    track: track,
                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: Array(viewModel.userRecentlyPlayed.prefix(8))) },
                    onOpen: { viewModel.openSpotifyTrack(track) }
                )
            }
        }
    }

    private var spotifyTopTracksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Text("Your Top Tracks")
                    .font(.headline)
                Spacer()
            }

            ForEach(viewModel.userTopTracks.prefix(10)) { track in
                SpotifyTrackRow(
                    track: track,
                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: Array(viewModel.userTopTracks.prefix(10))) },
                    onOpen: { viewModel.openSpotifyTrack(track) }
                )
            }
        }
    }

    private var spotifySavedTracksSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "heart.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Liked Songs")
                    .font(.headline)
                Spacer()
                Text("\(viewModel.userSavedTracks.count)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            ForEach(viewModel.userSavedTracks.prefix(10)) { track in
                SpotifyTrackRow(
                    track: track,
                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: Array(viewModel.userSavedTracks.prefix(10))) },
                    onOpen: { viewModel.openSpotifyTrack(track) }
                )
            }
        }
    }

    private var spotifyGenreChips: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quick Search", systemImage: "bolt.fill")
                .font(.headline)
                .foregroundStyle(.green)

            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(SpotifyGenreChip.genres) { genre in
                        Button {
                            viewModel.searchText = genre.query
                            Task { await viewModel.performSearch() }
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: genre.icon)
                                    .font(.caption2.weight(.medium))
                                Text(genre.label)
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(.green)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(.green.opacity(0.1))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private var spotifyFeaturedSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Featured")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(viewModel.spotifyFeaturedPlaylists) { playlist in
                        SpotifyDiscoverCard(playlist: playlist) {
                            selectedSpotifyPlaylist = playlist
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private var spotifyNewReleasesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "flame.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Text("New Releases")
                    .font(.headline)
                Spacer()
            }

            ScrollView(.horizontal) {
                HStack(spacing: 14) {
                    ForEach(viewModel.spotifyNewReleases) { album in
                        SpotifyNewReleaseCard(album: album) {
                            selectedSpotifyAlbum = album
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private var spotifyCategoriesSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: "square.grid.2x2.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.green)
                Text("Browse Categories")
                    .font(.headline)
                Spacer()
            }

            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10),
                GridItem(.flexible(), spacing: 10)
            ], spacing: 10) {
                ForEach(viewModel.spotifyCategories.prefix(12)) { category in
                    SpotifyCategoryTile(category: category) {
                        selectedSpotifyCategoryForSheet = category
                    }
                }
            }
        }
    }

    private var spotifyResults: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("\(viewModel.musicService.spotifySearchResults.count) results")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)

            ForEach(viewModel.musicService.spotifySearchResults) { track in
                SpotifyTrackRow(
                    track: track,
                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: viewModel.musicService.spotifySearchResults) },
                    onOpen: { viewModel.openSpotifyTrack(track) }
                )
            }
        }
    }

    // MARK: - Connect Banner

    private var connectBanner: some View {
        Button {
            showConnectionSheet = true
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(
                            LinearGradient(colors: [.green, .green.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                        .frame(width: 48, height: 48)

                    Image(systemName: "music.note.house.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Connect Music Services")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text("Link Apple Music or Spotify")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "arrow.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.green.opacity(0.5))
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Now Playing Bar

    private var nowPlayingBar: some View {
        VStack(spacing: 0) {
            if viewModel.spotifyPreviewPlayer.isLoading && !viewModel.currentTrackTitle.isEmpty {
                NowPlayingBarContent(
                    title: viewModel.currentTrackTitle,
                    subtitle: viewModel.currentArtistName,
                    artworkURL: viewModel.currentArtworkURL,
                    isPlaying: false,
                    isSpotifyPreview: true,
                    hasSpotifyQueue: !viewModel.spotifyQueue.isEmpty,
                    isLoading: true,
                    progress: 0,
                    sleepTimerActive: viewModel.isSleepTimerActive,
                    sleepTimerText: viewModel.formattedSleepTimer,
                    onPlayPause: { },
                    onSkipBack: { viewModel.skipBackward() },
                    onSkipForward: { viewModel.skipForward() },
                    onStop: { viewModel.stopPlayback() },
                    onTap: { viewModel.showNowPlayingSheet = true }
                )
            } else if viewModel.isPlayingMusic && !viewModel.currentTrackTitle.isEmpty {
                NowPlayingBarContent(
                    title: viewModel.currentTrackTitle,
                    subtitle: viewModel.currentArtistName,
                    artworkURL: viewModel.currentArtworkURL,
                    isPlaying: viewModel.isPlayingMusic,
                    isSpotifyPreview: viewModel.spotifyPreviewPlayer.currentTrackID != nil && !viewModel.isUsingSpotifyConnect,
                    hasSpotifyQueue: !viewModel.spotifyQueue.isEmpty || viewModel.isUsingSpotifyConnect,
                    isLoading: false,
                    progress: viewModel.currentProgress,
                    sleepTimerActive: viewModel.isSleepTimerActive,
                    sleepTimerText: viewModel.formattedSleepTimer,
                    onPlayPause: { viewModel.togglePlayPause() },
                    onSkipBack: { viewModel.skipBackward() },
                    onSkipForward: { viewModel.skipForward() },
                    onStop: { viewModel.stopPlayback() },
                    onTap: { viewModel.showNowPlayingSheet = true }
                )
            } else if let playing = viewModel.nowPlayingPlaylist {
                CuratedNowPlayingContent(playlist: playing) {
                    withAnimation(.snappy) { viewModel.nowPlayingPlaylist = nil }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }
}

// MARK: - Apple Music Genre Chip Model

nonisolated struct AppleMusicGenreChip: Identifiable, Sendable {
    let id: String
    let label: String
    let icon: String
    let query: String

    static let studyGenres: [AppleMusicGenreChip] = [
        AppleMusicGenreChip(id: "lofi", label: "Lo-Fi Beats", icon: "headphones", query: "lofi study beats"),
        AppleMusicGenreChip(id: "classical", label: "Classical", icon: "pianokeys", query: "classical study music"),
        AppleMusicGenreChip(id: "ambient", label: "Ambient", icon: "leaf.fill", query: "ambient nature sounds"),
        AppleMusicGenreChip(id: "jazz", label: "Jazz", icon: "music.quarternote.3", query: "jazz study cafe"),
        AppleMusicGenreChip(id: "piano", label: "Piano", icon: "pianokeys.inverse", query: "peaceful piano focus"),
        AppleMusicGenreChip(id: "electronic", label: "Electronic", icon: "waveform", query: "electronic focus music"),
        AppleMusicGenreChip(id: "rain", label: "Rain Sounds", icon: "cloud.rain.fill", query: "rain sounds relaxation"),
        AppleMusicGenreChip(id: "binaural", label: "Binaural", icon: "brain.head.profile.fill", query: "binaural beats focus"),
    ]
}

// MARK: - Subviews

private struct RecentCard: View {
    let playlist: StudyPlaylist
    let action: () -> Void

    private var color: Color { Color.fromName(playlist.category.gradientColors[0]) }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(colors: [color, color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
                    .frame(width: 44, height: 44)
                    .overlay {
                        Image(systemName: playlist.category.iconName)
                            .font(.body)
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 2) {
                    Text(playlist.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(playlist.category.mood)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.trailing, 14)
            .padding(.leading, 4)
            .padding(.vertical, 4)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct SpotifyFeatureRow: View {
    let icon: String
    let text: String

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color(red: 0.11, green: 0.73, blue: 0.33))
                .frame(width: 28, height: 28)
                .background(Color(red: 0.11, green: 0.73, blue: 0.33).opacity(0.1))
                .clipShape(Circle())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
        }
    }
}

private struct SpotifyDiscoverCard: View {
    let playlist: SpotifyPlaylistResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if let imageURL = playlist.imageURL, let url = URL(string: imageURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 160, height: 160)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } else {
                                    spotifyPlaceholder
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                } else {
                    spotifyPlaceholder
                        .frame(width: 160, height: 160)
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(playlist.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .frame(minHeight: 32, alignment: .top)

                    HStack(spacing: 4) {
                        Image(systemName: "waveform.circle.fill")
                            .font(.system(size: 9))
                            .foregroundStyle(.green)
                        Text("\(playlist.trackCount) tracks")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .frame(width: 160)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var spotifyPlaceholder: some View {
        LinearGradient(colors: [.green.opacity(0.5), .green.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(.white.opacity(0.7))
            }
    }
}

private struct AppleMusicCard: View {
    let playlist: MusicPlaylistResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                if let artworkURL = playlist.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 140, height: 140)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(LinearGradient(colors: [.pink.opacity(0.4), .pink.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 140, height: 140)
                        .overlay {
                            Image(systemName: "music.note.list")
                                .font(.system(size: 28))
                                .foregroundStyle(.pink)
                        }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(playlist.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    Text(playlist.curatorName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .frame(width: 140, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct AppleMusicListRow: View {
    let playlist: MusicPlaylistResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let artworkURL = playlist.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 52, height: 52)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 10))
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(.pink.opacity(0.15))
                        .frame(width: 52, height: 52)
                        .overlay {
                            Image(systemName: "music.note")
                                .foregroundStyle(.pink)
                        }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(playlist.name)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(1)
                    Text(playlist.curatorName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.quaternary)
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct MoodTile: View {
    let category: PlaylistCategory
    let isSelected: Bool
    let action: () -> Void

    private var color: Color { Color.fromName(category.gradientColors[0]) }

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: category.iconName)
                    .font(.system(size: 18))
                    .foregroundStyle(isSelected ? .white : color)
                Text(category.mood)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(isSelected ? .white : .primary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(isSelected ? AnyShapeStyle(color.gradient) : AnyShapeStyle(Color(.tertiarySystemFill)))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}

private struct CuratedPlaylistCard: View {
    let playlist: StudyPlaylist
    let isFavorite: Bool
    let onPlay: () -> Void
    let onFavorite: () -> Void
    let onDetail: () -> Void

    private var primaryColor: Color { Color.fromName(playlist.category.gradientColors[0]) }
    private var secondaryColor: Color { Color.fromName(playlist.category.gradientColors[1]) }

    var body: some View {
        Button(action: onPlay) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    LinearGradient(
                        colors: [primaryColor.opacity(0.8), secondaryColor.opacity(0.5)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(height: 95)
                    .overlay {
                        Image(systemName: playlist.category.iconName)
                            .font(.system(size: 32))
                            .foregroundStyle(.white.opacity(0.85))
                            .allowsHitTesting(false)
                    }

                    Button(action: onFavorite) {
                        Image(systemName: isFavorite ? "heart.fill" : "heart")
                            .font(.caption)
                            .foregroundStyle(isFavorite ? .pink : .white.opacity(0.8))
                            .padding(6)
                            .background(.ultraThinMaterial)
                            .clipShape(Circle())
                    }
                    .padding(8)
                }

                VStack(alignment: .leading, spacing: 5) {
                    Text(playlist.name)
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(1)

                    Text(playlist.description)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .frame(minHeight: 26, alignment: .top)

                    HStack(spacing: 4) {
                        Image(systemName: "music.note")
                            .font(.system(size: 9))
                        Text("\(playlist.trackCount)")
                        Text("·")
                        Text(playlist.formattedDuration)
                    }
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                }
                .padding(10)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .contextMenu {
            Button(action: onPlay) {
                Label("Play Now", systemImage: "play.fill")
            }
            Button(action: onFavorite) {
                Label(isFavorite ? "Unfavorite" : "Favorite", systemImage: isFavorite ? "heart.slash" : "heart")
            }
            Button(action: onDetail) {
                Label("Details", systemImage: "info.circle")
            }
        }
    }
}

private struct TrackRow: View {
    let title: String
    let artist: String
    let album: String
    let artworkURL: String?
    let duration: String
    let accentColor: Color
    let isPlaying: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if let artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 50, height: 50)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 8))
                        .overlay {
                            if isPlaying {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(.black.opacity(0.3))
                                    .overlay {
                                        Image(systemName: "waveform")
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .symbolEffect(.variableColor.iterative, options: .repeating)
                                    }
                            }
                        }
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(accentColor.opacity(0.15))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "music.note")
                                .foregroundStyle(accentColor)
                        }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isPlaying ? accentColor : .primary)
                        .lineLimit(1)
                    Text(artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(duration)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.tertiary)
                    Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.title3)
                        .foregroundStyle(accentColor)
                        .contentTransition(.symbolEffect(.replace))
                }
            }
            .padding(10)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct SpotifyTrackRow: View {
    let track: SpotifyTrackResult
    let isPlaying: Bool
    let progress: Double
    let onPlay: () -> Void
    let onOpen: () -> Void

    private var hasPreview: Bool { track.previewURL != nil && !(track.previewURL?.isEmpty ?? true) }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if let artworkURL = track.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 50, height: 50)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 8))
                        .overlay {
                            if isPlaying {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(.black.opacity(0.3))
                                    .overlay {
                                        Image(systemName: "waveform")
                                            .font(.caption)
                                            .foregroundStyle(.white)
                                            .symbolEffect(.variableColor.iterative, options: .repeating)
                                    }
                            }
                        }
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.green.opacity(0.15))
                        .frame(width: 50, height: 50)
                        .overlay {
                            Image(systemName: "waveform")
                                .foregroundStyle(.green)
                        }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(track.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isPlaying ? .green : .primary)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        Text(track.artist)
                            .lineLimit(1)
                        if hasPreview {
                            Text("· Preview")
                                .foregroundStyle(.green)
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Spacer()

                HStack(spacing: 10) {
                    Button(action: onPlay) {
                        Image(systemName: isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.green)
                            .contentTransition(.symbolEffect(.replace))
                    }

                    Button(action: onOpen) {
                        Image(systemName: "arrow.up.right.circle")
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(10)

            if isPlaying && progress > 0 {
                GeometryReader { geo in
                    Capsule()
                        .fill(.green.gradient)
                        .frame(width: geo.size.width * progress, height: 3)
                }
                .frame(height: 3)
                .padding(.horizontal, 10)
                .padding(.bottom, 6)
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .overlay(
            isPlaying ? RoundedRectangle(cornerRadius: 14).strokeBorder(.green.opacity(0.25), lineWidth: 1) : nil
        )
    }
}

private struct SpotifyBrowseCard: View {
    let playlist: SpotifyPlaylistResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if let imageURL = playlist.imageURL, let url = URL(string: imageURL) {
                    Color(.tertiarySystemFill)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                } else {
                    LinearGradient(colors: [.green.opacity(0.5), .green.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(systemName: "waveform.circle.fill")
                                .font(.system(size: 28))
                                .foregroundStyle(.white)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(playlist.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                    HStack(spacing: 4) {
                        Text(playlist.ownerName)
                        Text("·")
                        Text("\(playlist.trackCount) tracks")
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                .padding(10)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Now Playing Bar Content

private struct NowPlayingBarContent: View {
    let title: String
    let subtitle: String
    let artworkURL: String?
    let isPlaying: Bool
    let isSpotifyPreview: Bool
    var hasSpotifyQueue: Bool = false
    var isLoading: Bool = false
    let progress: Double?
    let sleepTimerActive: Bool
    let sleepTimerText: String
    let onPlayPause: () -> Void
    let onSkipBack: () -> Void
    let onSkipForward: () -> Void
    let onStop: () -> Void
    var onTap: (() -> Void)? = nil

    private var showSkipControls: Bool {
        !isSpotifyPreview || hasSpotifyQueue
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    onTap?()
                } label: {
                    HStack(spacing: 12) {
                        ZStack {
                            if let artworkURL, let url = URL(string: artworkURL) {
                                Color(.tertiarySystemFill)
                                    .frame(width: 48, height: 48)
                                    .overlay {
                                        AsyncImage(url: url) { phase in
                                            if let image = phase.image {
                                                image.resizable().aspectRatio(contentMode: .fill)
                                            }
                                        }
                                        .allowsHitTesting(false)
                                    }
                                    .clipShape(.rect(cornerRadius: 12))
                            } else {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.purple.gradient)
                                    .frame(width: 48, height: 48)
                                    .overlay {
                                        Image(systemName: "music.note")
                                            .foregroundStyle(.white)
                                    }
                            }

                            if isLoading {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.black.opacity(0.3))
                                    .frame(width: 48, height: 48)
                                    .overlay {
                                        ProgressView()
                                            .tint(.white)
                                            .scaleEffect(0.7)
                                    }
                            } else if isPlaying {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(.black.opacity(0.15))
                                    .frame(width: 48, height: 48)
                                    .overlay {
                                        EqualizerBars()
                                    }
                            }
                        }

                        VStack(alignment: .leading, spacing: 2) {
                            Text(title)
                                .font(.subheadline.bold())
                                .lineLimit(1)
                            HStack(spacing: 4) {
                                if isLoading {
                                    Text("Loading...")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                } else {
                                    Text(subtitle)
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                if isSpotifyPreview && !isLoading {
                                    Text("· Preview")
                                        .font(.caption2)
                                        .foregroundStyle(.green)
                                }
                                if sleepTimerActive {
                                    HStack(spacing: 2) {
                                        Image(systemName: "moon.fill")
                                            .font(.system(size: 8))
                                        Text(sleepTimerText)
                                            .font(.caption2.monospacedDigit())
                                    }
                                    .foregroundStyle(.indigo)
                                }
                            }
                        }
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                HStack(spacing: 14) {
                    if showSkipControls {
                        Button(action: onSkipBack) {
                            Image(systemName: "backward.fill")
                                .font(.caption.weight(.bold))
                        }
                    }

                    if isLoading {
                        ProgressView()
                            .tint(.primary)
                    } else {
                        Button(action: onPlayPause) {
                            Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                                .font(.title3)
                                .contentTransition(.symbolEffect(.replace))
                        }
                    }

                    if showSkipControls {
                        Button(action: onSkipForward) {
                            Image(systemName: "forward.fill")
                                .font(.caption.weight(.bold))
                        }
                    }

                    if isSpotifyPreview && !hasSpotifyQueue {
                        Button(action: onStop) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Button(action: onStop) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.body)
                                .foregroundStyle(.quaternary)
                        }
                    }
                }
                .foregroundStyle(.primary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)

            if let progress, progress > 0 {
                GeometryReader { geo in
                    Capsule()
                        .fill(isSpotifyPreview ? Color.green.gradient : Color.pink.gradient)
                        .frame(width: geo.size.width * min(progress, 1.0), height: 3)
                        .animation(.linear(duration: 0.5), value: progress)
                }
                .frame(height: 3)
                .padding(.horizontal, 14)
                .padding(.bottom, 8)
            }
        }
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 22))
        .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
    }
}

private struct EqualizerBars: View {
    @State private var animate: Bool = false

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<3, id: \.self) { i in
                Capsule()
                    .fill(.white)
                    .frame(width: 3, height: animate ? CGFloat.random(in: 8...18) : 4)
                    .animation(
                        .easeInOut(duration: Double.random(in: 0.3...0.6))
                            .repeatForever(autoreverses: true)
                            .delay(Double(i) * 0.15),
                        value: animate
                    )
            }
        }
        .onAppear { animate = true }
    }
}

private struct CuratedNowPlayingContent: View {
    let playlist: StudyPlaylist
    let onDismiss: () -> Void

    private var color: Color { Color.fromName(playlist.category.gradientColors[0]) }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(colors: [color, color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: playlist.category.iconName)
                        .font(.body)
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 2) {
                Text(playlist.name)
                    .font(.subheadline.bold())
                    .lineLimit(1)
                Text("Now Playing")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Image(systemName: "waveform")
                .font(.subheadline)
                .foregroundStyle(color)
                .symbolEffect(.variableColor.iterative, options: .repeating)

            Button(action: onDismiss) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 22))
        .shadow(color: .black.opacity(0.1), radius: 16, y: 6)
    }
}

// MARK: - Now Playing Sheet (Full)

private struct NowPlayingSheet: View {
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var artworkScale: CGFloat = 0.8
    @State private var showSleepTimerPicker: Bool = false

    private var isAppleMusic: Bool { viewModel.isAppleMusicSource }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Spacer()

                artworkSection
                    .padding(.bottom, 28)

                trackInfoSection
                    .padding(.bottom, 24)

                progressSection
                    .padding(.horizontal, 28)
                    .padding(.bottom, 20)

                controlsSection
                    .padding(.horizontal, 28)
                    .padding(.bottom, 20)

                bottomActionsSection
                    .padding(.horizontal, 28)
                    .padding(.bottom, 12)

                if isAppleMusic && viewModel.musicService.queueTrackCount > 1 {
                    HStack(spacing: 6) {
                        Image(systemName: "list.bullet")
                            .font(.caption2)
                        Text("\(viewModel.musicService.queueTrackCount) tracks in queue")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 8)
                } else if isSpotifyPreviewActive && !viewModel.spotifyQueue.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: "list.bullet")
                            .font(.caption2)
                        Text("\(viewModel.spotifyQueueIndex + 1) of \(viewModel.spotifyQueue.count) previews")
                            .font(.caption)
                    }
                    .foregroundStyle(.green.opacity(0.7))
                    .padding(.bottom, 8)
                }

                Spacer()
            }
            .padding(.horizontal)
            .background {
                if let artworkURL = viewModel.currentArtworkURL, let url = URL(string: artworkURL) {
                    AsyncImage(url: url) { phase in
                        if let image = phase.image {
                            image.resizable().aspectRatio(contentMode: .fill)
                                .blur(radius: 80)
                                .opacity(0.3)
                                .scaleEffect(1.2)
                        }
                    }
                    .allowsHitTesting(false)
                    .ignoresSafeArea()
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.down.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .sheet(isPresented: $showSleepTimerPicker) {
                SleepTimerSheet(viewModel: viewModel)
                    .presentationDetents([.medium])
            }
            .onAppear {
                withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
                    artworkScale = 1.0
                }
            }
        }
    }

    private var artworkSection: some View {
        Group {
            if let artworkURL = viewModel.currentArtworkURL, let url = URL(string: artworkURL) {
                Color(.tertiarySystemFill)
                    .frame(width: 300, height: 300)
                    .overlay {
                        AsyncImage(url: url) { phase in
                            if let image = phase.image {
                                image.resizable().aspectRatio(contentMode: .fill)
                            }
                        }
                        .allowsHitTesting(false)
                    }
                    .clipShape(.rect(cornerRadius: 24))
                    .shadow(color: .black.opacity(0.3), radius: 40, y: 12)
                    .scaleEffect(artworkScale)
                    .scaleEffect(viewModel.isPlayingMusic ? 1.0 : 0.92)
                    .animation(.spring(response: 0.5, dampingFraction: 0.7), value: viewModel.isPlayingMusic)
            } else {
                RoundedRectangle(cornerRadius: 24)
                    .fill(
                        MeshGradient(width: 2, height: 2, points: [
                            [0, 0], [1, 0],
                            [0, 1], [1, 1]
                        ], colors: [
                            .purple, .pink,
                            .indigo, .orange
                        ])
                    )
                    .frame(width: 300, height: 300)
                    .overlay {
                        Image(systemName: "music.note")
                            .font(.system(size: 64))
                            .foregroundStyle(.white.opacity(0.6))
                    }
                    .shadow(color: .black.opacity(0.2), radius: 40, y: 12)
                    .scaleEffect(artworkScale)
            }
        }
    }

    private var trackInfoSection: some View {
        VStack(spacing: 6) {
            Text(viewModel.currentTrackTitle)
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .lineLimit(2)

            Text(viewModel.currentArtistName)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if !viewModel.currentAlbumName.isEmpty {
                Text(viewModel.currentAlbumName)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var isSpotifyPreviewActive: Bool {
        viewModel.spotifyPreviewPlayer.hasTrack && !viewModel.isUsingSpotifyConnect
    }

    private var isSpotifyConnectActive: Bool {
        viewModel.isUsingSpotifyConnect
    }

    private var progressSection: some View {
        VStack(spacing: 6) {
            Slider(
                value: Binding(
                    get: { viewModel.currentProgress },
                    set: { viewModel.seekTo($0) }
                ),
                in: 0...1
            )
            .tint(isSpotifyPreviewActive || isSpotifyConnectActive ? .green : .pink)

            HStack {
                Text(viewModel.formattedCurrentTime)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                Spacer()
                if isSpotifyPreviewActive {
                    Text("Preview")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.green.opacity(0.12))
                        .clipShape(Capsule())
                } else if isSpotifyConnectActive {
                    Text("Spotify Connect")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.green.opacity(0.12))
                        .clipShape(Capsule())
                }
                Text(viewModel.formattedTotalDuration)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var controlsSection: some View {
        HStack(spacing: 36) {
            Button {
                viewModel.skipBackward()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.title2)
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: UUID())

            Button {
                viewModel.togglePlayPause()
            } label: {
                Image(systemName: viewModel.isPlayingMusic ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 60))
                    .foregroundStyle(isSpotifyPreviewActive ? .green : .primary)
                    .contentTransition(.symbolEffect(.replace))
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.isPlayingMusic)

            Button {
                viewModel.skipForward()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.title2)
            }
            .sensoryFeedback(.impact(flexibility: .soft), trigger: UUID())
        }
        .foregroundStyle(.primary)
    }

    private var bottomActionsSection: some View {
        HStack(spacing: 28) {
            if isAppleMusic {
                Button {
                    viewModel.toggleShuffle()
                } label: {
                    Image(systemName: "shuffle")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(viewModel.musicService.shuffleMode == .off ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.pink))
                }
                .sensoryFeedback(.selection, trigger: viewModel.musicService.shuffleMode)

                Button {
                    viewModel.toggleRepeat()
                } label: {
                    Image(systemName: repeatIcon)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(viewModel.musicService.repeatMode == .none ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.pink))
                }
                .sensoryFeedback(.selection, trigger: viewModel.musicService.repeatMode)
            }

            if isSpotifyPreviewActive && !viewModel.spotifyQueue.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "list.bullet")
                        .font(.caption2)
                    Text("\(viewModel.spotifyQueueIndex + 1)/\(viewModel.spotifyQueue.count)")
                        .font(.caption2.monospacedDigit().weight(.semibold))
                }
                .foregroundStyle(.green)
            }

            Button {
                showSleepTimerPicker = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: viewModel.isSleepTimerActive ? "moon.fill" : "moon.zzz")
                        .font(.subheadline.weight(.medium))
                    if viewModel.isSleepTimerActive {
                        Text(viewModel.formattedSleepTimer)
                            .font(.caption2.monospacedDigit().weight(.semibold))
                    }
                }
                .foregroundStyle(viewModel.isSleepTimerActive ? AnyShapeStyle(Color.indigo) : AnyShapeStyle(.secondary))
            }
            .sensoryFeedback(.selection, trigger: viewModel.isSleepTimerActive)

            Button {
                viewModel.stopPlayback()
                dismiss()
            } label: {
                Image(systemName: "stop.circle")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var repeatIcon: String {
        switch viewModel.musicService.repeatMode {
        case .one: return "repeat.1"
        default: return "repeat"
        }
    }
}

// MARK: - Sleep Timer Sheet

private struct SleepTimerSheet: View {
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(.indigo.gradient.opacity(0.15))
                        .frame(width: 72, height: 72)
                    Image(systemName: "moon.zzz.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.indigo)
                }
                .padding(.top, 8)

                VStack(spacing: 4) {
                    Text("Sleep Timer")
                        .font(.title3.bold())
                    Text("Music will fade out after the timer ends")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if viewModel.isSleepTimerActive {
                    VStack(spacing: 12) {
                        Text(viewModel.formattedSleepTimer)
                            .font(.system(size: 44, weight: .light, design: .rounded).monospacedDigit())
                            .foregroundStyle(.indigo)

                        Button {
                            viewModel.cancelSleepTimer()
                            dismiss()
                        } label: {
                            Text("Cancel Timer")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.red)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(.red.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                } else {
                    LazyVGrid(columns: [
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12),
                        GridItem(.flexible(), spacing: 12)
                    ], spacing: 12) {
                        ForEach(MusicViewModel.sleepTimerOptions, id: \.self) { minutes in
                            Button {
                                viewModel.startSleepTimer(minutes: minutes)
                                dismiss()
                            } label: {
                                VStack(spacing: 4) {
                                    Text("\(minutes)")
                                        .font(.title2.bold())
                                    Text("min")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(.rect(cornerRadius: 16))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal)
                }

                Spacer()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Apple Music Playlist Detail Sheet

private struct AppleMusicPlaylistDetailSheet: View {
    let playlist: MusicPlaylistResult
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let artworkURL = playlist.artworkURL, let url = URL(string: artworkURL) {
                        Color(.tertiarySystemFill)
                            .frame(height: 200)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .padding(.horizontal)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(LinearGradient(colors: [.pink.opacity(0.6), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(height: 200)
                            .overlay {
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal)
                    }

                    VStack(spacing: 8) {
                        Text(playlist.name)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text(playlist.curatorName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if !playlist.description.isEmpty {
                            Text(playlist.description)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        Task {
                            await viewModel.playAppleMusicPlaylist(playlist)
                            dismiss()
                        }
                    } label: {
                        Label("Play All", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.pink.gradient)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)

                    if viewModel.isLoadingPlaylistTracks {
                        ProgressView()
                            .tint(.pink)
                            .padding(.vertical, 20)
                    } else if !viewModel.appleMusicPlaylistTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(viewModel.appleMusicPlaylistTracks.count) tracks")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal)

                            ForEach(viewModel.appleMusicPlaylistTracks) { track in
                                TrackRow(
                                    title: track.title,
                                    artist: track.artist,
                                    album: track.albumName,
                                    artworkURL: track.artworkURL,
                                    duration: track.formattedDuration,
                                    accentColor: .pink,
                                    isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                                    onTap: {
                                        Task { await viewModel.playAppleMusicTrack(track) }
                                    }
                                )
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadAppleMusicPlaylistTracks(playlist)
            }
        }
    }
}

private struct LibraryPlaylistGridCard: View {
    let playlist: AppleMusicLibraryPlaylist
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if let artworkURL = playlist.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                } else {
                    LinearGradient(colors: [.pink.opacity(0.5), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(systemName: "music.note.list")
                                .font(.system(size: 28))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(playlist.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .frame(minHeight: 30, alignment: .top)

                    HStack(spacing: 4) {
                        Image(systemName: "music.note.list")
                            .font(.system(size: 8))
                            .foregroundStyle(.pink)
                        if let count = playlist.trackCount {
                            Text("\(count) tracks")
                        } else {
                            Text(playlist.curatorName)
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct LibraryAlbumGridCard: View {
    let album: AppleMusicLibraryAlbum
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if let artworkURL = album.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                } else {
                    LinearGradient(colors: [.pink.opacity(0.4), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(systemName: "square.stack")
                                .font(.system(size: 28))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(album.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(album.artistName)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct LibraryArtistCard: View {
    let artist: AppleMusicLibraryArtist
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                if let artworkURL = artist.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(Circle())
                } else {
                    Circle()
                        .fill(LinearGradient(colors: [.pink.opacity(0.4), .purple.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(systemName: "music.mic")
                                .font(.title3)
                                .foregroundStyle(.white.opacity(0.7))
                        }
                }

                Text(artist.name)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct ArtistDetailSheet: View {
    let artist: AppleMusicLibraryArtist
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let artworkURL = artist.artworkURL, let url = URL(string: artworkURL) {
                        Color(.tertiarySystemFill)
                            .frame(width: 160, height: 160)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(LinearGradient(colors: [.pink.opacity(0.5), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 160, height: 160)
                            .overlay {
                                Image(systemName: "music.mic")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                    }

                    Text(artist.name)
                        .font(.title2.bold())

                    if viewModel.isLoadingArtistSongs {
                        ProgressView()
                            .tint(.pink)
                            .padding(.vertical, 20)
                    } else if !viewModel.artistTopSongs.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Top Songs")
                                .font(.headline)
                                .padding(.horizontal)

                            ForEach(viewModel.artistTopSongs) { track in
                                TrackRow(
                                    title: track.title,
                                    artist: track.artist,
                                    album: track.albumName,
                                    artworkURL: track.artworkURL,
                                    duration: track.formattedDuration,
                                    accentColor: .pink,
                                    isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                                    onTap: {
                                        Task { await viewModel.playAppleMusicTrack(track) }
                                    }
                                )
                                .padding(.horizontal)
                            }
                        }
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "music.note")
                                .font(.title2)
                                .foregroundStyle(.quaternary)
                            Text("No top songs available")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 20)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Artist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadArtistTopSongs(artist)
            }
        }
    }
}

private struct LibraryPlaylistDetailSheet: View {
    let playlist: AppleMusicLibraryPlaylist
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let artworkURL = playlist.artworkURL, let url = URL(string: artworkURL) {
                        Color(.tertiarySystemFill)
                            .frame(height: 200)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .padding(.horizontal)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(LinearGradient(colors: [.pink.opacity(0.6), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(height: 200)
                            .overlay {
                                Image(systemName: "music.note.list")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal)
                    }

                    VStack(spacing: 8) {
                        Text(playlist.name)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text(playlist.curatorName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        if let count = playlist.trackCount {
                            Text("\(count) tracks")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.horizontal)

                    Button {
                        Task {
                            await viewModel.playLibraryPlaylist(playlist)
                            dismiss()
                        }
                    } label: {
                        Label("Play All", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.pink.gradient)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)

                    if viewModel.isLoadingLibraryPlaylistTracks {
                        ProgressView()
                            .tint(.pink)
                            .padding(.vertical, 20)
                    } else if !viewModel.libraryPlaylistTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(viewModel.libraryPlaylistTracks.count) tracks")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal)

                            ForEach(viewModel.libraryPlaylistTracks) { track in
                                TrackRow(
                                    title: track.title,
                                    artist: track.artist,
                                    album: track.albumName,
                                    artworkURL: track.artworkURL,
                                    duration: track.formattedDuration,
                                    accentColor: .pink,
                                    isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                                    onTap: {
                                        Task { await viewModel.playAppleMusicTrack(track) }
                                    }
                                )
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadLibraryPlaylistTracks(playlist)
            }
        }
    }
}

private struct ServiceConnectPrompt: View {
    let icon: String
    let title: String
    let subtitle: String
    let color: Color
    let buttonLabel: String
    let buttonIcon: String
    let action: () -> Void

    var body: some View {
        VStack(spacing: 18) {
            ZStack {
                Circle()
                    .fill(color.gradient.opacity(0.15))
                    .frame(width: 72, height: 72)
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(color)
            }

            VStack(spacing: 6) {
                Text("Connect \(title)")
                    .font(.title3.bold())
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: action) {
                Label(buttonLabel, systemImage: buttonIcon)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(color.gradient)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

private struct SearchLoadingView: View {
    let color: Color

    var body: some View {
        VStack(spacing: 14) {
            ProgressView()
                .tint(color)
            Text("Searching...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 56)
    }
}

private struct EmptySearchResultView: View {
    let service: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "music.note.list")
                .font(.system(size: 36))
                .foregroundStyle(.quaternary)
            Text("No results on \(service)")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text("Try a different search term")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

private struct SearchPromptView: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(.quaternary)
            Text(title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
    }
}

// MARK: - Spotify Playlist Detail Sheet

private struct SpotifyPlaylistDetailSheet: View {
    let playlist: SpotifyPlaylistResult
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let imageURL = playlist.imageURL, let url = URL(string: imageURL) {
                        Color(.tertiarySystemFill)
                            .frame(height: 200)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .shadow(color: .green.opacity(0.2), radius: 20, y: 8)
                            .padding(.horizontal)
                    } else {
                        LinearGradient(colors: [.green.opacity(0.6), .green.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            .frame(height: 200)
                            .overlay {
                                Image(systemName: "waveform.circle.fill")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .padding(.horizontal)
                    }

                    VStack(spacing: 6) {
                        Text(playlist.name)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        HStack(spacing: 8) {
                            Text(playlist.ownerName)
                            Text("·")
                            Text("\(playlist.trackCount) tracks")
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                        if !playlist.description.isEmpty {
                            Text(playlist.description)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .multilineTextAlignment(.center)
                                .lineLimit(3)
                        }
                    }
                    .padding(.horizontal)

                    HStack(spacing: 12) {
                        Button {
                            let tracks = viewModel.spotifyPlaylistTracks
                            guard let firstTrack = tracks.first else { return }
                            viewModel.playSpotifyTrackFromQueue(firstTrack, queue: tracks)
                        } label: {
                            Label("Play Previews", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.green.gradient)
                                .clipShape(.rect(cornerRadius: 14))
                        }
                        .disabled(viewModel.spotifyPlaylistTracks.isEmpty)
                        .opacity(viewModel.spotifyPlaylistTracks.isEmpty ? 0.5 : 1)

                        Button {
                            viewModel.openSpotifyPlaylist(playlist)
                            dismiss()
                        } label: {
                            Image(systemName: "arrow.up.right.circle.fill")
                                .font(.title3)
                                .foregroundStyle(.green)
                                .frame(width: 48, height: 48)
                                .background(.green.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    }
                    .padding(.horizontal)

                    if viewModel.isLoadingSpotifyPlaylistTracks {
                        ProgressView()
                            .tint(.green)
                            .padding(.vertical, 20)
                    } else if !viewModel.spotifyPlaylistTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(viewModel.spotifyPlaylistTracks.count) tracks")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal)

                            ForEach(viewModel.spotifyPlaylistTracks) { track in
                                SpotifyTrackRow(
                                    track: track,
                                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: viewModel.spotifyPlaylistTracks) },
                                    onOpen: { viewModel.openSpotifyTrack(track) }
                                )
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Playlist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadSpotifyPlaylistTracks(playlist)
            }
        }
    }
}

// MARK: - Playlist Detail Sheet

private struct PlaylistDetailSheet: View {
    let playlist: StudyPlaylist
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    private var primaryColor: Color { Color.fromName(playlist.category.gradientColors[0]) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                LinearGradient(
                    colors: [
                        primaryColor.opacity(0.8),
                        Color.fromName(playlist.category.gradientColors[1]).opacity(0.5)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 140)
                .overlay {
                    VStack(spacing: 8) {
                        Image(systemName: playlist.category.iconName)
                            .font(.system(size: 40))
                            .foregroundStyle(.white)
                        Text(playlist.category.mood)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.8))
                    }
                    .allowsHitTesting(false)
                }
                .clipShape(.rect(cornerRadius: 20))
                .padding(.horizontal)

                VStack(spacing: 6) {
                    Text(playlist.name)
                        .font(.title3.bold())
                    Text(playlist.description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }
                .padding(.horizontal)

                HStack(spacing: 24) {
                    StatPill(value: "\(playlist.trackCount)", label: "Tracks")
                    StatPill(value: playlist.formattedDuration, label: "Duration")
                    StatPill(value: playlist.category.mood, label: "Mood")
                }

                HStack(spacing: 12) {
                    if playlist.appleMusicURL != nil && viewModel.isAppleMusicAuthorized {
                        Button {
                            viewModel.openInAppleMusic(playlist)
                            dismiss()
                        } label: {
                            Label("Apple Music", systemImage: "applelogo")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.pink.gradient)
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    }

                    if playlist.spotifyURL != nil && viewModel.isSpotifyConnected {
                        Button {
                            viewModel.openInSpotify(playlist)
                            dismiss()
                        } label: {
                            Label("Spotify", systemImage: "waveform.circle.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.green.gradient)
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    }

                    if !viewModel.hasAnyConnection {
                        Button {
                            viewModel.playPlaylist(playlist)
                            dismiss()
                        } label: {
                            Label("Open Playlist", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(primaryColor.gradient)
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    }
                }
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top, 8)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct StatPill: View {
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.subheadline.bold())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }
}

// MARK: - Music Connection Sheet

private struct MusicConnectionSheet: View {
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 10) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(colors: [.green, .blue, .purple], startPoint: .topLeading, endPoint: .bottomTrailing)
                                )
                                .frame(width: 64, height: 64)

                            Image(systemName: "music.note.house.fill")
                                .font(.system(size: 26))
                                .foregroundStyle(.white)
                        }

                        Text("Music Services")
                            .font(.title2.bold())
                        Text("Connect your accounts to play\nstudy playlists directly.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    VStack(spacing: 12) {
                        MusicServiceRow(
                            icon: "applelogo",
                            name: "Apple Music",
                            description: viewModel.isAppleMusicAuthorized
                                ? (viewModel.hasAppleMusicSubscription ? "Connected · Search & play" : "Connected")
                                : "Search & play from catalog",
                            color: .pink,
                            isConnected: viewModel.isAppleMusicAuthorized,
                            isPreferred: viewModel.preferredService == .appleMusic && viewModel.isAppleMusicAuthorized,
                            actionLabel: viewModel.isAppleMusicAuthorized ? "Connected" : "Connect"
                        ) {
                            if !viewModel.isAppleMusicAuthorized {
                                Task { await viewModel.requestAppleMusicAccess() }
                            } else {
                                viewModel.setPreferredService(.appleMusic)
                            }
                        }

                        MusicServiceRow(
                            icon: "waveform.circle.fill",
                            name: "Spotify",
                            description: viewModel.spotifyAuth.isAuthenticated
                                ? "Connected · \(viewModel.spotifyAuth.userProfile?.displayName ?? "Your account")\(viewModel.spotifyAuth.userProfile?.isPremium == true ? " · Premium" : "")"
                                : "Playlists, liked songs & personalized music",
                            color: Color(red: 0.11, green: 0.73, blue: 0.33),
                            isConnected: viewModel.spotifyAuth.isAuthenticated,
                            isPreferred: viewModel.preferredService == .spotify,
                            actionLabel: viewModel.spotifyAuth.isAuthenticated ? "Disconnect" : "Connect"
                        ) {
                            if viewModel.spotifyAuth.isAuthenticated {
                                viewModel.disconnectSpotify()
                            } else {
                                Task { await viewModel.authenticateSpotify() }
                            }
                        }
                    }

                    if viewModel.hasAnyConnection {
                        VStack(alignment: .leading, spacing: 10) {
                            Label("Default Service", systemImage: "star.circle.fill")
                                .font(.subheadline.bold())
                                .foregroundStyle(.secondary)

                            Picker("Preferred Service", selection: Binding(
                                get: { viewModel.preferredService },
                                set: { viewModel.setPreferredService($0) }
                            )) {
                                if viewModel.isAppleMusicAuthorized {
                                    Text("Apple Music").tag(MusicServiceType.appleMusic)
                                }
                                if viewModel.isSpotifyConnected {
                                    Text("Spotify").tag(MusicServiceType.spotify)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .padding(14)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 14))
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Music Services")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

private struct LibrarySongRow: View {
    let index: Int
    let track: MusicTrackResult
    let isPlaying: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if isPlaying {
                    Image(systemName: "waveform")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.pink)
                        .symbolEffect(.variableColor.iterative, options: .repeating)
                        .frame(width: 24)
                } else {
                    Text("\(index)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                        .frame(width: 24)
                }

                if let artworkURL = track.artworkURL, let url = URL(string: artworkURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 44, height: 44)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 8))
                } else {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.pink.opacity(0.1))
                        .frame(width: 44, height: 44)
                        .overlay {
                            Image(systemName: "music.note")
                                .font(.caption)
                                .foregroundStyle(.pink)
                        }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(track.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(isPlaying ? .pink : .primary)
                        .lineLimit(1)
                    Text(track.artist)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Text(track.formattedDuration)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)

                Image(systemName: "ellipsis")
                    .font(.caption)
                    .foregroundStyle(.quaternary)
            }
            .padding(.vertical, 8)
            .padding(.horizontal, 10)
            .background(
                isPlaying ? Color.pink.opacity(0.06) : Color.clear
            )
            .clipShape(.rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
    }
}

private struct SpotifyNewReleaseCard: View {
    let album: SpotifyAlbumResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 0) {
                if let imageURL = album.imageURL, let url = URL(string: imageURL) {
                    Color(.tertiarySystemFill)
                        .frame(width: 150, height: 150)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                } else {
                                    spotifyPlaceholder
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                } else {
                    spotifyPlaceholder
                        .frame(width: 150, height: 150)
                        .clipShape(.rect(cornerRadii: .init(topLeading: 14, bottomLeading: 0, bottomTrailing: 0, topTrailing: 14)))
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(album.name)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .frame(minHeight: 32, alignment: .top)

                    Text(album.artist)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
            }
            .frame(width: 150)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private var spotifyPlaceholder: some View {
        LinearGradient(colors: [.orange.opacity(0.5), .orange.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                Image(systemName: "music.note")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.7))
            }
    }
}

private struct SpotifyCategoryTile: View {
    let category: SpotifyCategoryResult
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 6) {
                if let iconURL = category.iconURL, let url = URL(string: iconURL) {
                    Color(.tertiarySystemFill)
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            AsyncImage(url: url) { phase in
                                if let image = phase.image {
                                    image.resizable().aspectRatio(contentMode: .fill)
                                }
                            }
                            .allowsHitTesting(false)
                        }
                        .clipShape(.rect(cornerRadius: 12))
                } else {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.green.opacity(0.15))
                        .aspectRatio(1, contentMode: .fit)
                        .overlay {
                            Image(systemName: "music.note.list")
                                .font(.title3)
                                .foregroundStyle(.green)
                        }
                }

                Text(category.name)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct SpotifyCategoryDetailSheet: View {
    let category: SpotifyCategoryResult
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlaylist: SpotifyPlaylistResult?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let iconURL = category.iconURL, let url = URL(string: iconURL) {
                        Color(.tertiarySystemFill)
                            .frame(height: 160)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .padding(.horizontal)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(LinearGradient(colors: [.green.opacity(0.6), .green.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(height: 160)
                            .overlay {
                                Image(systemName: "square.grid.2x2.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.white)
                            }
                            .padding(.horizontal)
                    }

                    Text(category.name)
                        .font(.title3.bold())

                    if viewModel.isLoadingSpotifyCategoryPlaylists {
                        ProgressView()
                            .tint(.green)
                            .padding(.vertical, 20)
                    } else if !viewModel.spotifyCategoryPlaylists.isEmpty {
                        LazyVGrid(columns: [
                            GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)
                        ], spacing: 14) {
                            ForEach(viewModel.spotifyCategoryPlaylists) { playlist in
                                SpotifyBrowseCard(playlist: playlist) {
                                    selectedPlaylist = playlist
                                }
                            }
                        }
                        .padding(.horizontal)
                    } else {
                        VStack(spacing: 10) {
                            Image(systemName: "music.note.list")
                                .font(.system(size: 32))
                                .foregroundStyle(.quaternary)
                            Text("No playlists found")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 32)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Category")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $selectedPlaylist) { playlist in
                SpotifyPlaylistDetailSheet(playlist: playlist, viewModel: viewModel)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
            .task {
                await viewModel.loadSpotifyCategoryPlaylists(category)
            }
        }
    }
}

nonisolated struct SpotifyGenreChip: Identifiable, Sendable {
    let id: String
    let label: String
    let icon: String
    let query: String

    static let genres: [SpotifyGenreChip] = [
        SpotifyGenreChip(id: "s_lofi", label: "Lo-Fi", icon: "headphones", query: "lofi hip hop beats"),
        SpotifyGenreChip(id: "s_study", label: "Study", icon: "book.fill", query: "study music focus"),
        SpotifyGenreChip(id: "s_chill", label: "Chill", icon: "leaf.fill", query: "chill vibes relaxing"),
        SpotifyGenreChip(id: "s_piano", label: "Piano", icon: "pianokeys", query: "piano instrumental calm"),
        SpotifyGenreChip(id: "s_jazz", label: "Jazz", icon: "music.quarternote.3", query: "jazz cafe smooth"),
        SpotifyGenreChip(id: "s_ambient", label: "Ambient", icon: "cloud.fill", query: "ambient soundscape"),
        SpotifyGenreChip(id: "s_classical", label: "Classical", icon: "pianokeys.inverse", query: "classical focus study"),
        SpotifyGenreChip(id: "s_rain", label: "Rain", icon: "cloud.rain.fill", query: "rain sounds sleep"),
        SpotifyGenreChip(id: "s_edm", label: "EDM", icon: "waveform", query: "edm electronic dance"),
        SpotifyGenreChip(id: "s_indie", label: "Indie", icon: "guitars.fill", query: "indie chill acoustic"),
    ]
}

private struct AlbumDetailSheet: View {
    let album: AppleMusicLibraryAlbum
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let artworkURL = album.artworkURL, let url = URL(string: artworkURL) {
                        Color(.tertiarySystemFill)
                            .frame(width: 220, height: 220)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .shadow(color: .black.opacity(0.2), radius: 20, y: 8)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(LinearGradient(colors: [.pink.opacity(0.6), .purple.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 220, height: 220)
                            .overlay {
                                Image(systemName: "square.stack")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                    }

                    VStack(spacing: 6) {
                        Text(album.title)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text(album.artistName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        Text("\(album.trackCount) tracks")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal)

                    HStack(spacing: 12) {
                        Button {
                            Task {
                                await viewModel.playLibraryAlbum(album)
                                dismiss()
                            }
                        } label: {
                            Label("Play", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.pink.gradient)
                                .clipShape(.rect(cornerRadius: 14))
                        }

                        Button {
                            Task {
                                await viewModel.playLibraryAlbum(album)
                                viewModel.musicService.toggleShuffle()
                                dismiss()
                            }
                        } label: {
                            Label("Shuffle", systemImage: "shuffle")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(.pink)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.pink.opacity(0.12))
                                .clipShape(.rect(cornerRadius: 14))
                        }
                    }
                    .padding(.horizontal)

                    if viewModel.isLoadingAlbumTracks {
                        ProgressView()
                            .tint(.pink)
                            .padding(.vertical, 20)
                    } else if !viewModel.albumDetailTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 2) {
                            ForEach(Array(viewModel.albumDetailTracks.enumerated()), id: \.element.id) { index, track in
                                LibrarySongRow(
                                    index: index + 1,
                                    track: track,
                                    isPlaying: viewModel.isPlayingMusic && viewModel.currentTrackTitle == track.title && viewModel.isAppleMusicSource,
                                    onTap: {
                                        Task { await viewModel.playAlbumTrack(track, in: album) }
                                    }
                                )
                            }
                        }
                        .padding(.horizontal)
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadAlbumTracks(album)
            }
        }
    }
}

private struct SpotifyAlbumDetailSheet: View {
    let album: SpotifyAlbumResult
    let viewModel: MusicViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let imageURL = album.imageURL, let url = URL(string: imageURL) {
                        Color(.tertiarySystemFill)
                            .frame(width: 220, height: 220)
                            .overlay {
                                AsyncImage(url: url) { phase in
                                    if let image = phase.image {
                                        image.resizable().aspectRatio(contentMode: .fill)
                                    }
                                }
                                .allowsHitTesting(false)
                            }
                            .clipShape(.rect(cornerRadius: 20))
                            .shadow(color: .green.opacity(0.2), radius: 20, y: 8)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(LinearGradient(colors: [.green.opacity(0.6), .green.opacity(0.3)], startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 220, height: 220)
                            .overlay {
                                Image(systemName: "square.stack")
                                    .font(.system(size: 48))
                                    .foregroundStyle(.white)
                            }
                    }

                    VStack(spacing: 6) {
                        Text(album.name)
                            .font(.title3.bold())
                            .multilineTextAlignment(.center)

                        Text(album.artist)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            Text("\(album.totalTracks) tracks")
                            if let date = album.releaseDate {
                                Text("·")
                                Text(date)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                    }
                    .padding(.horizontal)

                    Button {
                        viewModel.openSpotifyAlbum(album)
                        dismiss()
                    } label: {
                        Label("Open in Spotify", systemImage: "arrow.up.right.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.green.gradient)
                            .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal)

                    if viewModel.isLoadingSpotifyAlbumTracks {
                        ProgressView()
                            .tint(.green)
                            .padding(.vertical, 20)
                    } else if !viewModel.spotifyAlbumTracks.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("\(viewModel.spotifyAlbumTracks.count) tracks")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .padding(.horizontal)

                            ForEach(viewModel.spotifyAlbumTracks) { track in
                                SpotifyTrackRow(
                                    track: track,
                                    isPlaying: viewModel.spotifyPreviewPlayer.currentTrackID == track.id && viewModel.spotifyPreviewPlayer.isPlaying,
                                    progress: viewModel.spotifyPreviewPlayer.currentTrackID == track.id ? viewModel.spotifyPreviewPlayer.playbackProgress : 0,
                                    onPlay: { viewModel.playSpotifyTrackFromQueue(track, queue: viewModel.spotifyAlbumTracks) },
                                    onOpen: { viewModel.openSpotifyTrack(track) }
                                )
                                .padding(.horizontal)
                            }
                        }
                    }
                }
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .navigationTitle("Album")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .task {
                await viewModel.loadSpotifyAlbumTracks(album)
            }
        }
    }
}

private struct MusicServiceRow: View {
    let icon: String
    let name: String
    let description: String
    let color: Color
    let isConnected: Bool
    let isPreferred: Bool
    let actionLabel: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 12)
                .fill(color.gradient)
                .frame(width: 48, height: 48)
                .overlay {
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(name)
                        .font(.subheadline.bold())
                    if isPreferred {
                        Text("DEFAULT")
                            .font(.system(size: 8, weight: .heavy))
                            .foregroundStyle(color)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(color.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button(action: action) {
                Text(actionLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isConnected ? AnyShapeStyle(.secondary) : AnyShapeStyle(.white))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(isConnected ? Color(.tertiarySystemFill) : color)
                    .clipShape(Capsule())
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(isPreferred ? color.opacity(0.3) : .clear, lineWidth: 1.5)
        )
    }
}
