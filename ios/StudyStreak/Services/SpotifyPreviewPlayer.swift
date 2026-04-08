import AVFoundation

@Observable
class SpotifyPreviewPlayer {
    var isPlaying: Bool = false
    var isPaused: Bool = false
    var currentTrackID: String?
    var playbackProgress: Double = 0
    var lastError: String?
    var currentTrackTitle: String?
    var currentTrackArtist: String?
    var currentTrackArtworkURL: String?
    var currentTrackAlbum: String?
    var isLoading: Bool = false

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var errorObserver: NSObjectProtocol?
    private var statusObserver: NSKeyValueObservation?

    var hasTrack: Bool {
        currentTrackID != nil
    }

    func play(trackID: String, previewURL: String, title: String? = nil, artist: String? = nil, artworkURL: String? = nil, album: String? = nil) {
        guard let url = URL(string: previewURL) else {
            lastError = "Invalid preview URL"
            return
        }

        stop()
        lastError = nil
        isLoading = true

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            lastError = "Audio session error: \(error.localizedDescription)"
            isLoading = false
            return
        }

        let playerItem = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: playerItem)
        newPlayer.automaticallyWaitsToMinimizeStalling = true
        player = newPlayer
        currentTrackID = trackID
        currentTrackTitle = title
        currentTrackArtist = artist
        currentTrackArtworkURL = artworkURL
        currentTrackAlbum = album
        playbackProgress = 0
        isPaused = false

        statusObserver = playerItem.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.isLoading = false
                    self.isPlaying = true
                case .failed:
                    self.isLoading = false
                    self.lastError = item.error?.localizedDescription ?? "Failed to load track"
                    self.clearPlayback()
                default:
                    break
                }
            }
        }

        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self, weak newPlayer] time in
            guard let newPlayer, let currentItem = newPlayer.currentItem else { return }
            let duration = currentItem.duration
            let durationSeconds = CMTimeGetSeconds(duration)
            let currentSeconds = CMTimeGetSeconds(time)
            if durationSeconds > 0 && durationSeconds.isFinite {
                Task { @MainActor [weak self] in
                    self?.playbackProgress = currentSeconds / durationSeconds
                }
            }
        }

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.clearPlayback()
            }
        }

        errorObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemFailedToPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] notification in
            Task { @MainActor [weak self] in
                let err = notification.userInfo?[AVPlayerItemFailedToPlayToEndTimeErrorKey] as? Error
                self?.lastError = err?.localizedDescription ?? "Playback failed"
                self?.clearPlayback()
            }
        }

        newPlayer.play()
    }

    func pause() {
        guard let player, isPlaying else { return }
        player.pause()
        isPlaying = false
        isPaused = true
    }

    func resume() {
        guard let player, isPaused else { return }
        player.play()
        isPlaying = true
        isPaused = false
    }

    func stop() {
        removeObservers()
        player?.pause()
        player = nil
        clearTrackInfo()
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else if isPaused {
            resume()
        }
    }

    private func clearPlayback() {
        removeObservers()
        player?.pause()
        player = nil
        isPlaying = false
        isPaused = false
        isLoading = false
        currentTrackID = nil
        currentTrackTitle = nil
        currentTrackArtist = nil
        currentTrackArtworkURL = nil
        currentTrackAlbum = nil
        playbackProgress = 0
    }

    private func clearTrackInfo() {
        isPlaying = false
        isPaused = false
        isLoading = false
        currentTrackID = nil
        currentTrackTitle = nil
        currentTrackArtist = nil
        currentTrackArtworkURL = nil
        currentTrackAlbum = nil
        playbackProgress = 0
    }

    private func removeObservers() {
        if let observer = timeObserver {
            player?.removeTimeObserver(observer)
            timeObserver = nil
        }
        if let endObs = endObserver {
            NotificationCenter.default.removeObserver(endObs)
            endObserver = nil
        }
        if let errObs = errorObserver {
            NotificationCenter.default.removeObserver(errObs)
            errorObserver = nil
        }
        statusObserver?.invalidate()
        statusObserver = nil
    }
}
