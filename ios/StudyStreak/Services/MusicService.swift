import Foundation
import UIKit
import MusicKit
import AVFoundation
import Combine

@Observable
class MusicService {
    var appleMusicSearchResults: [MusicTrackResult] = []
    var spotifySearchResults: [SpotifyTrackResult] = []
    var appleMusicRecommendations: [MusicPlaylistResult] = []
    var libraryPlaylists: [AppleMusicLibraryPlaylist] = []
    var libraryRecentlyPlayed: [MusicTrackResult] = []
    var libraryRecentlyAdded: [AppleMusicLibraryAlbum] = []
    var librarySongs: [MusicTrackResult] = []
    var libraryArtists: [AppleMusicLibraryArtist] = []
    var isLoadingSongs: Bool = false
    var isLoadingArtists: Bool = false
    var isSearchingAppleMusic: Bool = false
    var isSearchingSpotify: Bool = false
    var isLoadingRecommendations: Bool = false
    var isLoadingLibrary: Bool = false
    var spotifyAccessToken: String?
    var spotifyTokenExpiry: Date?
    var lastPlaybackError: String?

    var currentPlaybackTime: TimeInterval = 0
    var currentTrackDuration: TimeInterval = 0
    var playbackProgress: Double = 0
    var appleMusicPlaybackStatus: MusicKit.MusicPlayer.PlaybackStatus = .stopped
    var shuffleMode: MusicKit.MusicPlayer.ShuffleMode = .off
    var repeatMode: MusicKit.MusicPlayer.RepeatMode = MusicKit.MusicPlayer.RepeatMode.none
    var currentQueueEntry: ApplicationMusicPlayer.Queue.Entry?
    var queueTrackCount: Int = 0

    private let spotifyClientID: String
    private let spotifyClientSecret: String
    private var progressTimer: Timer?
    private var stateObserver: AnyCancellable?
    private var queueObserver: AnyCancellable?
    var onPlaybackStatusChanged: ((MusicKit.MusicPlayer.PlaybackStatus) -> Void)?
    var onQueueEntryChanged: (() -> Void)?

    init() {
        self.spotifyClientID = Config.EXPO_PUBLIC_SPOTIFY_CLIENT_ID
        self.spotifyClientSecret = Config.EXPO_PUBLIC_SPOTIFY_CLIENT_SECRET
        observePlaybackState()
    }

