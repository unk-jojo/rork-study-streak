import SwiftUI
import UIKit
import MusicKit

nonisolated enum MusicSearchSource: String, CaseIterable, Sendable {
    case curated = "Curated"
    case appleMusic = "Apple Music"
    case spotify = "Spotify"
}

@Observable
class MusicViewModel {
    var isAppleMusicAuthorized: Bool = false
    var isSpotifyConnected: Bool = false
    var selectedCategory: PlaylistCategory?
    var authorizationStatus: MusicAuthorization.Status = .notDetermined
    var hasAppleMusicSubscription: Bool = false
    var searchText: String = ""
    var favoriteIDs: Set<UUID> = []
    var showFavoritesOnly: Bool = false
    var nowPlayingPlaylist: StudyPlaylist?
    var preferredService: MusicServiceType = .appleMusic
    var recentlyPlayedIDs: [UUID] = []

    var searchSource: MusicSearchSource = .curated
    var isPlayingMusic: Bool = false
    var currentTrackTitle: String = ""
    var currentArtistName: String = ""
    var currentArtworkURL: String?
    var currentAlbumName: String = ""
    var spotifyPlaylists: [SpotifyPlaylistResult] = []
    var spotifyFeaturedPlaylists: [SpotifyPlaylistResult] = []
    var spotifyNewReleases: [SpotifyAlbumResult] = []
    var spotifyCategories: [SpotifyCategoryResult] = []
    var spotifyCategoryPlaylists: [SpotifyPlaylistResult] = []
    var spotifyPlaylistTracks: [SpotifyTrackResult] = []
    var selectedSpotifyCategory: SpotifyCategoryResult?
    var userSpotifyPlaylists: [SpotifyPlaylistResult] = []
    var userSavedTracks: [SpotifyTrackResult] = []
    var userRecentlyPlayed: [SpotifyTrackResult] = []
    var userTopTracks: [SpotifyTrackResult] = []
    var isLoadingUserPlaylists: Bool = false
    var isLoadingUserSavedTracks: Bool = false
    var isLoadingUserRecentlyPlayed: Bool = false
    var isLoadingUserTopTracks: Bool = false
    var isLoadingSpotifyPlaylists: Bool = false
    var isLoadingSpotifyFeatured: Bool = false
    var isLoadingSpotifyNewReleases: Bool = false
    var isLoadingSpotifyCategories: Bool = false
    var isLoadingSpotifyCategoryPlaylists: Bool = false
    var isLoadingSpotifyPlaylistTracks: Bool = false

    var showNowPlayingSheet: Bool = false
    var appleMusicPlaylistTracks: [MusicTrackResult] = []
    var isLoadingPlaylistTracks: Bool = false
    var selectedAppleMusicPlaylist: MusicPlaylistResult?
    var libraryPlaylistTracks: [MusicTrackResult] = []
    var isLoadingLibraryPlaylistTracks: Bool = false
    var libraryBrowseSection: LibraryBrowseSection = .playlists
    var artistTopSongs: [MusicTrackResult] = []
    var isLoadingArtistSongs: Bool = false
    var selectedArtist: AppleMusicLibraryArtist?
    var showAllLibraryPlaylists: Bool = false
    var showAllLibraryAlbums: Bool = false
    var showAllLibrarySongs: Bool = false
    var showAllLibraryArtists: Bool = false

    var albumDetailTracks: [MusicTrackResult] = []
    var isLoadingAlbumTracks: Bool = false
    var selectedAlbumDetail: AppleMusicLibraryAlbum?

    var spotifyAlbumTracks: [SpotifyTrackResult] = []
    var isLoadingSpotifyAlbumTracks: Bool = false
    var isUsingSpotifyConnect: Bool = false
    var spotifyConnectTrackTitle: String = ""
    var spotifyConnectTrackArtist: String = ""
    var spotifyConnectTrackArtwork: String?
    var spotifyConnectTrackAlbum: String = ""

    var sleepTimerMinutes: Int? = nil
    var sleepTimerRemaining: TimeInterval = 0
    var isSleepTimerActive: Bool = false
    var volumeLevel: Float = 0.8
    var playbackError: String?
    var showPlaybackError: Bool = false

    nonisolated enum LibraryBrowseSection: String, CaseIterable, Sendable {
        case playlists = "Playlists"
        case albums = "Albums"
        case songs = "Songs"
        case artists = "Artists"
    }

    let musicService = MusicService()
    let spotifyPreviewPlayer = SpotifyPreviewPlayer()
    let spotifyAuth = SpotifyAuthService.shared

    var spotifyQueue: [SpotifyTrackResult] = []
    var spotifyQueueIndex: Int = -1

    private let spotifyConnectedKey = "spotify_connected"
    private let favoritesKey = "music_favorite_ids"
    private let recentKey = "music_recent_ids"
    private let preferredServiceKey = "music_preferred_service"
    private let database = DatabaseService.shared
    private var sleepTimer: Timer?
    private var playbackSyncTimer: Timer?

