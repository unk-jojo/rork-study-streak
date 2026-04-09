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
    var currentDuration: TimeInterval = 0
    var currentTime: TimeInterval = 0

    var onTrackFinished: (() -> Void)?

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var errorObserver: NSObjectProtocol?
    private var statusObserver: NSKeyValueObservation?
    private var retryCount: Int = 0
    private let maxRetries = 1

    var hasTrack: Bool {
        currentTrackID != nil
    }

    func play(trackID: String, previewURL: String, title: String? = nil, artist: String? = nil, artworkURL: String? = nil, album: String? = nil) {
        guard let url = URL(string: previewURL) else {
            lastError = "Invalid preview URL"
            return
        }

        stopInternal()
        lastError = nil
        isLoading = true
        retryCount = 0

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true, options: [])
        } catch {
            lastError = "Audio session error: \(error.localizedDescription)"
            isLoading = false
            return
        }

        currentTrackID = trackID
        currentTrackTitle = title
        currentTrackArtist = artist
        currentTrackArtworkURL = artworkURL
        currentTrackAlbum = album
        playbackProgress = 0
        currentTime = 0
        currentDuration = 0
        isPaused = false

        startPlayback(url: url)
    }

    private func startPlayback(url: URL) {
        removeObservers()
        player?.pause()
        player = nil

        let asset = AVURLAsset(url: url, options: [
            "AVURLAssetHTTPHeaderFieldsKey": ["User-Agent": "Mozilla/5.0"]
        ])
        let playerItem = AVPlayerItem(asset: asset)
        playerItem.preferredForwardBufferDuration = 10

        let newPlayer = AVPlayer(playerItem: playerItem)
        newPlayer.automaticallyWaitsToMinimizeStalling = true
        newPlayer.volume = 1.0
        player = newPlayer

        let capturedURL = url
        statusObserver = playerItem.observe(\.status, options: [.new]) { [weak self] item, _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                switch item.status {
                case .readyToPlay:
                    self.isLoading = false
                    self.isPlaying = true
                    let dur = CMTimeGetSeconds(item.duration)
                    if dur.isFinite && dur > 0 {
                        self.currentDuration = dur
                    }
                case .failed:
                    if self.retryCount < self.maxRetries {
                        self.retryCount += 1
                        try? await Task.sleep(for: .milliseconds(500))
                        guard self.currentTrackID != nil else { return }
                        self.startPlayback(url: capturedURL)
                    } else {
                        self.isLoading = false
                        self.lastError = item.error?.localizedDescription ?? "Failed to load track"
                        self.clearPlayback(notify: false)
                    }
                default:
                    break
                }
            }
        }

        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = newPlayer.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self, weak newPlayer] time in
            guard let newPlayer, let currentItem = newPlayer.currentItem else { return }
            let duration = currentItem.duration
            let durationSeconds = CMTimeGetSeconds(duration)
            let currentSeconds = CMTimeGetSeconds(time)
            if durationSeconds > 0 && durationSeconds.isFinite {
                Task { @MainActor [weak self] in
                    self?.currentTime = currentSeconds
                    self?.currentDuration = durationSeconds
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
                guard let self else { return }
                let callback = self.onTrackFinished
                self.clearPlayback(notify: false)
                callback?()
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
                self?.clearPlayback(notify: false)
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
        stopInternal()
    }

    private func stopInternal() {
        removeObservers()
        player?.pause()
        player?.replaceCurrentItem(with: nil)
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

    func seekTo(progress: Double) {
        guard let player, currentDuration > 0 else { return }
        let time = CMTime(seconds: progress * currentDuration, preferredTimescale: 600)
        player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
    }

    private func clearPlayback(notify: Bool) {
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
        currentTime = 0
        currentDuration = 0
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
        currentTime = 0
        currentDuration = 0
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

    var formattedCurrentTime: String {
        formatTime(currentTime)
    }

    var formattedDuration: String {
        formatTime(currentDuration)
    }

    private func formatTime(_ seconds: TimeInterval) -> String {
        guard seconds.isFinite && seconds >= 0 else { return "0:00" }
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%d:%02d", mins, secs)
    }
}
