import Foundation

nonisolated enum MusicServiceType: String, Codable, Sendable, CaseIterable {
    case appleMusic = "Apple Music"
    case spotify = "Spotify"
}

nonisolated enum PlaylistCategory: String, Codable, Sendable, CaseIterable {
    case lofi = "Lo-Fi & Chill"
    case classical = "Classical Focus"
    case ambient = "Ambient & Nature"
    case jazz = "Jazz Study"
    case electronic = "Electronic Focus"
    case stressRelief = "Stress Relief"
    case coffeeShop = "Coffee Shop"
    case binaural = "Binaural Beats"

    var iconName: String {
        switch self {
        case .lofi: return "headphones"
        case .classical: return "pianokeys"
        case .ambient: return "leaf.fill"
        case .jazz: return "music.quarternote.3"
        case .electronic: return "waveform"
        case .stressRelief: return "heart.circle.fill"
        case .coffeeShop: return "cup.and.saucer.fill"
        case .binaural: return "brain.head.profile.fill"
        }
    }

    var gradientColors: [String] {
        switch self {
        case .lofi: return ["purple", "pink"]
        case .classical: return ["orange", "red"]
        case .ambient: return ["green", "teal"]
        case .jazz: return ["blue", "indigo"]
        case .electronic: return ["cyan", "blue"]
        case .stressRelief: return ["pink", "purple"]
        case .coffeeShop: return ["orange", "red"]
        case .binaural: return ["indigo", "purple"]
        }
    }

    var mood: String {
        switch self {
        case .lofi: return "Relaxed"
        case .classical: return "Inspired"
        case .ambient: return "Peaceful"
        case .jazz: return "Smooth"
        case .electronic: return "Energized"
        case .stressRelief: return "Calm"
        case .coffeeShop: return "Cozy"
        case .binaural: return "Deep Focus"
        }
    }
}

