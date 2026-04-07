import Foundation

nonisolated struct ChatRequestMessage: Codable, Sendable {
    let role: String
    let content: String
}

nonisolated struct ChatRequest: Codable, Sendable {
    let messages: [ChatRequestMessage]
}

nonisolated struct ChatResponseChoice: Codable, Sendable {
    let message: ChatResponseMessage
}

nonisolated struct ChatResponseMessage: Codable, Sendable {
    let role: String
    let content: String
}

nonisolated struct ChatResponse: Codable, Sendable {
    let text: String?
}

class StudyCoachService {
    private var baseURL: String {
        let url = Config.EXPO_PUBLIC_TOOLKIT_URL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        return url
    }

    private let maxConversationMessages = 10
    private let maxRetries = 2
    private let maxSystemPromptChars = 3000

    func streamMessage(messages: [CoachMessage], studyContext: String, category: CoachCategory?, onChunk: @MainActor @Sendable @escaping (String) -> Void) async throws -> String {
        let truncatedContext = String(studyContext.prefix(maxSystemPromptChars))
        let requestMessages = buildRequestMessages(messages: messages, studyContext: truncatedContext, category: category)
        return try await performStreamingRequest(messages: requestMessages, timeout: 90, onChunk: onChunk)
    }

    func sendMessage(messages: [CoachMessage], studyContext: String, category: CoachCategory?) async throws -> String {
        let truncatedContext = String(studyContext.prefix(maxSystemPromptChars))
        let requestMessages = buildRequestMessages(messages: messages, studyContext: truncatedContext, category: category)
        return try await performChatRequestWithRetry(messages: requestMessages, timeout: 60)
    }

    func generateFollowUps(for response: String, category: CoachCategory?, studyContext: String) async throws -> [String] {
        let systemPrompt = """
        Based on the AI coach's response below, generate exactly 3 short follow-up questions the student might want to ask next. \
        Each question should be specific, actionable, and under 50 characters. Return ONLY the 3 questions, one per line, no numbering or bullets.
        """

        let requestMessages = [
            ChatRequestMessage(role: "system", content: systemPrompt),
            ChatRequestMessage(role: "user", content: "Coach response: \(response.prefix(400))")
        ]

        let text: String
        do {
            text = try await performChatRequestWithRetry(messages: requestMessages, timeout: 30)
        } catch {
            return []
        }

        guard !text.isEmpty else { return [] }

        let lines = text.components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .map { line -> String in
                var cleaned = line
                if let range = cleaned.range(of: #"^\d+[\.\)]\s*"#, options: .regularExpression) {
                    cleaned.removeSubrange(range)
                }
                if cleaned.hasPrefix("- ") { cleaned = String(cleaned.dropFirst(2)) }
                if cleaned.hasPrefix("• ") { cleaned = String(cleaned.dropFirst(2)) }
                return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
            }
            .filter { !$0.isEmpty && $0.count < 60 }

        return Array(lines.prefix(3))
    }

    // MARK: - Streaming Request

    private func performStreamingRequest(messages: [ChatRequestMessage], timeout: TimeInterval, onChunk: @MainActor @Sendable @escaping (String) -> Void) async throws -> String {
        let urlString = "\(baseURL)/agent/chat"
        guard !baseURL.isEmpty, let url = URL(string: urlString) else {
            throw CoachError.invalidURL
        }

        let body: [String: Any] = [
            "messages": messages.map { ["role": $0.role, "content": $0.content] }
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = timeout

        let (bytes, response) = try await URLSession.shared.bytes(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CoachError.networkError
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw CoachError.serverError(httpResponse.statusCode)
        }

        let contentType = httpResponse.value(forHTTPHeaderField: "Content-Type") ?? ""
        let isStreamResponse = contentType.contains("text/") || contentType.contains("stream")

        var fullText = ""
        var rawData = Data()

        if isStreamResponse {
            for try await line in bytes.lines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { continue }

                if trimmed.hasPrefix("0:") {
                    let chunk = parseStreamChunk(trimmed)
                    if !chunk.isEmpty {
                        fullText += chunk
                        await onChunk(fullText)
                    }
                }
            }
        } else {
            for try await byte in bytes {
                rawData.append(byte)
            }

            if let text = parseResponseText(from: rawData) {
                fullText = text
                await onChunk(fullText)
            }
        }

        if fullText.isEmpty {
            if !rawData.isEmpty, let text = parseResponseText(from: rawData) {
                return text
            }
            let allData = fullText.data(using: .utf8) ?? rawData
            if allData.isEmpty {
                throw CoachError.decodingError
            }
            if let text = parseResponseText(from: allData) {
                return text
            }
            throw CoachError.decodingError
        }

        return fullText
    }

