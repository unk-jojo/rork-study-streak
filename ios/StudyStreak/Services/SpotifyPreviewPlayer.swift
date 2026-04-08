import AVFoundation

@Observable
class SpotifyPreviewPlayer {
    var isPlaying: Bool = false
    var currentTrackID: String?
    var playbackProgress: Double = 0
    var lastError: String?
    var currentTrackTitle: String?
    var currentTrackArtist: String?
    var currentTrackArtworkURL: String?
    var currentTrackAlbum: String?

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var errorObserver: NSObjectProtocol?

    func play(trackID: String, previewURL: String, title: String? = nil, artist: String? = nil, artworkURL: String? = nil, album: String? = nil) {
        guard let url = URL(string: previewURL) else {
            lastError = "Invalid preview URL"
            return
        }

        stop()
        lastError = nil

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            lastError = "Audio session error: \(error.localizedDescription)"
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
        isPlaying = true
        playbackProgress = 0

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
                self?.stop()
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
                self?.stop()
            }
        }

        newPlayer.play()
    }

    func stop() {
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
        player?.pause()
        player = nil
        isPlaying = false
        currentTrackID = nil
        currentTrackTitle = nil
        currentTrackArtist = nil
        currentTrackArtworkURL = nil
        currentTrackAlbum = nil
        playbackProgress = 0
    }

    func togglePlayPause() {
        guard let player else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
    }
}