nonisolated struct StudyPlaylist: Identifiable, Codable, Sendable {
    let id: UUID
    let name: String
    let description: String
    let category: PlaylistCategory
    let appleMusicURL: String?
    let spotifyURL: String?
    let trackCount: Int
    let durationMinutes: Int
    var isFavorite: Bool

    init(id: UUID = UUID(), name: String, description: String, category: PlaylistCategory, appleMusicURL: String? = nil, spotifyURL: String? = nil, trackCount: Int, durationMinutes: Int, isFavorite: Bool = false) {
        self.id = id
        self.name = name
        self.description = description
        self.category = category
        self.appleMusicURL = appleMusicURL
        self.spotifyURL = spotifyURL
        self.trackCount = trackCount
        self.durationMinutes = durationMinutes
        self.isFavorite = isFavorite
    }

    var formattedDuration: String {
        let hours = durationMinutes / 60
        let mins = durationMinutes % 60
        if hours > 0 && mins > 0 {
            return "\(hours)h \(mins)m"
        } else if hours > 0 {
            return "\(hours)h"
        }
        return "\(mins)m"
    }

    static let curated: [StudyPlaylist] = [
        StudyPlaylist(
            name: "Lo-Fi Study Beats",
            description: "Chill beats to help you focus and study",
            category: .lofi,
            appleMusicURL: "https://music.apple.com/us/playlist/lofi-beats/pl.u-oZyllD0TRlXkNj",
            spotifyURL: "https://open.spotify.com/playlist/0vvXsWCC9xrXsKd4FyS8kM",
            trackCount: 50,
            durationMinutes: 180
        ),
        StudyPlaylist(
            name: "Late Night Lo-Fi",
            description: "Mellow vibes for those late study sessions",
            category: .lofi,
            appleMusicURL: "https://music.apple.com/us/playlist/lofi-beats/pl.u-oZyllD0TRlXkNj",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DWYoYGBbGKurt",
            trackCount: 60,
            durationMinutes: 210
        ),
        StudyPlaylist(
            name: "Deep Focus",
            description: "Intense concentration music for deep work",
            category: .electronic,
            appleMusicURL: "https://music.apple.com/us/playlist/pure-focus/pl.da71c4578e0f4b2e8b5e1370e4e1a5c9",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DWZeKCadgRdKQ",
            trackCount: 80,
            durationMinutes: 240
        ),
        StudyPlaylist(
            name: "Electronic Study",
            description: "Upbeat electronic beats for active studying",
            category: .electronic,
            appleMusicURL: "https://music.apple.com/us/playlist/pure-focus/pl.da71c4578e0f4b2e8b5e1370e4e1a5c9",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX5trt9i14X7j",
            trackCount: 45,
            durationMinutes: 165
        ),
        StudyPlaylist(
            name: "Classical for Studying",
            description: "Mozart, Bach, and Beethoven for productivity",
            category: .classical,
            appleMusicURL: "https://music.apple.com/us/playlist/classical-for-studying/pl.cfb53c08c5b74c55a64e6f648175d3c0",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DWWEJlAGA9gs0",
            trackCount: 60,
            durationMinutes: 200
        ),
        StudyPlaylist(
            name: "Piano Concertos",
            description: "Grand piano works for an inspired study session",
            category: .classical,
            appleMusicURL: "https://music.apple.com/us/playlist/classical-for-studying/pl.cfb53c08c5b74c55a64e6f648175d3c0",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX4sWSpwq3LiO",
            trackCount: 35,
            durationMinutes: 175
        ),
        StudyPlaylist(
            name: "Nature Sounds",
            description: "Rain, ocean waves, and forest ambience",
            category: .ambient,
            appleMusicURL: "https://music.apple.com/us/playlist/nature-sounds/pl.567c541f63414ae3823ae14e8e1b1860",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX4PP3DA4J0N8",
            trackCount: 30,
            durationMinutes: 150
        ),
        StudyPlaylist(
            name: "Rainfall",
            description: "Gentle rain sounds for deep concentration",
            category: .ambient,
            appleMusicURL: "https://music.apple.com/us/playlist/nature-sounds/pl.567c541f63414ae3823ae14e8e1b1860",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DXbcPC6Vvqudd",
            trackCount: 25,
            durationMinutes: 120
        ),
        StudyPlaylist(
            name: "Jazz Café Study",
            description: "Mellow jazz to keep you in the zone",
            category: .jazz,
            appleMusicURL: "https://music.apple.com/us/playlist/jazz-chill/pl.d71d4eb9ba264218ab798a0c8b0bfbd4",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX0SM0LYsmbMT",
            trackCount: 40,
            durationMinutes: 160
        ),
        StudyPlaylist(
            name: "Smooth Jazz Vibes",
            description: "Saxophone and keys for a smooth study flow",
            category: .jazz,
            appleMusicURL: "https://music.apple.com/us/playlist/jazz-chill/pl.d71d4eb9ba264218ab798a0c8b0bfbd4",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DXbITWG1ZJKYt",
            trackCount: 50,
            durationMinutes: 190
        ),
        StudyPlaylist(
            name: "Stress Relief",
            description: "Calming melodies to ease anxiety and tension",
            category: .stressRelief,
            appleMusicURL: "https://music.apple.com/us/playlist/stress-relief/pl.e4c0c03dcb1f4e0ea4ae815df28e39a1",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DWXe9gFZP0gtP",
            trackCount: 45,
            durationMinutes: 170
        ),
        StudyPlaylist(
            name: "Peaceful Piano",
            description: "Soft piano pieces for relaxation and focus",
            category: .stressRelief,
            appleMusicURL: "https://music.apple.com/us/playlist/peaceful-piano/pl.405b75b4c1d3412c89b3bfac4e58be0b",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX4sWSpwq3LiO",
            trackCount: 55,
            durationMinutes: 210
        ),
        StudyPlaylist(
            name: "Coffee Shop Ambience",
            description: "Background chatter and gentle tunes",
            category: .coffeeShop,
            appleMusicURL: "https://music.apple.com/us/playlist/coffeehouse-blend/pl.2b0e6e332fdf4b7a91164da3162127b5",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX6ziVCJnEm59",
            trackCount: 40,
            durationMinutes: 150
        ),
        StudyPlaylist(
            name: "Indie Coffee House",
            description: "Indie acoustic tracks for a cozy study vibe",
            category: .coffeeShop,
            appleMusicURL: "https://music.apple.com/us/playlist/coffeehouse-blend/pl.2b0e6e332fdf4b7a91164da3162127b5",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX2sUQwD7tbmL",
            trackCount: 35,
            durationMinutes: 130
        ),
        StudyPlaylist(
            name: "Alpha Waves Focus",
            description: "Binaural beats tuned for concentration",
            category: .binaural,
            appleMusicURL: "https://music.apple.com/us/playlist/focus-binaural-beats/pl.e4c0c03dcb1f4e0ea4ae815df28e39a1",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DX7EF8wVxBVhG",
            trackCount: 20,
            durationMinutes: 120
        ),
        StudyPlaylist(
            name: "Theta Study Waves",
            description: "Deep theta frequencies for memory retention",
            category: .binaural,
            appleMusicURL: "https://music.apple.com/us/playlist/focus-binaural-beats/pl.e4c0c03dcb1f4e0ea4ae815df28e39a1",
            spotifyURL: "https://open.spotify.com/playlist/37i9dQZF1DWZd79rJ6a7lp",
            trackCount: 15,
            durationMinutes: 90
        ),
    ]
}