    var formattedSleepTimer: String {
        guard sleepTimerRemaining > 0 else { return "" }
        let mins = Int(sleepTimerRemaining) / 60
        let secs = Int(sleepTimerRemaining) % 60
        return String(format: "%d:%02d", mins, secs)
    }

    static let sleepTimerOptions: [Int] = [5, 10, 15, 30, 45, 60]

    var isAppleMusicSource: Bool {
        !spotifyPreviewPlayer.hasTrack && !isUsingSpotifyConnect && isPlayingMusic
    }

    var isSpotifyConnectSource: Bool {
        isUsingSpotifyConnect && isPlayingMusic
    }

    var currentSpotifyConnectTrackID: String? {
        musicService.currentSpotifyConnectTrackID
    }

    func isSpotifyTrackCurrentlyPlaying(_ trackID: String) -> Bool {
        if isUsingSpotifyConnect && isPlayingMusic {
            return musicService.currentSpotifyConnectTrackID == trackID
        }
        return spotifyPreviewPlayer.currentTrackID == trackID && spotifyPreviewPlayer.isPlaying
    }

    func spotifyTrackProgress(_ trackID: String) -> Double {
        if isUsingSpotifyConnect && musicService.currentSpotifyConnectTrackID == trackID {
            return musicService.spotifyConnectProgress
        }
        if spotifyPreviewPlayer.currentTrackID == trackID {
            return spotifyPreviewPlayer.playbackProgress
        }
        return 0
    }

    var filteredPlaylists: [StudyPlaylist] {
        var playlists = StudyPlaylist.curated.map { playlist in
            var p = playlist
            p.isFavorite = favoriteIDs.contains(playlist.id)
            return p
        }

        if showFavoritesOnly {
            playlists = playlists.filter { favoriteIDs.contains($0.id) }
        }

        if let category = selectedCategory {
            playlists = playlists.filter { $0.category == category }
        }

        if !searchText.isEmpty && searchSource == .curated {
            playlists = playlists.filter {
                $0.name.localizedStandardContains(searchText) ||
                $0.description.localizedStandardContains(searchText) ||
                $0.category.rawValue.localizedStandardContains(searchText)
            }
        }

        return playlists
    }

    var recentlyPlayed: [StudyPlaylist] {
        recentlyPlayedIDs.compactMap { id in
            StudyPlaylist.curated.first { $0.id == id }
        }
    }

    var featuredPlaylist: StudyPlaylist? {
        StudyPlaylist.curated.randomElement()
    }

    var hasAnyConnection: Bool {
        isAppleMusicAuthorized || isSpotifyConnected || spotifyAuth.isAuthenticated
    }

    var formattedCurrentTime: String {
        if isUsingSpotifyConnect {
            return formatTime(musicService.spotifyConnectCurrentTime)
        }
        if spotifyPreviewPlayer.hasTrack {
            return spotifyPreviewPlayer.formattedCurrentTime
        }
        return formatTime(musicService.currentPlaybackTime)
    }

    var formattedTotalDuration: String {
        if isUsingSpotifyConnect {
            return formatTime(musicService.spotifyConnectDuration)
        }
        if spotifyPreviewPlayer.hasTrack {
            return spotifyPreviewPlayer.formattedDuration
        }
        return formatTime(musicService.currentTrackDuration)
    }

    var currentProgress: Double {
        if isUsingSpotifyConnect {
            return musicService.spotifyConnectProgress
        }
        if spotifyPreviewPlayer.hasTrack {
            return spotifyPreviewPlayer.playbackProgress
        }
        return musicService.playbackProgress
    }

    init() {
        isSpotifyConnected = database.getBool(forKey: spotifyConnectedKey)
        authorizationStatus = MusicAuthorization.currentStatus
        isAppleMusicAuthorized = authorizationStatus == .authorized

        if let savedFavorites = database.getStringArray(forKey: favoritesKey) {
            favoriteIDs = Set(savedFavorites.compactMap { UUID(uuidString: $0) })
        }

        if let savedRecent = database.getStringArray(forKey: recentKey) {
            recentlyPlayedIDs = savedRecent.compactMap { UUID(uuidString: $0) }
        }

        if let savedService = database.getString(forKey: preferredServiceKey),
           let service = MusicServiceType(rawValue: savedService) {
            preferredService = service
        }

        if isAppleMusicAuthorized {
            Task { [weak self] in
                await self?.checkSubscription()
            }
        }

        musicService.onPlaybackStatusChanged = { [weak self] status in
            guard let self else { return }
            guard !self.isUsingSpotifyConnect else { return }
            guard self.spotifyPreviewPlayer.currentTrackID == nil else { return }

            let nowPlaying = status == .playing
            if self.isPlayingMusic != nowPlaying {
                self.isPlayingMusic = nowPlaying
            }

            switch status {
            case .playing:
                self.musicService.startProgressTracking()
                self.syncFromAppleMusicPlayer()
            case .paused:
                self.musicService.stopProgressTracking()
            case .stopped:
                self.musicService.stopProgressTracking()
            default:
                break
            }
        }

        musicService.onQueueEntryChanged = { [weak self] in
            guard let self else { return }
            guard !self.isUsingSpotifyConnect else { return }
            guard self.spotifyPreviewPlayer.currentTrackID == nil else { return }
            guard self.isPlayingMusic else { return }
            self.syncFromAppleMusicPlayer()
        }

        spotifyPreviewPlayer.onTrackFinished = { [weak self] in
            self?.playNextInSpotifyQueue()
        }
    }

