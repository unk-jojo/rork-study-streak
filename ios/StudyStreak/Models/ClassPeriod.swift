import Foundation

nonisolated enum Weekday: Int, Codable, CaseIterable, Comparable, Sendable, Identifiable {
    case monday = 1, tuesday, wednesday, thursday, friday, saturday, sunday

    var id: Int { rawValue }

    var name: String {
        switch self {
        case .monday: return "Monday"
        case .tuesday: return "Tuesday"
        case .wednesday: return "Wednesday"
        case .thursday: return "Thursday"
        case .friday: return "Friday"
        case .saturday: return "Saturday"
        case .sunday: return "Sunday"
        }
    }

    var shortName: String {
        String(name.prefix(3))
    }

    var initial: String {
        String(shortName.prefix(1))
    }

    var symbolName: String {
        switch self {
        case .monday: return "m.circle.fill"
        case .tuesday: return "t.circle.fill"
        case .wednesday: return "w.circle.fill"
        case .thursday: return "t.circle.fill"
        case .friday: return "f.circle.fill"
        case .saturday: return "s.circle.fill"
        case .sunday: return "s.circle.fill"
        }
    }

    static func current() -> Weekday {
        let weekday = Calendar.current.component(.weekday, from: Date())
        let mapped = weekday == 1 ? 7 : weekday - 1
        return Weekday(rawValue: mapped) ?? .monday
    }

    nonisolated static func < (lhs: Weekday, rhs: Weekday) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

nonisolated struct ClassPeriod: Identifiable, Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var location: String
    var teacher: String
    var colorName: String
    var iconName: String
    var days: [Weekday]
    var startTime: Date
    var endTime: Date

    init(
        id: UUID = UUID(),
        name: String,
        location: String = "",
        teacher: String = "",
        colorName: String = "blue",
        iconName: String = "book.fill",
        days: [Weekday] = [],
        startTime: Date = Date(),
        endTime: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.location = location
        self.teacher = teacher
        self.colorName = colorName
        self.iconName = iconName
        self.days = days
        self.startTime = startTime
        self.endTime = endTime
    }

    var startTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: startTime)
    }

    var endTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: endTime)
    }

    var durationMinutes: Int {
        Int(endTime.timeIntervalSince(startTime) / 60)
    }

    var daysString: String {
        days.sorted().map(\.shortName).joined(separator: ", ")
    }
}
