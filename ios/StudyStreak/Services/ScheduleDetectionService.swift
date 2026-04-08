import Foundation

struct DetectedSchedule: Identifiable, Sendable {
    let id: String
    let courseName: String
    let courseCode: String
    let teacher: String
    let location: String
    let days: [Weekday]
    let startTime: Date
    let endTime: Date
    let confidence: DetectionConfidence
    let source: ScheduleSource

    enum DetectionConfidence: Sendable {
        case high
        case medium
        case low

        var label: String {
            switch self {
            case .high: return "Auto-detected"
            case .medium: return "Likely schedule"
            case .low: return "Manual setup needed"
            }
        }
    }

    enum ScheduleSource: Sendable {
        case brightspaceCalendar
        case brightspaceCourse
        case googleClassroom
    }
}

class ScheduleDetectionService {
    static let shared = ScheduleDetectionService()

    func detectFromBrightspaceEvents(
        enrollments: [BSMyEnrollment],
        calendarEvents: [Int: [BSCalendarEvent]]
    ) -> [DetectedSchedule] {
        var detected: [DetectedSchedule] = []

        for enrollment in enrollments {
            let orgId = enrollment.orgUnit.id
            guard let events = calendarEvents[orgId], !events.isEmpty else {
                detected.append(makeFallbackSchedule(
                    id: "bs_\(orgId)",
                    name: enrollment.orgUnit.name,
                    code: enrollment.orgUnit.code ?? "",
                    source: .brightspaceCourse
                ))
                continue
            }

            let classEvents = events.filter { event in
                guard let title = event.title?.lowercased() else { return false }
                let excludeKeywords = ["exam", "test", "quiz", "midterm", "final", "assignment", "due", "deadline", "holiday", "break", "cancelled", "canceled"]
                return !excludeKeywords.contains(where: { title.contains($0) })
            }

            let recurring = findRecurringPattern(events: classEvents)

            if let pattern = recurring {
                detected.append(DetectedSchedule(
                    id: "bs_\(orgId)",
                    courseName: enrollment.orgUnit.name,
                    courseCode: enrollment.orgUnit.code ?? "",
                    teacher: "",
                    location: extractLocation(from: classEvents),
                    days: pattern.days,
                    startTime: pattern.startTime,
                    endTime: pattern.endTime,
                    confidence: pattern.days.count >= 2 ? .high : .medium,
                    source: .brightspaceCalendar
                ))
            } else {
                detected.append(makeFallbackSchedule(
                    id: "bs_\(orgId)",
                    name: enrollment.orgUnit.name,
                    code: enrollment.orgUnit.code ?? "",
                    source: .brightspaceCourse
                ))
            }
        }

        return detected
    }

    func detectFromGoogleClassroom(
        courses: [GCCourse],
        teachers: [String: [GCTeacher]]
    ) -> [DetectedSchedule] {
        courses.map { course in
            let teacherName = teachers[course.id]?.first?.profile?.name?.fullName
                ?? teachers[course.id]?.first?.profile?.name?.givenName
                ?? ""

            let sectionSchedule = parseScheduleFromSection(course.section)
            let descSchedule = parseScheduleFromSection(course.descriptionHeading)

            let schedule = sectionSchedule ?? descSchedule

            return DetectedSchedule(
                id: "gc_\(course.id)",
                courseName: course.name,
                courseCode: course.section ?? "",
                teacher: teacherName,
                location: course.room ?? "",
                days: schedule?.days ?? [],
                startTime: schedule?.startTime ?? defaultStartTime(),
                endTime: schedule?.endTime ?? defaultEndTime(),
                confidence: schedule != nil ? .medium : .low,
                source: .googleClassroom
            )
        }
    }

    private struct RecurringPattern {
        let days: [Weekday]
        let startTime: Date
        let endTime: Date
    }

    private func findRecurringPattern(events: [BSCalendarEvent]) -> RecurringPattern? {
        let validEvents = events.compactMap { event -> (weekday: Weekday, startHour: Int, startMinute: Int, endHour: Int, endMinute: Int)? in
            guard let start = event.startAsDate, let end = event.endAsDate else { return nil }
            let cal = Calendar.current
            let rawWeekday = cal.component(.weekday, from: start)
            let mapped = rawWeekday == 1 ? 7 : rawWeekday - 1
            guard let weekday = Weekday(rawValue: mapped) else { return nil }
            return (
                weekday: weekday,
                startHour: cal.component(.hour, from: start),
                startMinute: cal.component(.minute, from: start),
                endHour: cal.component(.hour, from: end),
                endMinute: cal.component(.minute, from: end)
            )
        }

        guard !validEvents.isEmpty else { return nil }

        var timeSlotCounts: [String: (count: Int, days: Set<Weekday>, startHour: Int, startMinute: Int, endHour: Int, endMinute: Int)] = [:]

        for event in validEvents {
            let key = "\(event.startHour):\(event.startMinute)-\(event.endHour):\(event.endMinute)"
            var entry = timeSlotCounts[key] ?? (count: 0, days: [], startHour: event.startHour, startMinute: event.startMinute, endHour: event.endHour, endMinute: event.endMinute)
            entry.count += 1
            entry.days.insert(event.weekday)
            timeSlotCounts[key] = entry
        }

        guard let best = timeSlotCounts.values.max(by: { $0.count < $1.count }) else { return nil }

        let cal = Calendar.current
        let today = Date()
        guard let startTime = cal.date(bySettingHour: best.startHour, minute: best.startMinute, second: 0, of: today),
              let endTime = cal.date(bySettingHour: best.endHour, minute: best.endMinute, second: 0, of: today) else {
            return nil
        }

        let sortedDays = Array(best.days).sorted()
        guard !sortedDays.isEmpty else { return nil }

        return RecurringPattern(days: sortedDays, startTime: startTime, endTime: endTime)
    }