    func performSearch() async {
        switch searchSource {
        case .curated:
            break
        case .appleMusic:
            await musicService.searchAppleMusic(query: searchText)
        case .spotify:
            musicService.lastSpotifyError = nil
            await musicService.searchSpotify(query: searchText)
            if let error = musicService.lastSpotifyError {
                showError(error)
            }
        }
    }

    func loadSpotifyPlaylists() async {
        guard musicService.hasSpotifyCredentials || spotifyAuth.isAuthenticated else { return }
        isLoadingSpotifyPlaylists = true
        musicService.lastSpotifyError = nil
        spotifyPlaylists = await musicService.fetchSpotifyStudyPlaylists()
        isLoadingSpotifyPlaylists = false
        if !spotifyPlaylists.isEmpty {
            isSpotifyConnected = true
            database.setBool(true, forKey: spotifyConnectedKey)
        }
        if let error = musicService.lastSpotifyError {
            showError(error)
        }
    }

    func loadSpotifyFeatured() async {
        guard musicService.hasSpotifyCredentials || spotifyAuth.isAuthenticated else { return }
        isLoadingSpotifyFeatured = true
        spotifyFeaturedPlaylists = await musicService.fetchSpotifyFeaturedPlaylists()
        isLoadingSpotifyFeatured = false
    }

    func loadSpotifyNewReleases() async {
        guard musicService.hasSpotifyCredentials || spotifyAuth.isAuthenticated else { return }
        isLoadingSpotifyNewReleases = true
        spotifyNewReleases = await musicService.fetchSpotifyNewReleases()
        isLoadingSpotifyNewReleases = false
    }

    func loadSpotifyCategories() async {
        guard musicService.hasSpotifyCredentials || spotifyAuth.isAuthenticated else { return }
        isLoadingSpotifyCategories = true
        spotifyCategories = await musicService.fetchSpotifyCategories()
        isLoadingSpotifyCategories = false
    }

    func loadSpotifyCategoryPlaylists(_ category: SpotifyCategoryResult) async {
        selectedSpotifyCategory = category
        isLoadingSpotifyCategoryPlaylists = true
        spotifyCategoryPlaylists = await musicService.fetchSpotifyCategoryPlaylists(categoryID: category.id)
        isLoadingSpotifyCategoryPlaylists = false
    }

    func loadSpotifyPlaylistTracks(_ playlist: SpotifyPlaylistResult) async {
        isLoadingSpotifyPlaylistTracks = true
        musicService.lastSpotifyError = nil
        spotifyPlaylistTracks = await musicService.fetchSpotifyPlaylistTracks(playlistID: playlist.id)
        isLoadingSpotifyPlaylistTracks = false
        if let error = musicService.lastSpotifyError {
            showError(error)
        }
    }

    func openSpotifyAlbum(_ album: SpotifyAlbumResult) {
        let spotifyAppURI = album.uri
        if let appURL = URL(string: spotifyAppURI), UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = album.externalURL, let url = URL(string: webURL) {
            UIApplication.shared.open(url)
        }
    }

    func loadSpotifyAlbumTracks(_ album: SpotifyAlbumResult) async {
        isLoadingSpotifyAlbumTracks = true
        musicService.lastSpotifyError = nil
        spotifyAlbumTracks = await musicService.fetchSpotifyAlbumTracks(albumID: album.id)
        isLoadingSpotifyAlbumTracks = false
        if let error = musicService.lastSpotifyError {
            showError(error)
        }
    }

    func loadAppleMusicRecommendations() async {
        guard isAppleMusicAuthorized else { return }
        await musicService.fetchAppleMusicRecommendations()
    }

    func loadAppleMusicLibrary() async {
        guard isAppleMusicAuthorized else { return }
        async let playlists: () = musicService.fetchLibraryPlaylists()
        async let recent: () = musicService.fetchLibraryRecentlyPlayed()
        async let albums: () = musicService.fetchLibraryRecentlyAdded()
        async let songs: () = musicService.fetchLibrarySongs()
        async let artists: () = musicService.fetchLibraryArtists()
        _ = await (playlists, recent, albums, songs, artists)
    }

    func playAllLibrarySongs(shuffle: Bool) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = shuffle ? "Shuffled Library" : "Library"
        currentArtistName = "All Songs"
        currentArtworkURL = nil
        currentAlbumName = ""
        await musicService.playAllLibrarySongs(shuffle: shuffle)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func loadArtistTopSongs(_ artist: AppleMusicLibraryArtist) async {
        isLoadingArtistSongs = true
        selectedArtist = artist
        artistTopSongs = await musicService.fetchArtistTopSongs(id: artist.id)
        isLoadingArtistSongs = false
    }