    private func parseStreamChunk(_ line: String) -> String {
        var chunk = String(line.dropFirst(2))
        if chunk.hasPrefix("\"") && chunk.hasSuffix("\"") {
            chunk = String(chunk.dropFirst().dropLast())
            chunk = chunk
                .replacingOccurrences(of: "\\n", with: "\n")
                .replacingOccurrences(of: "\\t", with: "\t")
                .replacingOccurrences(of: "\\\"", with: "\"")
                .replacingOccurrences(of: "\\\\", with: "\\")
        }
        return chunk
    }

    // MARK: - Non-Streaming Request (for follow-ups)

    private func performChatRequestWithRetry(messages: [ChatRequestMessage], timeout: TimeInterval) async throws -> String {
        var lastError: Error = CoachError.networkError
        var messagesToSend = messages

        for attempt in 0...maxRetries {
            do {
                return try await performChatRequest(messages: messagesToSend, timeout: timeout)
            } catch let error as CoachError {
                lastError = error
                switch error {
                case .serverError(let code) where code >= 500:
                    if attempt < maxRetries {
                        try? await Task.sleep(for: .seconds(Double(attempt + 1)))
                        if messagesToSend.count > 3 {
                            let system = messagesToSend.first
                            let recent = messagesToSend.suffix(2)
                            messagesToSend = (system.map { [$0] } ?? []) + Array(recent)
                        }
                        continue
                    }
                case .invalidURL, .decodingError:
                    throw error
                default:
                    if attempt < maxRetries {
                        try? await Task.sleep(for: .seconds(1))
                        continue
                    }
                }
            } catch {
                lastError = error
                if attempt < maxRetries {
                    try? await Task.sleep(for: .seconds(1))
                    continue
                }
            }
        }
        throw lastError
    }

    private func performChatRequest(messages: [ChatRequestMessage], timeout: TimeInterval) async throws -> String {
        let urlString = "\(baseURL)/agent/chat"
        guard !baseURL.isEmpty, let url = URL(string: urlString) else {
            throw CoachError.invalidURL
        }

        let body: [String: Any] = [
            "messages": messages.map { ["role": $0.role, "content": $0.content] }
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = timeout

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CoachError.networkError
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            throw CoachError.serverError(httpResponse.statusCode)
        }

        if let text = parseResponseText(from: data) {
            return text
        }

        throw CoachError.decodingError
    }

    private func parseResponseText(from data: Data) -> String? {
        if let responseText = try? JSONDecoder().decode(ChatResponse.self, from: data), let text = responseText.text, !text.isEmpty {
            return text
        }

        if let jsonObject = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let text = jsonObject["text"] as? String, !text.isEmpty {
                return text
            }
            if let choices = jsonObject["choices"] as? [[String: Any]],
               let first = choices.first,
               let message = first["message"] as? [String: Any],
               let content = message["content"] as? String, !content.isEmpty {
                return content
            }
            if let result = jsonObject["result"] as? String, !result.isEmpty {
                return result
            }
            if let message = jsonObject["message"] as? String, !message.isEmpty {
                return message
            }
        }

        if let rawString = String(data: data, encoding: .utf8), !rawString.isEmpty {
            let streamParsed = parseDataStreamResponse(rawString)
            if !streamParsed.isEmpty {
                return streamParsed
            }
            let trimmed = rawString.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty && !trimmed.hasPrefix("{") && !trimmed.hasPrefix("<") {
                return trimmed
            }
        }