    private func extractLocation(from events: [BSCalendarEvent]) -> String {
        for event in events {
            if let desc = event.description, !desc.isEmpty {
                let patterns = ["room", "rm", "bldg", "building", "hall", "lab"]
                let lines = desc.components(separatedBy: .newlines)
                for line in lines {
                    let lower = line.lowercased()
                    if patterns.contains(where: { lower.contains($0) }) {
                        return line.trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }
            }
        }
        return ""
    }

    private struct ParsedSchedule {
        let days: [Weekday]
        let startTime: Date
        let endTime: Date
    }

    private func parseScheduleFromSection(_ section: String?) -> ParsedSchedule? {
        guard let section, !section.isEmpty else { return nil }
        let upper = section.uppercased()

        var days: [Weekday] = []

        let dayPatterns: [(String, Weekday)] = [
            ("MON", .monday), ("TUE", .tuesday), ("WED", .wednesday),
            ("THU", .thursday), ("FRI", .friday), ("SAT", .saturday), ("SUN", .sunday)
        ]

        for (pattern, day) in dayPatterns {
            if upper.contains(pattern) {
                days.append(day)
            }
        }

        if days.isEmpty {
            if upper.contains("MWF") || upper.contains("M/W/F") {
                days = [.monday, .wednesday, .friday]
            } else if upper.contains("TTH") || upper.contains("T/TH") || upper.contains("TR") || upper.contains("T/R") {
                days = [.tuesday, .thursday]
            } else if upper.contains("MW") || upper.contains("M/W") {
                days = [.monday, .wednesday]
            }
        }

        let timeRegex = try? NSRegularExpression(pattern: #"(\d{1,2}):(\d{2})\s*(AM|PM|am|pm)?\s*[-–to]+\s*(\d{1,2}):(\d{2})\s*(AM|PM|am|pm)?"#)
        if let match = timeRegex?.firstMatch(in: section, range: NSRange(section.startIndex..., in: section)) {
            let startHour = Int((section as NSString).substring(with: match.range(at: 1))) ?? 9
            let startMin = Int((section as NSString).substring(with: match.range(at: 2))) ?? 0
            let endHour = Int((section as NSString).substring(with: match.range(at: 4))) ?? 10
            let endMin = Int((section as NSString).substring(with: match.range(at: 5))) ?? 0

            var sH = startHour
            var eH = endHour

            if match.range(at: 3).location != NSNotFound {
                let ampm = (section as NSString).substring(with: match.range(at: 3)).uppercased()
                if ampm == "PM" && sH < 12 { sH += 12 }
                if ampm == "AM" && sH == 12 { sH = 0 }
            }
            if match.range(at: 6).location != NSNotFound {
                let ampm = (section as NSString).substring(with: match.range(at: 6)).uppercased()
                if ampm == "PM" && eH < 12 { eH += 12 }
                if ampm == "AM" && eH == 12 { eH = 0 }
            }

            if eH < sH && eH < 12 { eH += 12 }

            let cal = Calendar.current
            let today = Date()
            if let start = cal.date(bySettingHour: sH, minute: startMin, second: 0, of: today),
               let end = cal.date(bySettingHour: eH, minute: endMin, second: 0, of: today),
               !days.isEmpty {
                return ParsedSchedule(days: days, startTime: start, endTime: end)
            }
        }

        guard !days.isEmpty else { return nil }
        return ParsedSchedule(days: days, startTime: defaultStartTime(), endTime: defaultEndTime())
    }

    private func makeFallbackSchedule(id: String, name: String, code: String, source: DetectedSchedule.ScheduleSource) -> DetectedSchedule {
        DetectedSchedule(
            id: id,
            courseName: name,
            courseCode: code,
            teacher: "",
            location: "",
            days: [],
            startTime: defaultStartTime(),
            endTime: defaultEndTime(),
            confidence: .low,
            source: source
        )
    }

    private func defaultStartTime() -> Date {
        Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    }

    private func defaultEndTime() -> Date {
        Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
    }
}