    func loadLibraryPlaylistTracks(_ playlist: AppleMusicLibraryPlaylist) async {
        isLoadingLibraryPlaylistTracks = true
        libraryPlaylistTracks = await musicService.fetchLibraryPlaylistTracks(id: playlist.id)
        isLoadingLibraryPlaylistTracks = false
    }

    func playLibraryPlaylist(_ playlist: AppleMusicLibraryPlaylist) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = playlist.name
        currentArtistName = playlist.curatorName
        currentArtworkURL = playlist.artworkURL
        currentAlbumName = ""
        await musicService.playLibraryPlaylist(id: playlist.id)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func playLibraryAlbum(_ album: AppleMusicLibraryAlbum) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = album.title
        currentArtistName = album.artistName
        currentArtworkURL = album.artworkURL
        currentAlbumName = album.title
        await musicService.playAlbum(id: album.id)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func loadAlbumTracks(_ album: AppleMusicLibraryAlbum) async {
        selectedAlbumDetail = album
        isLoadingAlbumTracks = true
        albumDetailTracks = await musicService.fetchAlbumTracks(id: album.id)
        isLoadingAlbumTracks = false
    }

    func playAlbumTrack(_ track: MusicTrackResult, in album: AppleMusicLibraryAlbum) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL ?? album.artworkURL
        currentAlbumName = album.title

        guard let trackID = track.appleMusicID else { return }
        await musicService.playAlbumStartingAt(albumID: album.id, trackID: trackID)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func playSearchResultsStartingAt(_ track: MusicTrackResult, from results: [MusicTrackResult]) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL
        currentAlbumName = track.albumName

        guard let trackID = track.appleMusicID else { return }
        await musicService.playSongsStartingAt(songs: results, startID: trackID)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func loadAppleMusicPlaylistTracks(_ playlist: MusicPlaylistResult) async {
        isLoadingPlaylistTracks = true
        selectedAppleMusicPlaylist = playlist
        appleMusicPlaylistTracks = await musicService.fetchAppleMusicPlaylistTracks(id: playlist.id)
        isLoadingPlaylistTracks = false
    }

