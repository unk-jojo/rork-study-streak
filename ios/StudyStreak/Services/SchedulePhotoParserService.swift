import Foundation
import UIKit

class SchedulePhotoParserService {
    static let shared = SchedulePhotoParserService()

    private let toolkitURL: String = Config.EXPO_PUBLIC_TOOLKIT_URL

    func parseScheduleFromImage(_ image: UIImage) async throws -> [ParsedScheduleEntry] {
        guard !toolkitURL.isEmpty else {
            throw ScheduleParseError.missingConfig
        }

        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            throw ScheduleParseError.invalidImage
        }

        let base64String = imageData.base64EncodedString()
        let dataURI = "data:image/jpeg;base64,\(base64String)"

        let endpoint = URL(string: toolkitURL)!.appendingPathComponent("/agent/chat")

        let systemPrompt = """
        You are a schedule parser. Extract class/course schedule information from the image. \
        Return ONLY a JSON array of objects with these fields: \
        "name" (class name), "teacher" (teacher name or empty string), \
        "location" (room/location or empty string), \
        "days" (array of day abbreviations like "Mon","Tue","Wed","Thu","Fri","Sat","Sun"), \
        "startTime" (24h format like "09:00"), "endTime" (24h format like "10:30"). \
        If you cannot detect any schedule, return an empty array []. \
        Return ONLY the JSON array, no markdown, no explanation.
        """

        let messages: [[String: Any]] = [
            [
                "role": "system",
                "content": systemPrompt
            ],
            [
                "role": "user",
                "content": [
                    ["type": "text", "text": "Extract all classes and their schedule details from this image. Return JSON array only."],
                    ["type": "image", "image": dataURI]
                ] as [[String: Any]]
            ]
        ]

        let body: [String: Any] = ["messages": messages]

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw ScheduleParseError.apiFailed
        }

        let responseText = try extractTextFromResponse(data: data)
        return try parseEntriesFromJSON(responseText)
    }

    private func extractTextFromResponse(data: Data) throws -> String {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            if let raw = String(data: data, encoding: .utf8), !raw.isEmpty {
                return raw
            }
            throw ScheduleParseError.parseFailed
        }

        if let text = json["text"] as? String {
            return text
        }

        if let choices = json["choices"] as? [[String: Any]],
           let first = choices.first,
           let message = first["message"] as? [String: Any],
           let content = message["content"] as? String {
            return content
        }

        if let messages = json["messages"] as? [[String: Any]] {
            for msg in messages.reversed() {
                if let role = msg["role"] as? String, role == "assistant" {
                    if let content = msg["content"] as? String {
                        return content
                    }
                    if let parts = msg["parts"] as? [[String: Any]] {
                        for part in parts {
                            if let type = part["type"] as? String, type == "text",
                               let text = part["text"] as? String {
                                return text
                            }
                        }
                    }
                }
            }
        }

        if let raw = String(data: data, encoding: .utf8), !raw.isEmpty {
            return raw
        }

        throw ScheduleParseError.parseFailed
    }

    private func parseEntriesFromJSON(_ text: String) throws -> [ParsedScheduleEntry] {
        var jsonString = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if jsonString.hasPrefix("```json") {
            jsonString = String(jsonString.dropFirst(7))
        } else if jsonString.hasPrefix("```") {
            jsonString = String(jsonString.dropFirst(3))
        }
        if jsonString.hasSuffix("```") {
            jsonString = String(jsonString.dropLast(3))
        }
        jsonString = jsonString.trimmingCharacters(in: .whitespacesAndNewlines)

        if let startIndex = jsonString.firstIndex(of: "["),
           let endIndex = jsonString.lastIndex(of: "]") {
            jsonString = String(jsonString[startIndex...endIndex])
        }

        guard let jsonData = jsonString.data(using: .utf8) else {
            throw ScheduleParseError.parseFailed
        }

        let decoded = try JSONDecoder().decode([RawScheduleEntry].self, from: jsonData)

        let calendar = Calendar.current
        let today = Date()

        return decoded.compactMap { raw in
            let days = raw.days.compactMap { dayFromAbbreviation($0) }
            guard !raw.name.isEmpty else { return nil }

            let startComponents = raw.startTime.split(separator: ":")
            let endComponents = raw.endTime.split(separator: ":")

            guard startComponents.count == 2, endComponents.count == 2,
                  let startHour = Int(startComponents[0]),
                  let startMin = Int(startComponents[1]),
                  let endHour = Int(endComponents[0]),
                  let endMin = Int(endComponents[1]) else {
                return ParsedScheduleEntry(
                    name: raw.name,
                    teacher: raw.teacher,
                    location: raw.location,
                    days: days,
                    startTime: calendar.date(bySettingHour: 9, minute: 0, second: 0, of: today) ?? today,
                    endTime: calendar.date(bySettingHour: 10, minute: 0, second: 0, of: today) ?? today
                )
            }

            let startTime = calendar.date(bySettingHour: startHour, minute: startMin, second: 0, of: today) ?? today
            let endTime = calendar.date(bySettingHour: endHour, minute: endMin, second: 0, of: today) ?? today

            return ParsedScheduleEntry(
                name: raw.name,
                teacher: raw.teacher,
                location: raw.location,
                days: days,
                startTime: startTime,
                endTime: endTime
            )
        }
    }

    private func dayFromAbbreviation(_ abbr: String) -> Weekday? {
        switch abbr.lowercased().prefix(3) {
        case "mon": return .monday
        case "tue": return .tuesday
        case "wed": return .wednesday
        case "thu": return .thursday
        case "fri": return .friday
        case "sat": return .saturday
        case "sun": return .sunday
        default: return nil
        }
    }
}

nonisolated struct ParsedScheduleEntry: Identifiable, Sendable {
    let id: UUID = UUID()
    let name: String
    let teacher: String
    let location: String
    let days: [Weekday]
    let startTime: Date
    let endTime: Date
}

nonisolated struct RawScheduleEntry: Codable, Sendable {
    let name: String
    let teacher: String
    let location: String
    let days: [String]
    let startTime: String
    let endTime: String
}

nonisolated enum ScheduleParseError: Error, LocalizedError, Sendable {
    case missingConfig
    case invalidImage
    case apiFailed
    case parseFailed
    case noClassesFound

    nonisolated var errorDescription: String? {
        switch self {
        case .missingConfig: return "AI service not configured"
        case .invalidImage: return "Could not process the image"
        case .apiFailed: return "Failed to analyze the schedule. Please try again."
        case .parseFailed: return "Could not extract schedule from the image. Try a clearer photo."
        case .noClassesFound: return "No classes found in the image. Try a different photo."
        }
    }
}