    func configureAudioSessionForAppleMusic() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true, options: [])
        } catch {
            lastPlaybackError = "Audio session error: \(error.localizedDescription)"
        }
    }

    func configureAudioSessionForSpotify() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true, options: [])
        } catch {
            lastPlaybackError = "Audio session error: \(error.localizedDescription)"
        }
    }

    private func observePlaybackState() {
        let player = ApplicationMusicPlayer.shared

        stateObserver = player.state.objectWillChange
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.syncPlaybackState()
                }
            }

        queueObserver = player.queue.objectWillChange
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    self.syncQueueState()
                }
            }
    }

    func syncPlaybackState() {
        let player = ApplicationMusicPlayer.shared
        let newStatus = player.state.playbackStatus
        appleMusicPlaybackStatus = newStatus
        shuffleMode = player.state.shuffleMode ?? .off
        repeatMode = player.state.repeatMode ?? .none
        onPlaybackStatusChanged?(newStatus)
    }

    func syncQueueState() {
        let player = ApplicationMusicPlayer.shared
        let previousEntry = currentQueueEntry
        let newEntry = player.queue.currentEntry
        let newCount = player.queue.entries.count
        
        currentQueueEntry = newEntry
        queueTrackCount = newCount

        if let prev = previousEntry, let current = newEntry, prev.id != current.id {
            onQueueEntryChanged?()
        } else if previousEntry == nil && newEntry != nil {
            onQueueEntryChanged?()
        }
    }

    func startProgressTracking() {
        stopProgressTracking()
        progressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.updateProgress()
            }
        }
    }

    func stopProgressTracking() {
        progressTimer?.invalidate()
        progressTimer = nil
    }

    private func updateProgress() {
        let player = ApplicationMusicPlayer.shared
        currentPlaybackTime = player.playbackTime

        if let entry = player.queue.currentEntry {
            if let item = entry.item {
                switch item {
                case .song(let song):
                    currentTrackDuration = song.duration ?? 0
                case .musicVideo(let mv):
                    currentTrackDuration = mv.duration ?? 0
                @unknown default:
                    currentTrackDuration = 0
                }
            }
        }

        if currentTrackDuration > 0 {
            playbackProgress = currentPlaybackTime / currentTrackDuration
        } else {
            playbackProgress = 0
        }
    }

    func seekTo(progress: Double) {
        let player = ApplicationMusicPlayer.shared
        if currentTrackDuration > 0 {
            player.playbackTime = progress * currentTrackDuration
        }
    }

    func toggleShuffle() {
        let player = ApplicationMusicPlayer.shared
        player.state.shuffleMode = shuffleMode == .off ? .songs : .off
        shuffleMode = player.state.shuffleMode ?? .off
    }

    func toggleRepeat() {
        let player = ApplicationMusicPlayer.shared
        switch repeatMode {
        case MusicPlayer.RepeatMode.none:
            player.state.repeatMode = .all
        case .all:
            player.state.repeatMode = .one
        case .one:
            player.state.repeatMode = MusicPlayer.RepeatMode.none
        @unknown default:
            player.state.repeatMode = MusicPlayer.RepeatMode.none
        }
        repeatMode = player.state.repeatMode ?? .none
    }

    func playAppleMusicPlaylist(id: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil

        do {
            let subscription = try await MusicSubscription.current
            guard subscription.canPlayCatalogContent else {
                lastPlaybackError = "An Apple Music subscription is required to play playlists. Subscribe in Settings > Music."
                return
            }
        } catch {
            lastPlaybackError = "Unable to verify Apple Music subscription. Please try again."
            return
        }

        do {
            let request = MusicCatalogResourceRequest<MusicKit.Playlist>(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let playlist = response.items.first else {
                lastPlaybackError = "Playlist not found in Apple Music catalog"
                return
            }

            let detailedPlaylist = try await playlist.with([.tracks])
            guard let tracks = detailedPlaylist.tracks, !tracks.isEmpty else {
                lastPlaybackError = "This playlist has no playable tracks"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: tracks)
            try await player.prepareToPlay()
            try await player.play()
            try? await Task.sleep(for: .milliseconds(300))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func fetchAppleMusicPlaylistTracks(id: String) async -> [MusicTrackResult] {
        do {
            let request = MusicCatalogResourceRequest<MusicKit.Playlist>(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let playlist = response.items.first else { return [] }

            let detailedPlaylist = try await playlist.with([.tracks])
            guard let tracks = detailedPlaylist.tracks else { return [] }

            return tracks.compactMap { track -> MusicTrackResult? in
                switch track {
                case .song(let song):
                    return MusicTrackResult(
                        id: song.id.rawValue,
                        title: song.title,
                        artist: song.artistName,
                        albumName: song.albumTitle ?? "",
                        artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                        durationSeconds: Int(song.duration ?? 0),
                        previewURL: nil,
                        appleMusicID: song.id.rawValue,
                        spotifyURI: nil
                    )
                default:
                    return nil
                }
            }
        } catch {
            return []
        }
    }

    func searchAppleMusic(query: String) async {
        guard !query.isEmpty else {
            appleMusicSearchResults = []
            return
        }

        isSearchingAppleMusic = true
        defer { isSearchingAppleMusic = false }

        do {
            var request = MusicCatalogSearchRequest(term: query, types: [Song.self])
            request.limit = 25
            let response = try await request.response()

            appleMusicSearchResults = response.songs.map { song in
                MusicTrackResult(
                    id: song.id.rawValue,
                    title: song.title,
                    artist: song.artistName,
                    albumName: song.albumTitle ?? "",
                    artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                    durationSeconds: Int(song.duration ?? 0),
                    previewURL: nil,
                    appleMusicID: song.id.rawValue,
                    spotifyURI: nil
                )
            }
        } catch {
            appleMusicSearchResults = []
        }
    }

    var lastSpotifyError: String?

    private func checkSpotifyAPIError(_ data: Data) -> String? {
        if let errorResponse = try? JSONDecoder().decode(SpotifyAPIErrorResponse.self, from: data) {
            if errorResponse.error.status == 401 {
                spotifyAccessToken = nil
                spotifyTokenExpiry = nil
            }
            return "Spotify error: \(errorResponse.error.message)"
        }
        return nil
    }

    func searchSpotify(query: String) async {
        guard !query.isEmpty else {
            spotifySearchResults = []
            return
        }

        isSearchingSpotify = true
        defer { isSearchingSpotify = false }

        guard let token = await getSpotifyToken() else {
            spotifySearchResults = []
            lastSpotifyError = "Unable to connect to Spotify. Check your credentials."
            return
        }

        let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        guard let url = URL(string: "https://api.spotify.com/v1/search?q=\(encodedQuery)&type=track&limit=25&market=US") else { return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data) ?? "Spotify search failed (\(httpResponse.statusCode))"
                spotifySearchResults = []
                return
            }
            let decoded = try JSONDecoder().decode(SpotifySearchResponse.self, from: data)

            spotifySearchResults = decoded.tracks.items.map { track in
                let artworkURL = track.album.images.first?.url
                return SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: track.album.name,
                    artworkURL: artworkURL,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
            lastSpotifyError = nil
        } catch {
            spotifySearchResults = []
            lastSpotifyError = "Search failed: \(error.localizedDescription)"
        }
    }

    func fetchSpotifyPlaylistTracks(playlistID: String) async -> [SpotifyTrackResult] {
        guard let token = await getSpotifyToken() else {
            lastSpotifyError = "Unable to connect to Spotify"
            return []
        }

        guard let url = URL(string: "https://api.spotify.com/v1/playlists/\(playlistID)/tracks?limit=50&market=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data) ?? "Failed to load playlist tracks"
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyPlaylistTracksResponse.self, from: data)

            return decoded.items.compactMap { wrapper -> SpotifyTrackResult? in
                guard let track = wrapper?.track else { return nil }
                let artworkURL = track.album.images.first?.url
                return SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: track.album.name,
                    artworkURL: artworkURL,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
        } catch {
            lastSpotifyError = "Failed to load tracks: \(error.localizedDescription)"
            return []
        }
    }

    func fetchSpotifyFeaturedPlaylists() async -> [SpotifyPlaylistResult] {
        guard let token = await getSpotifyToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/browse/featured-playlists?limit=12&country=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyFeaturedPlaylistsResponse.self, from: data)

            return decoded.playlists.items.compactMap { item -> SpotifyPlaylistResult? in
                guard let item else { return nil }
                return SpotifyPlaylistResult(
                    id: item.id,
                    name: item.name,
                    description: item.description ?? "",
                    imageURL: item.images.first?.url,
                    ownerName: item.owner.display_name ?? "Spotify",
                    trackCount: item.tracks.total,
                    externalURL: item.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchSpotifyNewReleases() async -> [SpotifyAlbumResult] {
        guard let token = await getSpotifyToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/browse/new-releases?limit=15&country=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyNewReleasesResponse.self, from: data)

            return decoded.albums.items.map { album in
                SpotifyAlbumResult(
                    id: album.id,
                    name: album.name,
                    artist: album.artists.map(\.name).joined(separator: ", "),
                    imageURL: album.images.first?.url,
                    releaseDate: album.release_date,
                    totalTracks: album.total_tracks ?? 0,
                    externalURL: album.external_urls.spotify,
                    uri: album.uri
                )
            }
        } catch {
            return []
        }
    }

    func fetchSpotifyTrackPreviewURL(trackID: String) async -> String? {
        let markets = ["US", "GB", "DE", "JP", "AU", "BR"]

        if let userToken = await SpotifyAuthService.shared.getValidToken() {
            for market in markets {
                if let preview = await fetchPreviewWithToken(trackID: trackID, token: userToken, market: market) {
                    return preview
                }
            }
        }

        guard let clientToken = await getSpotifyToken() else { return nil }
        for market in markets {
            if let preview = await fetchPreviewWithToken(trackID: trackID, token: clientToken, market: market) {
                return preview
            }
        }

        return nil
    }

    private func fetchPreviewWithToken(trackID: String, token: String, market: String) async -> String? {
        guard let url = URL(string: "https://api.spotify.com/v1/tracks/\(trackID)?market=\(market)") else { return nil }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(SpotifyTrackItem.self, from: data)
            if let preview = decoded.preview_url, !preview.isEmpty {
                return preview
            }
            return nil
        } catch {
            return nil
        }
    }

    func fetchSpotifyAlbumTracks(albumID: String) async -> [SpotifyTrackResult] {
        guard let token = await getSpotifyToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/albums/\(albumID)?market=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyAlbumDetailResponse.self, from: data)

            let albumName = decoded.name
            let albumArtwork = decoded.images.first?.url

            return decoded.tracks.items.map { track in
                SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: albumName,
                    artworkURL: albumArtwork,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchSpotifyCategories() async -> [SpotifyCategoryResult] {
        guard let token = await getSpotifyToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/browse/categories?limit=20&country=US&locale=en_US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyCategoriesResponse.self, from: data)

            return decoded.categories.items.map { cat in
                SpotifyCategoryResult(
                    id: cat.id,
                    name: cat.name,
                    iconURL: cat.icons.first?.url
                )
            }
        } catch {
            return []
        }
    }

    func fetchSpotifyCategoryPlaylists(categoryID: String) async -> [SpotifyPlaylistResult] {
        guard let token = await getSpotifyToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/browse/categories/\(categoryID)/playlists?limit=12&country=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyCategoryPlaylistsResponse.self, from: data)

            return decoded.playlists.items.compactMap { item -> SpotifyPlaylistResult? in
                guard let item else { return nil }
                return SpotifyPlaylistResult(
                    id: item.id,
                    name: item.name,
                    description: item.description ?? "",
                    imageURL: item.images.first?.url,
                    ownerName: item.owner.display_name ?? "Spotify",
                    trackCount: item.tracks.total,
                    externalURL: item.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchSpotifyStudyPlaylists() async -> [SpotifyPlaylistResult] {
        guard let token = await getSpotifyToken() else {
            lastSpotifyError = "Unable to connect to Spotify"
            return []
        }

        let queries = ["study focus instrumental", "lofi study beats", "classical study music"]
        var allPlaylists: [SpotifyPlaylistResult] = []

        for query in queries {
            let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
            guard let url = URL(string: "https://api.spotify.com/v1/search?q=\(encodedQuery)&type=playlist&limit=6&market=US") else { continue }

            var request = URLRequest(url: url)
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                    lastSpotifyError = checkSpotifyAPIError(data)
                    continue
                }
                let decoded = try JSONDecoder().decode(SpotifyPlaylistSearchResponse.self, from: data)

                let playlists = decoded.playlists.items.compactMap { item -> SpotifyPlaylistResult? in
                    guard let item else { return nil }
                    return SpotifyPlaylistResult(
                        id: item.id,
                        name: item.name,
                        description: item.description ?? "",
                        imageURL: item.images.first?.url,
                        ownerName: item.owner.display_name ?? "Spotify",
                        trackCount: item.tracks.total,
                        externalURL: item.external_urls.spotify
                    )
                }
                allPlaylists.append(contentsOf: playlists)
            } catch {
                continue
            }
        }

        return allPlaylists
    }

    func fetchAppleMusicRecommendations() async {
        isLoadingRecommendations = true
        defer { isLoadingRecommendations = false }

        do {
            var request = MusicCatalogSearchRequest(term: "study focus", types: [MusicKit.Playlist.self])
            request.limit = 10
            let response = try await request.response()

            appleMusicRecommendations = response.playlists.map { playlist in
                MusicPlaylistResult(
                    id: playlist.id.rawValue,
                    name: playlist.name,
                    curatorName: playlist.curatorName ?? "Apple Music",
                    artworkURL: playlist.artwork?.url(width: 300, height: 300)?.absoluteString,
                    description: playlist.shortDescription ?? ""
                )
            }
        } catch {
            appleMusicRecommendations = []
        }
    }

    func fetchLibraryPlaylists() async {
        isLoadingLibrary = true
        defer { isLoadingLibrary = false }

        do {
            var request = MusicLibraryRequest<MusicKit.Playlist>()
            request.limit = 30
            let response = try await request.response()

            libraryPlaylists = response.items.map { playlist in
                AppleMusicLibraryPlaylist(
                    id: playlist.id.rawValue,
                    name: playlist.name,
                    artworkURL: playlist.artwork?.url(width: 300, height: 300)?.absoluteString,
                    curatorName: playlist.curatorName ?? "My Library",
                    trackCount: playlist.tracks?.count,
                    lastPlayedDate: playlist.lastPlayedDate,
                    isOwnedByUser: true
                )
            }
        } catch {
            libraryPlaylists = []
        }
    }

    func fetchLibraryRecentlyPlayed() async {
        do {
            let request = MusicRecentlyPlayedRequest<Song>()
            let response = try await request.response()

            libraryRecentlyPlayed = response.items.prefix(20).map { song in
                MusicTrackResult(
                    id: song.id.rawValue,
                    title: song.title,
                    artist: song.artistName,
                    albumName: song.albumTitle ?? "",
                    artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                    durationSeconds: Int(song.duration ?? 0),
                    previewURL: nil,
                    appleMusicID: song.id.rawValue,
                    spotifyURI: nil,
                    isLibraryItem: true
                )
            }
        } catch {
            libraryRecentlyPlayed = []
        }
    }

    func fetchLibraryRecentlyAdded() async {
        do {
            var request = MusicLibraryRequest<Album>()
            request.limit = 15
            let response = try await request.response()

            libraryRecentlyAdded = response.items.map { album in
                AppleMusicLibraryAlbum(
                    id: album.id.rawValue,
                    title: album.title,
                    artistName: album.artistName,
                    artworkURL: album.artwork?.url(width: 300, height: 300)?.absoluteString,
                    trackCount: album.trackCount
                )
            }
        } catch {
            libraryRecentlyAdded = []
        }
    }

    func playLibraryPlaylist(id: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            var request = MusicLibraryRequest<MusicKit.Playlist>()
            request.filter(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let playlist = response.items.first else {
                lastPlaybackError = "Playlist not found in your library"
                return
            }

            let detailedPlaylist = try await playlist.with([.tracks])
            guard let tracks = detailedPlaylist.tracks, !tracks.isEmpty else {
                lastPlaybackError = "This playlist has no playable tracks"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: tracks)
            try await player.play()
            try? await Task.sleep(for: .milliseconds(300))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func fetchLibraryPlaylistTracks(id: String) async -> [MusicTrackResult] {
        do {
            var request = MusicLibraryRequest<MusicKit.Playlist>()
            request.filter(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let playlist = response.items.first else { return [] }

            let detailedPlaylist = try await playlist.with([.tracks])
            guard let tracks = detailedPlaylist.tracks else { return [] }

            return tracks.compactMap { track -> MusicTrackResult? in
                switch track {
                case .song(let song):
                    return MusicTrackResult(
                        id: song.id.rawValue,
                        title: song.title,
                        artist: song.artistName,
                        albumName: song.albumTitle ?? "",
                        artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                        durationSeconds: Int(song.duration ?? 0),
                        previewURL: nil,
                        appleMusicID: song.id.rawValue,
                        spotifyURI: nil,
                        isLibraryItem: true
                    )
                default:
                    return nil
                }
            }
        } catch {
            return []
        }
    }

    func fetchLibrarySongs() async {
        isLoadingSongs = true
        defer { isLoadingSongs = false }

        do {
            var request = MusicLibraryRequest<Song>()
            request.limit = 100
            request.sort(by: \.libraryAddedDate, ascending: false)
            let response = try await request.response()

            librarySongs = response.items.map { song in
                MusicTrackResult(
                    id: song.id.rawValue,
                    title: song.title,
                    artist: song.artistName,
                    albumName: song.albumTitle ?? "",
                    artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                    durationSeconds: Int(song.duration ?? 0),
                    previewURL: nil,
                    appleMusicID: song.id.rawValue,
                    spotifyURI: nil,
                    isLibraryItem: true
                )
            }
        } catch {
            librarySongs = []
        }
    }

    func playLibrarySong(id: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            var request = MusicLibraryRequest<Song>()
            request.filter(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let song = response.items.first else {
                lastPlaybackError = "Song not found in your library"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: [song])
            try await player.play()
            try? await Task.sleep(for: .milliseconds(500))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func playAllLibrarySongs(shuffle: Bool) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            var request = MusicLibraryRequest<Song>()
            request.limit = 100
            request.sort(by: \.libraryAddedDate, ascending: false)
            let response = try await request.response()
            guard !response.items.isEmpty else {
                lastPlaybackError = "No songs in your library"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: response.items)
            if shuffle {
                player.state.shuffleMode = .songs
            }
            try await player.play()
            try? await Task.sleep(for: .milliseconds(200))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func fetchLibraryArtists() async {
        isLoadingArtists = true
        defer { isLoadingArtists = false }

        do {
            var request = MusicLibraryRequest<Artist>()
            request.limit = 50
            let response = try await request.response()

            libraryArtists = response.items.map { artist in
                AppleMusicLibraryArtist(
                    id: artist.id.rawValue,
                    name: artist.name,
                    artworkURL: artist.artwork?.url(width: 200, height: 200)?.absoluteString
                )
            }
        } catch {
            libraryArtists = []
        }
    }

    func fetchArtistTopSongs(id: String) async -> [MusicTrackResult] {
        do {
            let request = MusicCatalogResourceRequest<Artist>(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let artist = response.items.first else { return [] }

            let detailed = try await artist.with([.topSongs])
            guard let songs = detailed.topSongs else { return [] }

            return songs.prefix(20).map { song in
                MusicTrackResult(
                    id: song.id.rawValue,
                    title: song.title,
                    artist: song.artistName,
                    albumName: song.albumTitle ?? "",
                    artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                    durationSeconds: Int(song.duration ?? 0),
                    previewURL: nil,
                    appleMusicID: song.id.rawValue,
                    spotifyURI: nil
                )
            }
        } catch {
            return []
        }
    }

    func playAlbum(id: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            var libraryRequest = MusicLibraryRequest<Album>()
            libraryRequest.filter(matching: \.id, equalTo: MusicItemID(id))
            let libraryResponse = try await libraryRequest.response()

            let album: Album
            if let libraryAlbum = libraryResponse.items.first {
                album = libraryAlbum
            } else {
                let catalogRequest = MusicCatalogResourceRequest<Album>(matching: \.id, equalTo: MusicItemID(id))
                let catalogResponse = try await catalogRequest.response()
                guard let catalogAlbum = catalogResponse.items.first else {
                    lastPlaybackError = "Album not found"
                    return
                }
                album = catalogAlbum
            }

            let detailedAlbum = try await album.with([.tracks])
            guard let tracks = detailedAlbum.tracks, !tracks.isEmpty else {
                lastPlaybackError = "This album has no playable tracks"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: tracks)
            try await player.play()
            try? await Task.sleep(for: .milliseconds(200))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func fetchAlbumTracks(id: String) async -> [MusicTrackResult] {
        do {
            var libraryRequest = MusicLibraryRequest<Album>()
            libraryRequest.filter(matching: \.id, equalTo: MusicItemID(id))
            let libraryResponse = try await libraryRequest.response()

            let album: Album
            if let libraryAlbum = libraryResponse.items.first {
                album = libraryAlbum
            } else {
                let catalogRequest = MusicCatalogResourceRequest<Album>(matching: \.id, equalTo: MusicItemID(id))
                let catalogResponse = try await catalogRequest.response()
                guard let catalogAlbum = catalogResponse.items.first else { return [] }
                album = catalogAlbum
            }

            let detailedAlbum = try await album.with([.tracks])
            guard let tracks = detailedAlbum.tracks else { return [] }

            return tracks.compactMap { track -> MusicTrackResult? in
                switch track {
                case .song(let song):
                    return MusicTrackResult(
                        id: song.id.rawValue,
                        title: song.title,
                        artist: song.artistName,
                        albumName: song.albumTitle ?? "",
                        artworkURL: song.artwork?.url(width: 200, height: 200)?.absoluteString,
                        durationSeconds: Int(song.duration ?? 0),
                        previewURL: nil,
                        appleMusicID: song.id.rawValue,
                        spotifyURI: nil
                    )
                default:
                    return nil
                }
            }
        } catch {
            return []
        }
    }

    func playAlbumStartingAt(albumID: String, trackID: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            var libraryRequest = MusicLibraryRequest<Album>()
            libraryRequest.filter(matching: \.id, equalTo: MusicItemID(albumID))
            let libraryResponse = try await libraryRequest.response()

            let album: Album
            if let libraryAlbum = libraryResponse.items.first {
                album = libraryAlbum
            } else {
                let catalogRequest = MusicCatalogResourceRequest<Album>(matching: \.id, equalTo: MusicItemID(albumID))
                let catalogResponse = try await catalogRequest.response()
                guard let catalogAlbum = catalogResponse.items.first else {
                    lastPlaybackError = "Album not found"
                    return
                }
                album = catalogAlbum
            }

            let detailedAlbum = try await album.with([.tracks])
            guard let tracks = detailedAlbum.tracks, !tracks.isEmpty else {
                lastPlaybackError = "This album has no playable tracks"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: tracks)

            if let startIndex = tracks.firstIndex(where: {
                switch $0 {
                case .song(let song): return song.id.rawValue == trackID
                default: return false
                }
            }) {
                player.queue = ApplicationMusicPlayer.Queue(for: tracks, startingAt: tracks[startIndex])
            }

            try await player.play()
            try? await Task.sleep(for: .milliseconds(200))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func playSongsStartingAt(songs: [MusicTrackResult], startID: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil
        do {
            let ids = songs.compactMap { $0.appleMusicID }
            guard !ids.isEmpty else {
                lastPlaybackError = "No playable songs"
                return
            }

            var allSongs: [Song] = []
            for id in ids {
                let request = MusicCatalogResourceRequest<Song>(matching: \.id, equalTo: MusicItemID(id))
                let response = try await request.response()
                if let song = response.items.first {
                    allSongs.append(song)
                }
            }

            guard !allSongs.isEmpty else {
                lastPlaybackError = "No playable songs found"
                return
            }

            let player = ApplicationMusicPlayer.shared
            if let startSong = allSongs.first(where: { $0.id.rawValue == startID }) {
                player.queue = ApplicationMusicPlayer.Queue(for: allSongs, startingAt: startSong)
            } else {
                player.queue = ApplicationMusicPlayer.Queue(for: allSongs)
            }

            try await player.play()
            try? await Task.sleep(for: .milliseconds(200))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func getSpotifyToken() async -> String? {
        if let userToken = await SpotifyAuthService.shared.getValidToken() {
            return userToken
        }

        if let token = spotifyAccessToken, let expiry = spotifyTokenExpiry, Date() < expiry {
            return token
        }

        guard !spotifyClientID.isEmpty, !spotifyClientSecret.isEmpty else {
            lastSpotifyError = "Spotify credentials not configured"
            return nil
        }

        let credentials = "\(spotifyClientID):\(spotifyClientSecret)"
        guard let credData = credentials.data(using: .utf8) else { return nil }
        let base64Credentials = credData.base64EncodedString()

        guard let url = URL(string: "https://accounts.spotify.com/api/token") else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Basic \(base64Credentials)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = "grant_type=client_credentials".data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = "Spotify authentication failed (\(httpResponse.statusCode))"
                return nil
            }
            let decoded = try JSONDecoder().decode(SpotifyTokenResponse.self, from: data)
            spotifyAccessToken = decoded.access_token
            spotifyTokenExpiry = Date().addingTimeInterval(TimeInterval(decoded.expires_in - 60))
            return decoded.access_token
        } catch {
            lastSpotifyError = "Spotify token error: \(error.localizedDescription)"
            return nil
        }
    }

    var hasSpotifyCredentials: Bool {
        !spotifyClientID.isEmpty && !spotifyClientSecret.isEmpty
    }

    var hasSpotifyUserAuth: Bool {
        SpotifyAuthService.shared.isAuthenticated
    }

    var isSpotifyConnectActive: Bool = false
    var spotifyConnectDeviceID: String?
    var spotifyConnectProgress: Double = 0
    var spotifyConnectCurrentTime: TimeInterval = 0
    var spotifyConnectDuration: TimeInterval = 0
    var spotifyConnectIsPlaying: Bool = false
    private var connectProgressTimer: Timer?

    func fetchSpotifyDevices() async -> [SpotifyDevice] {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return [] }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/devices") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 { return [] }
            let decoded = try JSONDecoder().decode(SpotifyDevicesResponse.self, from: data)
            return decoded.devices
        } catch {
            return []
        }
    }

    func playSpotifyViaConnect(uri: String, contextURI: String? = nil, position: Int? = nil) async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }

        var urlString = "https://api.spotify.com/v1/me/player/play"
        if let deviceID = spotifyConnectDeviceID {
            urlString += "?device_id=\(deviceID)"
        }
        guard let url = URL(string: urlString) else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = [:]
        if let contextURI {
            body["context_uri"] = contextURI
            if uri.contains(":track:") {
                body["offset"] = ["uri": uri]
            }
        } else {
            body["uris"] = [uri]
        }
        if let position {
            body["position_ms"] = position
        }

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                    isSpotifyConnectActive = true
                    spotifyConnectIsPlaying = true
                    startConnectProgressTracking()
                    return true
                } else if httpResponse.statusCode == 404 {
                    let devices = await fetchSpotifyDevices()
                    if let activeDevice = devices.first(where: { $0.is_active }) ?? devices.first {
                        spotifyConnectDeviceID = activeDevice.id
                        return await playSpotifyViaConnect(uri: uri, contextURI: contextURI, position: position)
                    }
                    let launched = await launchSpotifyAppForPlayback(uri: uri)
                    if launched {
                        return true
                    }
                    lastSpotifyError = "No active Spotify device found. Open Spotify on any device first."
                    return false
                } else if httpResponse.statusCode == 403 {
                    _ = checkSpotifyAPIError(data)
                    return false
                } else {
                    _ = checkSpotifyAPIError(data)
                    return false
                }
            }
            return false
        } catch {
            return false
        }
    }

    func playSpotifyPlaylistViaConnect(playlistURI: String) async -> Bool {
        return await playSpotifyViaConnect(uri: "", contextURI: playlistURI)
    }

    func pauseSpotifyConnect() async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/pause") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse,
               httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                spotifyConnectIsPlaying = false
                stopConnectProgressTracking()
                return true
            }
            return false
        } catch {
            return false
        }
    }

    func resumeSpotifyConnect() async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/play") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse,
               httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                spotifyConnectIsPlaying = true
                startConnectProgressTracking()
                return true
            }
            return false
        } catch {
            return false
        }
    }

    func skipNextSpotifyConnect() async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/next") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse,
               httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                try? await Task.sleep(for: .milliseconds(300))
                await fetchCurrentSpotifyPlayback()
                return true
            }
            return false
        } catch {
            return false
        }
    }

    func skipPrevSpotifyConnect() async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/previous") else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse,
               httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                try? await Task.sleep(for: .milliseconds(300))
                await fetchCurrentSpotifyPlayback()
                return true
            }
            return false
        } catch {
            return false
        }
    }

    func seekSpotifyConnect(positionMs: Int) async {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/seek?position_ms=\(positionMs)") else { return }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        _ = try? await URLSession.shared.data(for: request)
    }

    func fetchCurrentSpotifyPlayback() async {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player") else { return }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 204 {
                    isSpotifyConnectActive = false
                    spotifyConnectIsPlaying = false
                    stopConnectProgressTracking()
                }
                return
            }
            let decoded = try JSONDecoder().decode(SpotifyPlaybackState.self, from: data)
            spotifyConnectIsPlaying = decoded.is_playing
            let progressMs = Double(decoded.progress_ms ?? 0)
            let durationMs = Double(decoded.item?.duration_ms ?? 0)
            spotifyConnectCurrentTime = progressMs / 1000.0
            spotifyConnectDuration = durationMs / 1000.0
            if durationMs > 0 {
                spotifyConnectProgress = progressMs / durationMs
            }
            if let device = decoded.device {
                spotifyConnectDeviceID = device.id
            }
        } catch {}
    }

    func startConnectProgressTracking() {
        stopConnectProgressTracking()
        connectProgressTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.spotifyConnectIsPlaying else { return }
                self.spotifyConnectCurrentTime += 1.0
                if self.spotifyConnectDuration > 0 {
                    self.spotifyConnectProgress = self.spotifyConnectCurrentTime / self.spotifyConnectDuration
                    if self.spotifyConnectCurrentTime >= self.spotifyConnectDuration {
                        await self.fetchCurrentSpotifyPlayback()
                    }
                }
            }
        }
        Task {
            await fetchCurrentSpotifyPlayback()
        }
    }

    func stopConnectProgressTracking() {
        connectProgressTimer?.invalidate()
        connectProgressTimer = nil
    }

    var currentSpotifyConnectTrackID: String?
    var currentSpotifyConnectTrackURI: String?

    func launchSpotifyAppForPlayback(uri: String) async -> Bool {
        let spotifyURI = uri.isEmpty ? nil : uri
        let deepLink: URL?
        if let spotifyURI, let url = URL(string: spotifyURI) {
            deepLink = url
        } else {
            deepLink = URL(string: "spotify://")
        }

        if let deepLink {
            await MainActor.run {
                UIApplication.shared.open(deepLink, options: [:], completionHandler: nil)
            }
        }

        for attempt in 1...4 {
            try? await Task.sleep(for: .milliseconds(attempt == 1 ? 1500 : 1000))
            let devices = await fetchSpotifyDevices()
            if let device = devices.first(where: { $0.is_active }) ?? devices.first {
                spotifyConnectDeviceID = device.id
                if !uri.isEmpty {
                    return await playSpotifyViaConnect(uri: uri)
                }
                isSpotifyConnectActive = true
                spotifyConnectIsPlaying = true
                startConnectProgressTracking()
                return true
            }
        }
        return false
    }

    func playSpotifyAlbumViaConnect(albumURI: String, trackURI: String? = nil) async -> Bool {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return false }

        var urlString = "https://api.spotify.com/v1/me/player/play"
        if let deviceID = spotifyConnectDeviceID {
            urlString += "?device_id=\(deviceID)"
        }
        guard let url = URL(string: urlString) else { return false }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        var body: [String: Any] = ["context_uri": albumURI]
        if let trackURI {
            body["offset"] = ["uri": trackURI]
        }
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 204 || httpResponse.statusCode == 200 {
                    isSpotifyConnectActive = true
                    spotifyConnectIsPlaying = true
                    startConnectProgressTracking()
                    return true
                } else if httpResponse.statusCode == 404 {
                    let devices = await fetchSpotifyDevices()
                    if let activeDevice = devices.first(where: { $0.is_active }) ?? devices.first {
                        spotifyConnectDeviceID = activeDevice.id
                        return await playSpotifyAlbumViaConnect(albumURI: albumURI, trackURI: trackURI)
                    }
                    return await launchSpotifyAppForPlayback(uri: trackURI ?? albumURI)
                } else {
                    _ = checkSpotifyAPIError(data)
                    return false
                }
            }
            return false
        } catch {
            return false
        }
    }

    func stopSpotifyConnect() {
        isSpotifyConnectActive = false
        spotifyConnectIsPlaying = false
        spotifyConnectProgress = 0
        spotifyConnectCurrentTime = 0
        spotifyConnectDuration = 0
        currentSpotifyConnectTrackID = nil
        currentSpotifyConnectTrackURI = nil
        stopConnectProgressTracking()
    }

    func playCatalogSong(id: String) async {
        configureAudioSessionForAppleMusic()
        lastPlaybackError = nil

        do {
            let subscription = try await MusicSubscription.current
            guard subscription.canPlayCatalogContent else {
                lastPlaybackError = "An Apple Music subscription is required to play full tracks. Subscribe in Settings > Music."
                return
            }
        } catch {
            lastPlaybackError = "Unable to verify Apple Music subscription. Please try again."
            return
        }

        do {
            let request = MusicCatalogResourceRequest<Song>(matching: \.id, equalTo: MusicItemID(id))
            let response = try await request.response()
            guard let song = response.items.first else {
                lastPlaybackError = "Track not found in Apple Music catalog"
                return
            }

            let player = ApplicationMusicPlayer.shared
            player.queue = ApplicationMusicPlayer.Queue(for: [song])
            try await player.prepareToPlay()
            try await player.play()
            try? await Task.sleep(for: .milliseconds(500))
            syncPlaybackState()
            syncQueueState()
            startProgressTracking()
        } catch {
            lastPlaybackError = mapPlaybackError(error)
        }
    }

    func mapPlaybackError(_ error: Error) -> String {
        let desc = error.localizedDescription.lowercased()
        let nsError = error as NSError
        if nsError.domain == "MPMusicPlayerControllerErrorDomain" {
            switch nsError.code {
            case 1:
                return "Music access not authorized. Enable it in Settings > Privacy > Media & Apple Music."
            case 2:
                return "No internet connection. Check your network and try again."
            case 3:
                return "Apple Music is not available. Please try again later."
            case 4:
                return "This content is not available in your region."
            case 6:
                return "An Apple Music subscription is required to play full tracks. Subscribe in Settings > Music."
            default:
                break
            }
        }
        if desc.contains("subscription") || desc.contains("not subscribed") {
            return "An Apple Music subscription is required to play full tracks. Subscribe in Settings > Music."
        } else if desc.contains("network") || desc.contains("connection") || desc.contains("timed out") {
            return "No internet connection. Check your network and try again."
        } else if desc.contains("not authorized") || desc.contains("permission") || desc.contains("denied") {
            return "Music access not authorized. Enable it in Settings > Privacy > Media & Apple Music."
        } else if desc.contains("queue") || desc.contains("empty") {
            return "Unable to load tracks. Try again."
        } else if desc.contains("token") {
            return "Apple Music authorization expired. Please re-authorize access."
        } else if desc.contains("prepare") || desc.contains("failed to prepare") {
            return "Failed to load track. Please check your connection and try again."
        }
        return "Playback failed: \(error.localizedDescription)"
    }

    func fetchUserPlaylists() async -> [SpotifyPlaylistResult] {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/me/playlists?limit=50") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyUserPlaylistsResponse.self, from: data)

            return decoded.items.compactMap { item -> SpotifyPlaylistResult? in
                guard let item else { return nil }
                return SpotifyPlaylistResult(
                    id: item.id,
                    name: item.name,
                    description: item.description ?? "",
                    imageURL: item.images.first?.url,
                    ownerName: item.owner.display_name ?? "Unknown",
                    trackCount: item.tracks.total,
                    externalURL: item.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchUserSavedTracks() async -> [SpotifyTrackResult] {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/me/tracks?limit=50&market=US") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifySavedTracksResponse.self, from: data)

            return decoded.items.compactMap { wrapper -> SpotifyTrackResult? in
                let track = wrapper.track
                let artworkURL = track.album.images.first?.url
                return SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: track.album.name,
                    artworkURL: artworkURL,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchUserRecentlyPlayed() async -> [SpotifyTrackResult] {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/me/player/recently-played?limit=30") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyRecentlyPlayedResponse.self, from: data)

            var seen = Set<String>()
            return decoded.items.compactMap { wrapper -> SpotifyTrackResult? in
                let track = wrapper.track
                guard !seen.contains(track.id) else { return nil }
                seen.insert(track.id)
                let artworkURL = track.album.images.first?.url
                return SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: track.album.name,
                    artworkURL: artworkURL,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    func fetchUserTopTracks() async -> [SpotifyTrackResult] {
        guard let token = await SpotifyAuthService.shared.getValidToken() else { return [] }

        guard let url = URL(string: "https://api.spotify.com/v1/me/top/tracks?limit=20&time_range=short_term") else { return [] }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode != 200 {
                lastSpotifyError = checkSpotifyAPIError(data)
                return []
            }
            let decoded = try JSONDecoder().decode(SpotifyTopTracksResponse.self, from: data)

            return decoded.items.map { track in
                let artworkURL = track.album.images.first?.url
                return SpotifyTrackResult(
                    id: track.id,
                    title: track.name,
                    artist: track.artists.map(\.name).joined(separator: ", "),
                    albumName: track.album.name,
                    artworkURL: artworkURL,
                    durationMs: track.duration_ms,
                    previewURL: track.preview_url,
                    spotifyURI: track.uri,
                    externalURL: track.external_urls.spotify
                )
            }
        } catch {
            return []
        }
    }

    var currentEntryTitle: String? {
        guard let entry = currentQueueEntry, let item = entry.item else { return nil }
        switch item {
        case .song(let song): return song.title
        case .musicVideo(let mv): return mv.title
        @unknown default: return nil
        }
    }

    var currentEntryArtist: String? {
        guard let entry = currentQueueEntry, let item = entry.item else { return nil }
        switch item {
        case .song(let song): return song.artistName
        case .musicVideo(let mv): return mv.artistName
        @unknown default: return nil
        }
    }

    var currentEntryArtworkURL: String? {
        guard let entry = currentQueueEntry, let item = entry.item else { return nil }
        switch item {
        case .song(let song): return song.artwork?.url(width: 300, height: 300)?.absoluteString
        case .musicVideo(let mv): return mv.artwork?.url(width: 300, height: 300)?.absoluteString
        @unknown default: return nil
        }
    }

    var currentEntryAlbum: String? {
        guard let entry = currentQueueEntry, let item = entry.item else { return nil }
        switch item {
        case .song(let song): return song.albumTitle
        default: return nil
        }
    }
}

nonisolated struct MusicTrackResult: Identifiable, Sendable {
    let id: String
    let title: String
    let artist: String
    let albumName: String
    let artworkURL: String?
    let durationSeconds: Int
    let previewURL: String?
    let appleMusicID: String?
    let spotifyURI: String?
    var isLibraryItem: Bool = false

    var formattedDuration: String {
        let mins = durationSeconds / 60
        let secs = durationSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

nonisolated struct SpotifyTrackResult: Identifiable, Sendable {
    let id: String
    let title: String
    let artist: String
    let albumName: String
    let artworkURL: String?
    let durationMs: Int
    let previewURL: String?
    let spotifyURI: String
    let externalURL: String?

    var formattedDuration: String {
        let totalSeconds = durationMs / 1000
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%d:%02d", mins, secs)
    }
}

nonisolated struct MusicPlaylistResult: Identifiable, Sendable {
    let id: String
    let name: String
    let curatorName: String
    let artworkURL: String?
    let description: String
}

nonisolated struct SpotifyPlaylistResult: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let description: String
    let imageURL: String?
    let ownerName: String
    let trackCount: Int
    let externalURL: String?
}

nonisolated struct SpotifyTokenResponse: Codable, Sendable {
    let access_token: String
    let token_type: String
    let expires_in: Int
}

nonisolated struct SpotifyAPIErrorResponse: Codable, Sendable {
    let error: SpotifyAPIErrorDetail
}

nonisolated struct SpotifyAPIErrorDetail: Codable, Sendable {
    let status: Int
    let message: String
}

nonisolated struct SpotifySearchResponse: Codable, Sendable {
    let tracks: SpotifyTracksContainer
}

nonisolated struct SpotifyTracksContainer: Codable, Sendable {
    let items: [SpotifyTrackItem]
}

nonisolated struct SpotifyTrackItem: Codable, Sendable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let album: SpotifyAlbum
    let duration_ms: Int
    let preview_url: String?
    let uri: String
    let external_urls: SpotifyExternalURLs
}

nonisolated struct SpotifyArtist: Codable, Sendable {
    let name: String
}

nonisolated struct SpotifyAlbum: Codable, Sendable {
    let name: String
    let images: [SpotifyImage]
}

nonisolated struct SpotifyImage: Codable, Sendable {
    let url: String
    let height: Int?
    let width: Int?
}

nonisolated struct SpotifyExternalURLs: Codable, Sendable {
    let spotify: String?
}

nonisolated struct SpotifyPlaylistSearchResponse: Codable, Sendable {
    let playlists: SpotifyPlaylistsContainer
}

nonisolated struct SpotifyPlaylistsContainer: Codable, Sendable {
    let items: [SpotifyPlaylistItem?]
}

nonisolated struct SpotifyPlaylistItem: Codable, Sendable {
    let id: String
    let name: String
    let description: String?
    let images: [SpotifyImage]
    let owner: SpotifyOwner
    let tracks: SpotifyPlaylistTracks
    let external_urls: SpotifyExternalURLs
}

nonisolated struct SpotifyOwner: Codable, Sendable {
    let display_name: String?
}

nonisolated struct SpotifyPlaylistTracks: Codable, Sendable {
    let total: Int
}

nonisolated struct SpotifyPlaylistTracksResponse: Codable, Sendable {
    let items: [SpotifyPlaylistTrackWrapper?]
    let total: Int
}

nonisolated struct SpotifyPlaylistTrackWrapper: Codable, Sendable {
    let track: SpotifyTrackItem?
}

nonisolated struct SpotifyFeaturedPlaylistsResponse: Codable, Sendable {
    let playlists: SpotifyPlaylistsContainer
}

nonisolated struct SpotifyNewReleasesResponse: Codable, Sendable {
    let albums: SpotifyNewReleasesAlbums
}

nonisolated struct SpotifyNewReleasesAlbums: Codable, Sendable {
    let items: [SpotifyAlbumItem]
}

nonisolated struct SpotifyAlbumItem: Codable, Sendable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let images: [SpotifyImage]
    let release_date: String?
    let total_tracks: Int?
    let external_urls: SpotifyExternalURLs
    let uri: String
}

nonisolated struct SpotifyAlbumDetailResponse: Codable, Sendable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let images: [SpotifyImage]
    let tracks: SpotifyAlbumTracksContainer
    let release_date: String?
    let total_tracks: Int?
    let external_urls: SpotifyExternalURLs
    let uri: String
}

nonisolated struct SpotifyAlbumTracksContainer: Codable, Sendable {
    let items: [SpotifyAlbumTrackItem]
}

nonisolated struct SpotifyAlbumTrackItem: Codable, Sendable {
    let id: String
    let name: String
    let artists: [SpotifyArtist]
    let duration_ms: Int
    let preview_url: String?
    let uri: String
    let external_urls: SpotifyExternalURLs
    let track_number: Int?
}

nonisolated struct SpotifyCategoriesResponse: Codable, Sendable {
    let categories: SpotifyCategoriesContainer
}

nonisolated struct SpotifyCategoriesContainer: Codable, Sendable {
    let items: [SpotifyCategoryItem]
}

nonisolated struct SpotifyCategoryItem: Codable, Sendable {
    let id: String
    let name: String
    let icons: [SpotifyImage]
}

nonisolated struct SpotifyCategoryPlaylistsResponse: Codable, Sendable {
    let playlists: SpotifyPlaylistsContainer
}

nonisolated struct SpotifyUserPlaylistsResponse: Codable, Sendable {
    let items: [SpotifyPlaylistItem?]
    let total: Int
}

nonisolated struct SpotifySavedTrackWrapper: Codable, Sendable {
    let added_at: String?
    let track: SpotifyTrackItem
}

nonisolated struct SpotifySavedTracksResponse: Codable, Sendable {
    let items: [SpotifySavedTrackWrapper]
    let total: Int
}

nonisolated struct SpotifyRecentlyPlayedWrapper: Codable, Sendable {
    let track: SpotifyTrackItem
    let played_at: String?
}

nonisolated struct SpotifyRecentlyPlayedResponse: Codable, Sendable {
    let items: [SpotifyRecentlyPlayedWrapper]
}

nonisolated struct SpotifyTopTracksResponse: Codable, Sendable {
    let items: [SpotifyTrackItem]
}

nonisolated struct AppleMusicLibraryPlaylist: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let artworkURL: String?
    let curatorName: String
    let trackCount: Int?
    let lastPlayedDate: Date?
    let isOwnedByUser: Bool
}

nonisolated struct AppleMusicLibraryAlbum: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let artistName: String
    let artworkURL: String?
    let trackCount: Int
}

nonisolated struct AppleMusicLibraryArtist: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let artworkURL: String?
}