        return nil
    }

    private func parseDataStreamResponse(_ raw: String) -> String {
        var result = ""
        let lines = raw.components(separatedBy: "\n")
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.hasPrefix("0:") {
                result += parseStreamChunk(trimmed)
            }
        }
        return result
    }

    // MARK: - Speech-to-Text

    func transcribeSpeech(audioData: Data, fileExtension: String) async throws -> String {
        let sttBase = Config.EXPO_PUBLIC_TOOLKIT_URL.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let urlString = sttBase.isEmpty ? "https://toolkit.rork.com/stt/transcribe/" : "\(sttBase)/stt/transcribe/"
        guard let url = URL(string: urlString) else {
            throw CoachError.invalidURL
        }

        let boundary = UUID().uuidString
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        var bodyData = Data()
        bodyData.append("--\(boundary)\r\n".data(using: .utf8)!)
        bodyData.append("Content-Disposition: form-data; name=\"audio\"; filename=\"recording.\(fileExtension)\"\r\n".data(using: .utf8)!)
        bodyData.append("Content-Type: audio/\(fileExtension)\r\n\r\n".data(using: .utf8)!)
        bodyData.append(audioData)
        bodyData.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = bodyData

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
            throw CoachError.networkError
        }

        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let text = json["text"] as? String {
            return text
        }

        throw CoachError.decodingError
    }

    // MARK: - Build Messages

    private func buildRequestMessages(messages: [CoachMessage], studyContext: String, category: CoachCategory?) -> [ChatRequestMessage] {
        var requestMessages: [ChatRequestMessage] = []

        let categoryInstruction: String
        if let category = category {
            switch category {
            case .schedule:
                categoryInstruction = """
                The student is asking about scheduling. Focus on creating actionable, time-blocked study plans. \
                Consider their current subjects, daily goals, and available time. Suggest specific time slots and durations.
                """
            case .focus:
                categoryInstruction = """
                The student wants focus/productivity help. Analyze their distraction patterns, session lengths, \
                and focus scores. Provide specific techniques like the 2-minute rule, environment design, or deep work blocks.
                """
            case .motivation:
                categoryInstruction = """
                The student needs motivation. Reference their achievements, streaks, and progress. \
                Be genuinely encouraging without being generic. Mention specific wins from their data.
                """
            case .examPrep:
                categoryInstruction = """
                The student is preparing for exams. Create targeted study strategies based on their exam dates, \
                topics, and confidence levels. Suggest spaced repetition schedules and active recall techniques.
                """
            case .homework:
                categoryInstruction = """
                The student needs homework help. Prioritize assignments by due date and difficulty. \
                Suggest time estimates and break down large assignments into manageable chunks.
                """
            case .general:
                categoryInstruction = "Provide well-rounded study advice based on the student's overall data."
            }
        } else {
            categoryInstruction = "Respond naturally to the student's question."
        }

        requestMessages.append(ChatRequestMessage(
            role: "system",
            content: """
            You are an expert AI Study Coach inside StudyStreak, a study tracking app. \
            You have deep knowledge of learning science, cognitive psychology, and effective study techniques.

            YOUR PERSONALITY:
            - Warm, encouraging, but honest — like a supportive older sibling who's great at studying
            - Use a conversational tone, not robotic or overly formal
            - Celebrate wins genuinely, address struggles with empathy
            - Be concise: 2-3 short paragraphs max unless asked for detail

            YOUR EXPERTISE:
            - Spaced repetition & active recall techniques
            - Pomodoro and time-boxing strategies
            - Focus optimization and distraction management
            - Exam preparation and test-taking strategies
            - Homework prioritization and time management
            - Motivation and habit formation (atomic habits, streak psychology)
            - Sleep, exercise, and nutrition's impact on learning

            FORMATTING:
            - Use short paragraphs for readability
            - Use bullet points for lists (with - prefix)
            - Bold key terms with **term** when helpful
            - Include 1-2 relevant emoji per message, placed naturally
            - Never use markdown headers (#)

            \(categoryInstruction)

            STUDENT'S CURRENT DATA:
            \(studyContext)
            """
        ))

        let conversationMessages = messages.filter { $0.role != .system }
        let recentMessages = conversationMessages.suffix(maxConversationMessages)
        for message in recentMessages {
            requestMessages.append(ChatRequestMessage(
                role: message.role.rawValue,
                content: message.content
            ))
        }

        return requestMessages
    }
}

nonisolated enum CoachError: Error, LocalizedError, Sendable {
    case invalidURL
    case networkError
    case serverError(Int)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid server URL"
        case .networkError: return "Network connection failed"
        case .serverError(let code): return "Server error (\(code))"
        case .decodingError: return "Failed to parse response"
        }
    }
}
