import Foundation

nonisolated enum BreakActivityCategory: String, CaseIterable, Sendable {
    case stretching = "Stretching"
    case breathing = "Breathing"
    case movement = "Movement"
    case mindfulness = "Mindfulness"

    var iconName: String {
        switch self {
        case .stretching: return "figure.flexibility"
        case .breathing: return "wind"
        case .movement: return "figure.walk"
        case .mindfulness: return "brain.head.profile.fill"
        }
    }

    var colorName: String {
        switch self {
        case .stretching: return "purple"
        case .breathing: return "cyan"
        case .movement: return "green"
        case .mindfulness: return "indigo"
        }
    }
}

nonisolated struct BreakActivity: Identifiable, Sendable {
    let id: UUID
    let category: BreakActivityCategory
    let title: String
    let description: String
    let durationSeconds: Int
    let steps: [String]

    init(id: UUID = UUID(), category: BreakActivityCategory, title: String, description: String, durationSeconds: Int, steps: [String]) {
        self.id = id
        self.category = category
        self.title = title
        self.description = description
        self.durationSeconds = durationSeconds
        self.steps = steps
    }

    var durationLabel: String {
        let mins = durationSeconds / 60
        let secs = durationSeconds % 60
        if mins > 0 && secs > 0 { return "\(mins)m \(secs)s" }
        if mins > 0 { return "\(mins) min" }
        return "\(secs)s"
    }

    static let all: [BreakActivity] = [
        BreakActivity(
            category: .stretching,
            title: "Neck Release",
            description: "Relieve neck tension from studying",
            durationSeconds: 60,
            steps: [
                "Drop your chin to your chest gently",
                "Slowly roll your head to the right",
                "Hold for 5 seconds, feeling the stretch",
                "Roll to the left and hold for 5 seconds",
                "Return to center and repeat 3 times"
            ]
        ),
        BreakActivity(
            category: .stretching,
            title: "Shoulder Opener",
            description: "Release shoulder and upper back tightness",
            durationSeconds: 90,
            steps: [
                "Interlace your fingers behind your back",
                "Straighten your arms and lift them slightly",
                "Open your chest and squeeze shoulder blades",
                "Hold for 15 seconds, breathing deeply",
                "Release and roll shoulders 5 times forward, 5 back"
            ]
        ),
        BreakActivity(
            category: .stretching,
            title: "Seated Spinal Twist",
            description: "Decompress your spine after sitting",
            durationSeconds: 60,
            steps: [
                "Sit tall in your chair with feet flat",
                "Place right hand on left knee",
                "Twist gently to the left, looking behind",
                "Hold for 10 seconds, then switch sides",
                "Repeat twice on each side"
            ]
        ),
        BreakActivity(
            category: .breathing,
            title: "Box Breathing",
            description: "Calm your mind with 4-4-4-4 breathing",
            durationSeconds: 120,
            steps: [
                "Breathe in through your nose for 4 seconds",
                "Hold your breath for 4 seconds",
                "Exhale slowly through your mouth for 4 seconds",
                "Hold empty for 4 seconds",
                "Repeat for 5 cycles"
            ]
        ),
        BreakActivity(
            category: .breathing,
            title: "4-7-8 Relaxation",
            description: "Deep relaxation technique to reset focus",
            durationSeconds: 90,
            steps: [
                "Exhale completely through your mouth",
                "Inhale quietly through your nose for 4 seconds",
                "Hold your breath for 7 seconds",
                "Exhale through your mouth for 8 seconds",
                "Repeat 3 times"
            ]
        ),
        BreakActivity(
            category: .breathing,
            title: "Energizing Breath",
            description: "Quick breathing to boost energy",
            durationSeconds: 60,
            steps: [
                "Sit up straight and relax your shoulders",
                "Take 3 quick, sharp inhales through your nose",
                "Follow with one long exhale through your mouth",
                "Repeat 5 times",
                "Finish with one deep cleansing breath"
            ]
        ),
        BreakActivity(
            category: .movement,
            title: "Quick Walk",
            description: "Get your blood flowing with a short walk",
            durationSeconds: 180,
            steps: [
                "Stand up and shake out your hands",
                "Walk around your room or hallway",
                "Focus on taking deep breaths as you walk",
                "Swing your arms naturally",
                "Return feeling refreshed and ready"
            ]
        ),
        BreakActivity(
            category: .movement,
            title: "Desk Squats",
            description: "Activate your legs and boost circulation",
            durationSeconds: 90,
            steps: [
                "Stand in front of your chair",
                "Lower yourself as if sitting, hover above the seat",
                "Hold for 2 seconds",
                "Stand back up squeezing your glutes",
                "Repeat 10 times"
            ]
        ),
        BreakActivity(
            category: .movement,
            title: "Jumping Jacks Burst",
            description: "Quick cardio to wake up your body",
            durationSeconds: 60,
            steps: [
                "Stand with feet together, arms at sides",
                "Jump and spread feet wide, arms overhead",
                "Jump back to starting position",
                "Do 20 jumping jacks at a comfortable pace",
                "Finish with 3 deep breaths"
            ]
        ),
        BreakActivity(
            category: .mindfulness,
            title: "Body Scan",
            description: "Quick awareness exercise to reduce tension",
            durationSeconds: 120,
            steps: [
                "Close your eyes and take 3 deep breaths",
                "Notice any tension in your forehead and jaw — release it",
                "Relax your shoulders away from your ears",
                "Unclench your hands and let them rest",
                "Feel your feet on the floor, grounding you"
            ]
        ),
        BreakActivity(
            category: .mindfulness,
            title: "Gratitude Moment",
            description: "Shift your mindset with gratitude",
            durationSeconds: 60,
            steps: [
                "Close your eyes and breathe slowly",
                "Think of one thing you're grateful for today",
                "Picture it clearly in your mind",
                "Smile and let the feeling sink in",
                "Open your eyes feeling positive"
            ]
        ),
        BreakActivity(
            category: .mindfulness,
            title: "Eye Rest",
            description: "Relieve screen fatigue with the 20-20-20 rule",
            durationSeconds: 60,
            steps: [
                "Look away from your screen",
                "Focus on something 20 feet away",
                "Hold your gaze for 20 seconds",
                "Blink several times slowly",
                "Cup your palms over your closed eyes for 10 seconds"
            ]
        ),
    ]

    static func randomForBreak(isLongBreak: Bool) -> [BreakActivity] {
        let count = isLongBreak ? 3 : 2
        var selected: [BreakActivity] = []
        var usedCategories: Set<String> = []
        let shuffled = all.shuffled()

        for activity in shuffled {
            if !usedCategories.contains(activity.category.rawValue) {
                selected.append(activity)
                usedCategories.insert(activity.category.rawValue)
            }
            if selected.count >= count { break }
        }

        if selected.count < count {
            for activity in shuffled where !selected.contains(where: { $0.id == activity.id }) {
                selected.append(activity)
                if selected.count >= count { break }
            }
        }

        return selected
    }
}
