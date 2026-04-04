import Foundation

nonisolated struct FocusScore: Sendable {
    let dailyStudyScore: Double
    let consistencyScore: Double
    let breakDisciplineScore: Double

    var totalScore: Int {
        Int(dailyStudyScore + consistencyScore + breakDisciplineScore)
    }

    var grade: Grade {
        switch totalScore {
        case 90...100: return .elite
        case 75..<90: return .strong
        case 50..<75: return .building
        case 25..<50: return .developing
        default: return .starting
        }
    }

    nonisolated enum Grade: Sendable {
        case elite, strong, building, developing, starting

        var label: String {
            switch self {
            case .elite: return "Elite Focus"
            case .strong: return "Strong Focus"
            case .building: return "Building Focus"
            case .developing: return "Developing"
            case .starting: return "Getting Started"
            }
        }

        var iconName: String {
            switch self {
            case .elite: return "bolt.circle.fill"
            case .strong: return "flame.circle.fill"
            case .building: return "arrow.up.circle.fill"
            case .developing: return "leaf.circle.fill"
            case .starting: return "sparkle"
            }
        }
    }
}

nonisolated struct BreakDisciplineRecord: Codable, Sendable {
    var date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
}
