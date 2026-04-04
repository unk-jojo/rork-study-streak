import Foundation

@Observable
class FlashcardGeneratorService {
    var isGenerating: Bool = false
    var generatedCards: [GeneratedCard] = []
    var error: String?

    struct GeneratedCard: Identifiable {
        let id = UUID()
        var front: String
        var back: String
        var isSelected: Bool = true
    }

    func generateFlashcards(from text: String, subject: String = "") async {
        isGenerating = true
        error = nil
        generatedCards = []

        let baseURL = Config.EXPO_PUBLIC_TOOLKIT_URL
        guard !baseURL.isEmpty,
              let url = URL(string: "\(baseURL)/agent/chat") else {
            error = "Service unavailable"
            isGenerating = false
            return
        }

        let systemPrompt = """
        You are a flashcard generator. Given homework or study material text, create flashcards with a question on the front and answer on the back. \
        Return ONLY a JSON array of objects with "front" and "back" keys. No markdown, no explanation. \
        Create concise, focused flashcards that test key concepts. Aim for 5-15 cards depending on content length. \
        If the text contains definitions, formulas, vocabulary, dates, or key facts, make cards for each.\
        \(subject.isEmpty ? "" : " The subject is \(subject).")
        """

        let messages: [[String: Any]] = [
            ["role": "system", "content": systemPrompt],
            ["role": "user", "content": "Create flashcards from this homework/study material:\n\n\(text)"]
        ]

        let body: [String: Any] = ["messages": messages]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: body) else {
            error = "Failed to prepare request"
            isGenerating = false
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData
        request.timeoutInterval = 60

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                error = "Failed to generate flashcards. Please try again."
                isGenerating = false
                return
            }

            let parsed = try parseResponse(data)
            generatedCards = parsed
            if parsed.isEmpty {
                error = "Could not extract flashcards from this text. Try adding more detail."
            }
        } catch {
            self.error = "Network error. Please check your connection."
        }

        isGenerating = false
    }

    private func parseResponse(_ data: Data) throws -> [GeneratedCard] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return []
        }

        var textContent = ""
        if let text = json["text"] as? String {
            textContent = text
        } else if let choices = json["choices"] as? [[String: Any]],
                  let first = choices.first,
                  let message = first["message"] as? [String: Any],
                  let content = message["content"] as? String {
            textContent = content
        } else if let content = json["content"] as? String {
            textContent = content
        }

        if textContent.isEmpty { return [] }

        return extractCards(from: textContent)
    }

    private func extractCards(from text: String) -> [GeneratedCard] {
        let cleaned = text
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonStart = cleaned.firstIndex(of: "["),
              let jsonEnd = cleaned.lastIndex(of: "]") else {
            return []
        }

        let jsonString = String(cleaned[jsonStart...jsonEnd])
        guard let jsonData = jsonString.data(using: .utf8),
              let array = try? JSONSerialization.jsonObject(with: jsonData) as? [[String: Any]] else {
            return []
        }

        return array.compactMap { dict in
            guard let front = dict["front"] as? String,
                  let back = dict["back"] as? String,
                  !front.isEmpty, !back.isEmpty else { return nil }
            return GeneratedCard(front: front, back: back)
        }
    }
}