nonisolated struct SpotifyAlbumResult: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let artist: String
    let imageURL: String?
    let releaseDate: String?
    let totalTracks: Int
    let externalURL: String?
    let uri: String
}

nonisolated struct SpotifyCategoryResult: Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    let iconURL: String?
}

nonisolated struct SpotifyDevicesResponse: Codable, Sendable {
    let devices: [SpotifyDevice]
}

nonisolated struct SpotifyDevice: Codable, Sendable, Identifiable {
    let id: String?
    let is_active: Bool
    let is_private_session: Bool?
    let is_restricted: Bool?
    let name: String
    let type: String
    let volume_percent: Int?
}

nonisolated struct SpotifyPlaybackState: Codable, Sendable {
    let device: SpotifyPlaybackDevice?
    let progress_ms: Int?
    let is_playing: Bool
    let item: SpotifyPlaybackItem?
    let currently_playing_type: String?
}

nonisolated struct SpotifyPlaybackDevice: Codable, Sendable {
    let id: String?
    let name: String?
    let type: String?
    let volume_percent: Int?
}

nonisolated struct SpotifyPlaybackItem: Codable, Sendable {
    let id: String?
    let name: String?
    let duration_ms: Int?
    let artists: [SpotifyArtist]?
    let album: SpotifyAlbum?
    let uri: String?
    let external_urls: SpotifyExternalURLs?
}

nonisolated struct SpotifyCurrentlyPlayingResponse: Codable, Sendable {
    let is_playing: Bool
    let item: SpotifyPlaybackItem?
    let progress_ms: Int?
}