    func playAppleMusicPlaylist(_ playlist: MusicPlaylistResult) async {
        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = playlist.name
        currentArtistName = playlist.curatorName
        currentArtworkURL = playlist.artworkURL
        currentAlbumName = ""

        await musicService.playAppleMusicPlaylist(id: playlist.id)
        if let error = musicService.lastPlaybackError {
            showError(error)
        } else {
            isPlayingMusic = true
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func playAppleMusicTrack(_ track: MusicTrackResult) async {
        guard let appleMusicID = track.appleMusicID else { return }

        stopSpotifyAndPrepareAppleMusic()
        playbackError = nil
        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL
        currentAlbumName = track.albumName

        if track.isLibraryItem {
            await musicService.playLibrarySong(id: appleMusicID)
            if let error = musicService.lastPlaybackError {
                showError(error)
            } else {
                isPlayingMusic = true
                try? await Task.sleep(for: .milliseconds(300))
                syncFromAppleMusicPlayer()
            }
        } else {
            await musicService.playCatalogSong(id: appleMusicID)
            if let error = musicService.lastPlaybackError {
                showError(error)
            } else {
                isPlayingMusic = true
                try? await Task.sleep(for: .milliseconds(300))
                syncFromAppleMusicPlayer()
            }
        }
    }

    func playSpotifyTrack(_ track: SpotifyTrackResult) {
        if isUsingSpotifyConnect && musicService.spotifyConnectIsPlaying && currentTrackTitle == track.title {
            Task { await toggleSpotifyConnectPlayPause() }
            return
        }

        if !isUsingSpotifyConnect && spotifyPreviewPlayer.currentTrackID == track.id {
            spotifyPreviewPlayer.togglePlayPause()
            isPlayingMusic = spotifyPreviewPlayer.isPlaying
            return
        }

        playbackError = nil
        stopAppleMusicPlayer()

        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL
        currentAlbumName = track.albumName

        if spotifyAuth.isAuthenticated {
            Task {
                await playViaSpotifyConnect(track)
            }
        } else if let previewURL = track.previewURL, !previewURL.isEmpty {
            stopSpotifyConnect()
            isPlayingMusic = true
            spotifyPreviewPlayer.play(
                trackID: track.id,
                previewURL: previewURL,
                title: track.title,
                artist: track.artist,
                artworkURL: track.artworkURL,
                album: track.albumName
            )
        } else {
            Task {
                await fetchAndPlaySpotifyPreview(track)
            }
        }
    }

    private func playViaSpotifyConnect(_ track: SpotifyTrackResult) async {
        spotifyPreviewPlayer.stop()
        isPlayingMusic = true
        isUsingSpotifyConnect = true
        musicService.currentSpotifyConnectTrackID = track.id
        musicService.currentSpotifyConnectTrackURI = track.spotifyURI

        let success = await musicService.playSpotifyViaConnect(uri: track.spotifyURI)
        if success {
            spotifyConnectTrackTitle = track.title
            spotifyConnectTrackArtist = track.artist
            spotifyConnectTrackArtwork = track.artworkURL
            spotifyConnectTrackAlbum = track.albumName
            try? await Task.sleep(for: .milliseconds(500))
            await musicService.fetchCurrentSpotifyPlayback()
        } else {
            isUsingSpotifyConnect = false
            musicService.currentSpotifyConnectTrackID = nil
            musicService.currentSpotifyConnectTrackURI = nil
            if let previewURL = track.previewURL, !previewURL.isEmpty {
                spotifyPreviewPlayer.play(
                    trackID: track.id,
                    previewURL: previewURL,
                    title: track.title,
                    artist: track.artist,
                    artworkURL: track.artworkURL,
                    album: track.albumName
                )
            } else {
                await fetchAndPlaySpotifyPreview(track)
            }
        }
    }

    private func toggleSpotifyConnectPlayPause() async {
        if musicService.spotifyConnectIsPlaying {
            let success = await musicService.pauseSpotifyConnect()
            if success { isPlayingMusic = false }
        } else {
            let success = await musicService.resumeSpotifyConnect()
            if success { isPlayingMusic = true }
        }
    }

    func playSpotifyTrackFromQueue(_ track: SpotifyTrackResult, queue: [SpotifyTrackResult]) {
        spotifyQueue = queue
        spotifyQueueIndex = queue.firstIndex(where: { $0.id == track.id }) ?? 0
        playSpotifyTrack(track)
    }

    func playSpotifyPlaylistViaConnect(_ playlist: SpotifyPlaylistResult) {
        guard spotifyAuth.isAuthenticated else {
            openSpotifyPlaylist(playlist)
            return
        }

        playbackError = nil
        stopAppleMusicPlayer()
        spotifyPreviewPlayer.stop()

        currentTrackTitle = playlist.name
        currentArtistName = playlist.ownerName
        currentArtworkURL = playlist.imageURL
        currentAlbumName = ""
        isPlayingMusic = true
        isUsingSpotifyConnect = true
        musicService.currentSpotifyConnectTrackID = nil

        Task {
            let playlistURI = "spotify:playlist:\(playlist.id)"
            let success = await musicService.playSpotifyPlaylistViaConnect(playlistURI: playlistURI)
            if success {
                try? await Task.sleep(for: .milliseconds(800))
                await syncSpotifyConnectState()
            } else {
                isUsingSpotifyConnect = false
                isPlayingMusic = false
                showError(musicService.lastSpotifyError ?? "Could not start playback. Open Spotify on a device first.")
            }
        }
    }

    func skipSpotifyForward() {
        if isUsingSpotifyConnect {
            Task {
                let success = await musicService.skipNextSpotifyConnect()
                if success { await syncSpotifyConnectState() }
            }
            return
        }
        guard !spotifyQueue.isEmpty else { return }
        let nextIndex = spotifyQueueIndex + 1
        guard nextIndex < spotifyQueue.count else {
            spotifyPreviewPlayer.stop()
            isPlayingMusic = false
            return
        }
        spotifyQueueIndex = nextIndex
        let nextTrack = spotifyQueue[nextIndex]
        playSpotifyTrackDirectly(nextTrack)
    }

    func skipSpotifyBackward() {
        if isUsingSpotifyConnect {
            Task {
                let success = await musicService.skipPrevSpotifyConnect()
                if success { await syncSpotifyConnectState() }
            }
            return
        }
        guard !spotifyQueue.isEmpty else { return }
        if spotifyPreviewPlayer.currentTime > 3 {
            spotifyPreviewPlayer.seekTo(progress: 0)
            return
        }
        let prevIndex = spotifyQueueIndex - 1
        guard prevIndex >= 0 else {
            spotifyPreviewPlayer.seekTo(progress: 0)
            return
        }
        spotifyQueueIndex = prevIndex
        let prevTrack = spotifyQueue[prevIndex]
        playSpotifyTrackDirectly(prevTrack)
    }

    private func stopAppleMusicPlayer() {
        let player = ApplicationMusicPlayer.shared
        if player.state.playbackStatus == .playing || player.state.playbackStatus == .paused {
            player.pause()
        }
        musicService.stopProgressTracking()
        musicService.appleMusicPlaybackStatus = .stopped
    }

    private func playSpotifyTrackDirectly(_ track: SpotifyTrackResult) {
        playbackError = nil
        stopAppleMusicPlayer()

        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL
        currentAlbumName = track.albumName

        if isUsingSpotifyConnect || spotifyAuth.isAuthenticated {
            Task { await playViaSpotifyConnect(track) }
            return
        }

        if let previewURL = track.previewURL, !previewURL.isEmpty {
            isPlayingMusic = true
            spotifyPreviewPlayer.play(
                trackID: track.id,
                previewURL: previewURL,
                title: track.title,
                artist: track.artist,
                artworkURL: track.artworkURL,
                album: track.albumName
            )
        } else {
            Task {
                await fetchAndPlaySpotifyPreview(track)
            }
        }
    }

    private func playNextInSpotifyQueue() {
        guard !spotifyQueue.isEmpty else {
            isPlayingMusic = false
            currentTrackTitle = ""
            currentArtistName = ""
            currentArtworkURL = nil
            currentAlbumName = ""
            return
        }
        let nextIndex = spotifyQueueIndex + 1
        if nextIndex < spotifyQueue.count {
            spotifyQueueIndex = nextIndex
            playSpotifyTrackDirectly(spotifyQueue[nextIndex])
        } else {
            spotifyQueue = []
            spotifyQueueIndex = -1
            isPlayingMusic = false
        }
    }

    private func fetchAndPlaySpotifyPreview(_ track: SpotifyTrackResult) async {
        spotifyPreviewPlayer.isLoading = true

        if let previewURL = await musicService.fetchSpotifyTrackPreviewURL(trackID: track.id), !previewURL.isEmpty {
            spotifyPreviewPlayer.play(
                trackID: track.id,
                previewURL: previewURL,
                title: track.title,
                artist: track.artist,
                artworkURL: track.artworkURL,
                album: track.albumName
            )
            isPlayingMusic = true
        } else {
            spotifyPreviewPlayer.isLoading = false
            if !spotifyQueue.isEmpty && spotifyQueueIndex + 1 < spotifyQueue.count {
                playNextInSpotifyQueue()
            } else {
                isPlayingMusic = false
                showError("No preview available for this track")
                openSpotifyTrack(track)
            }
        }
    }

    func openSpotifyTrack(_ track: SpotifyTrackResult) {
        currentTrackTitle = track.title
        currentArtistName = track.artist
        currentArtworkURL = track.artworkURL

        let spotifyAppURI = track.spotifyURI
        if let appURL = URL(string: spotifyAppURI), UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let webURL = track.externalURL, let url = URL(string: webURL) {
            UIApplication.shared.open(url)
        }
    }

    func openSpotifyPlaylist(_ playlist: SpotifyPlaylistResult) {
        guard let urlString = playlist.externalURL else { return }
        let spotifyAppURL = urlString.replacingOccurrences(of: "https://open.spotify.com/", with: "spotify://")
        if let appURL = URL(string: spotifyAppURL), UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }

    func togglePlayPause() {
        if isUsingSpotifyConnect {
            Task { await toggleSpotifyConnectPlayPause() }
            return
        }

        if spotifyPreviewPlayer.isPlaying || spotifyPreviewPlayer.isPaused {
            spotifyPreviewPlayer.togglePlayPause()
            isPlayingMusic = spotifyPreviewPlayer.isPlaying
            return
        }

        let player = ApplicationMusicPlayer.shared
        let status = player.state.playbackStatus
        if status == .playing {
            player.pause()
            isPlayingMusic = false
            musicService.stopProgressTracking()
        } else if status == .paused {
            Task {
                do {
                    musicService.configureAudioSessionForAppleMusic()
                    try await player.play()
                    isPlayingMusic = true
                    musicService.startProgressTracking()
                    try? await Task.sleep(for: .milliseconds(300))
                    syncFromAppleMusicPlayer()
                } catch {
                    showError(musicService.mapPlaybackError(error))
                }
            }
        } else if !player.queue.entries.isEmpty {
            Task {
                do {
                    musicService.configureAudioSessionForAppleMusic()
                    try await player.play()
                    isPlayingMusic = true
                    musicService.startProgressTracking()
                    try? await Task.sleep(for: .milliseconds(300))
                    syncFromAppleMusicPlayer()
                } catch {
                    showError(musicService.mapPlaybackError(error))
                }
            }
        }
    }

    func stopPlayback() {
        if isUsingSpotifyConnect {
            let service = musicService
            Task { _ = await service.pauseSpotifyConnect() }
        }
        stopSpotifyConnect()
        spotifyPreviewPlayer.stop()
        spotifyQueue = []
        spotifyQueueIndex = -1
        stopAppleMusicPlayer()
        isPlayingMusic = false
        currentTrackTitle = ""
        currentArtistName = ""
        currentArtworkURL = nil
        currentAlbumName = ""
    }

    private func stopSpotifyConnect() {
        isUsingSpotifyConnect = false
        musicService.stopSpotifyConnect()
        spotifyConnectTrackTitle = ""
        spotifyConnectTrackArtist = ""
        spotifyConnectTrackArtwork = nil
        spotifyConnectTrackAlbum = ""
    }

    func playSpotifyAlbumViaConnect(_ album: SpotifyAlbumResult) {
        guard spotifyAuth.isAuthenticated else {
            openSpotifyAlbum(album)
            return
        }

        playbackError = nil
        stopAppleMusicPlayer()
        spotifyPreviewPlayer.stop()

        currentTrackTitle = album.name
        currentArtistName = album.artist
        currentArtworkURL = album.imageURL
        currentAlbumName = album.name
        isPlayingMusic = true
        isUsingSpotifyConnect = true

        Task {
            let albumURI = "spotify:album:\(album.id)"
            let success = await musicService.playSpotifyAlbumViaConnect(albumURI: albumURI)
            if success {
                try? await Task.sleep(for: .milliseconds(800))
                await syncSpotifyConnectState()
            } else {
                isUsingSpotifyConnect = false
                isPlayingMusic = false
                showError(musicService.lastSpotifyError ?? "Could not start playback. Open Spotify on a device first.")
            }
        }
    }

    private func syncSpotifyConnectState() async {
        await musicService.fetchCurrentSpotifyPlayback()
        if let item = await fetchConnectNowPlaying() {
            currentTrackTitle = item.name ?? currentTrackTitle
            currentArtistName = item.artists?.map(\.name).joined(separator: ", ") ?? currentArtistName
            if let artwork = item.album?.images.first?.url {
                currentArtworkURL = artwork
            }
            currentAlbumName = item.album?.name ?? currentAlbumName
            if let trackID = item.id {
                musicService.currentSpotifyConnectTrackID = trackID
            }
            if let trackURI = item.uri {
                musicService.currentSpotifyConnectTrackURI = trackURI
            }
        }
        isPlayingMusic = musicService.spotifyConnectIsPlaying
    }

    private func fetchConnectNowPlaying() async -> SpotifyPlaybackItem? {
        guard let token = await spotifyAuth.getValidToken() else { return nil }
        guard let url = URL(string: "https://api.spotify.com/v1/me/player/currently-playing") else { return nil }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else { return nil }
            let decoded = try JSONDecoder().decode(SpotifyCurrentlyPlayingResponse.self, from: data)
            return decoded.item
        } catch {
            return nil
        }
    }

    func skipForward() {
        if isUsingSpotifyConnect {
            skipSpotifyForward()
            return
        }
        if spotifyPreviewPlayer.hasTrack || !spotifyQueue.isEmpty {
            skipSpotifyForward()
            return
        }
        Task {
            try? await ApplicationMusicPlayer.shared.skipToNextEntry()
            try? await Task.sleep(for: .milliseconds(300))
            syncFromAppleMusicPlayer()
        }
    }

    func skipBackward() {
        if isUsingSpotifyConnect {
            skipSpotifyBackward()
            return
        }
        if spotifyPreviewPlayer.hasTrack || !spotifyQueue.isEmpty {
            skipSpotifyBackward()
            return
        }
        let player = ApplicationMusicPlayer.shared
        if player.playbackTime > 3 {
            player.playbackTime = 0
        } else {
            Task {
                try? await player.skipToPreviousEntry()
                try? await Task.sleep(for: .milliseconds(300))
                syncFromAppleMusicPlayer()
            }
        }
    }

    func seekTo(_ progress: Double) {
        if isUsingSpotifyConnect {
            let positionMs = Int(progress * musicService.spotifyConnectDuration * 1000)
            Task { await musicService.seekSpotifyConnect(positionMs: positionMs) }
            musicService.spotifyConnectCurrentTime = progress * musicService.spotifyConnectDuration
            musicService.spotifyConnectProgress = progress
            return
        }
        if spotifyPreviewPlayer.hasTrack {
            spotifyPreviewPlayer.seekTo(progress: progress)
        } else {
            musicService.seekTo(progress: progress)
        }
    }

    func toggleShuffle() {
        musicService.toggleShuffle()
    }

    func toggleRepeat() {
        musicService.toggleRepeat()
    }

    func requestAppleMusicAccess() async {
        let status = await MusicAuthorization.request()
        authorizationStatus = status
        isAppleMusicAuthorized = status == .authorized
        if status == .authorized {
            preferredService = .appleMusic
            savePrefService()
            await checkSubscription()
            await loadAppleMusicRecommendations()
        }
    }

    func checkSubscription() async {
        do {
            let subscription = try await MusicSubscription.current
            hasAppleMusicSubscription = subscription.canPlayCatalogContent
        } catch {
            hasAppleMusicSubscription = false
        }
    }

    func toggleFavorite(_ playlist: StudyPlaylist) {
        if favoriteIDs.contains(playlist.id) {
            favoriteIDs.remove(playlist.id)
        } else {
            favoriteIDs.insert(playlist.id)
        }
        saveFavorites()
    }

    func isFavorite(_ playlist: StudyPlaylist) -> Bool {
        favoriteIDs.contains(playlist.id)
    }

    func playPlaylist(_ playlist: StudyPlaylist) {
        nowPlayingPlaylist = playlist
        addToRecent(playlist)

        if preferredService == .appleMusic && isAppleMusicAuthorized {
            openInAppleMusic(playlist)
        } else if preferredService == .spotify && isSpotifyConnected {
            openInSpotify(playlist)
        } else if isAppleMusicAuthorized {
            openInAppleMusic(playlist)
        } else if isSpotifyConnected {
            openInSpotify(playlist)
        }
    }

    func openInAppleMusic(_ playlist: StudyPlaylist) {
        guard let urlString = playlist.appleMusicURL,
              let url = URL(string: urlString) else { return }
        addToRecent(playlist)
        nowPlayingPlaylist = playlist
        UIApplication.shared.open(url)
    }

    func openInSpotify(_ playlist: StudyPlaylist) {
        guard let urlString = playlist.spotifyURL,
              let url = URL(string: urlString) else { return }
        addToRecent(playlist)
        nowPlayingPlaylist = playlist

        let spotifyAppURL = urlString.replacingOccurrences(of: "https://open.spotify.com/", with: "spotify://")
        if let appURL = URL(string: spotifyAppURL), UIApplication.shared.canOpenURL(appURL) {
            UIApplication.shared.open(appURL)
        } else {
            UIApplication.shared.open(url)
        }
    }

    func connectSpotify() {
        isSpotifyConnected = true
        database.setBool(true, forKey: spotifyConnectedKey)
        preferredService = .spotify
        savePrefService()
    }

    func disconnectSpotify() {
        isSpotifyConnected = false
        database.setBool(false, forKey: spotifyConnectedKey)
        spotifyAuth.logout()
        userSpotifyPlaylists = []
        userSavedTracks = []
        userRecentlyPlayed = []
        userTopTracks = []
        if preferredService == .spotify {
            preferredService = .appleMusic
            savePrefService()
        }
    }

    func authenticateSpotify() async {
        await spotifyAuth.authenticate()
        if spotifyAuth.isAuthenticated {
            isSpotifyConnected = true
            database.setBool(true, forKey: spotifyConnectedKey)
            preferredService = .spotify
            savePrefService()
            await loadUserSpotifyData()
        }
    }

    func loadUserSpotifyData() async {
        guard spotifyAuth.isAuthenticated else { return }
        async let playlists: () = loadUserPlaylists()
        async let saved: () = loadUserSavedTracks()
        async let recent: () = loadUserRecentlyPlayed()
        async let top: () = loadUserTopTracks()
        _ = await (playlists, saved, recent, top)
    }

    func loadUserPlaylists() async {
        guard spotifyAuth.isAuthenticated else { return }
        isLoadingUserPlaylists = true
        userSpotifyPlaylists = await musicService.fetchUserPlaylists()
        isLoadingUserPlaylists = false
    }

    func loadUserSavedTracks() async {
        guard spotifyAuth.isAuthenticated else { return }
        isLoadingUserSavedTracks = true
        userSavedTracks = await musicService.fetchUserSavedTracks()
        isLoadingUserSavedTracks = false
    }

    func loadUserRecentlyPlayed() async {
        guard spotifyAuth.isAuthenticated else { return }
        isLoadingUserRecentlyPlayed = true
        userRecentlyPlayed = await musicService.fetchUserRecentlyPlayed()
        isLoadingUserRecentlyPlayed = false
    }

    func loadUserTopTracks() async {
        guard spotifyAuth.isAuthenticated else { return }
        isLoadingUserTopTracks = true
        userTopTracks = await musicService.fetchUserTopTracks()
        isLoadingUserTopTracks = false
    }

    func setPreferredService(_ service: MusicServiceType) {
        preferredService = service
        savePrefService()
    }

    private func stopSpotifyAndPrepareAppleMusic() {
        spotifyPreviewPlayer.stop()
        if isUsingSpotifyConnect {
            let service = musicService
            Task { _ = await service.pauseSpotifyConnect() }
        }
        stopSpotifyConnect()
        spotifyQueue = []
        spotifyQueueIndex = -1
        musicService.configureAudioSessionForAppleMusic()
    }

    private func syncFromAppleMusicPlayer() {
        musicService.syncPlaybackState()
        musicService.syncQueueState()
        if let title = musicService.currentEntryTitle {
            currentTrackTitle = title
        }
        if let artist = musicService.currentEntryArtist {
            currentArtistName = artist
        }
        if let artwork = musicService.currentEntryArtworkURL {
            currentArtworkURL = artwork
        }
        if let album = musicService.currentEntryAlbum {
            currentAlbumName = album
        }
    }

    private func addToRecent(_ playlist: StudyPlaylist) {
        recentlyPlayedIDs.removeAll { $0 == playlist.id }
        recentlyPlayedIDs.insert(playlist.id, at: 0)
        if recentlyPlayedIDs.count > 6 {
            recentlyPlayedIDs = Array(recentlyPlayedIDs.prefix(6))
        }
        database.setStringArray(recentlyPlayedIDs.map(\.uuidString), forKey: recentKey)
    }

    private func saveFavorites() {
        database.setStringArray(favoriteIDs.map(\.uuidString), forKey: favoritesKey)
    }

    func startSleepTimer(minutes: Int) {
        cancelSleepTimer()
        sleepTimerMinutes = minutes
        sleepTimerRemaining = TimeInterval(minutes * 60)
        isSleepTimerActive = true
        sleepTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.sleepTimerRemaining -= 1
                if self.sleepTimerRemaining <= 0 {
                    self.stopPlayback()
                    self.cancelSleepTimer()
                }
            }
        }
    }

    func cancelSleepTimer() {
        sleepTimer?.invalidate()
        sleepTimer = nil
        sleepTimerMinutes = nil
        sleepTimerRemaining = 0
        isSleepTimerActive = false
    }

    private func showError(_ message: String) {
        playbackError = message
        showPlaybackError = true
    }

    private func savePrefService() {
        database.setString(preferredService.rawValue, forKey: preferredServiceKey)
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
