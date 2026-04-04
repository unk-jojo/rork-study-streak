import SwiftUI
import Vision

@Observable
class HomeworkScannerViewModel {
    var scannedText: String = ""
    var extractedTasks: [ScannedTask] = []
    var isProcessing: Bool = false
    var scanError: String?
    var selectedClassName: String = ""
    var customClassNames: [String] = ["Math", "Science", "English", "History", "Art"]

    struct ScannedTask: Identifiable {
        let id = UUID()
        var title: String
        var isSelected: Bool = true
        var dueDate: Date = Calendar.current.date(byAdding: .day, value: 3, to: Date()) ?? Date()
        var priority: Assignment.Priority = .medium
    }

    func processScannedText(_ text: String) {
        scannedText = text
        isProcessing = true
        extractedTasks = []

        let lines = text.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var tasks: [ScannedTask] = []
        for line in lines {
            let cleaned = cleanTaskLine(line)
            guard cleaned.count >= 3 else { continue }
            tasks.append(ScannedTask(title: cleaned))
        }

        if tasks.isEmpty && !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            tasks.append(ScannedTask(title: text.trimmingCharacters(in: .whitespacesAndNewlines)))
        }

        extractedTasks = tasks
        isProcessing = false
    }

    func convertToAssignments() -> [Assignment] {
        extractedTasks
            .filter(\.isSelected)
            .map { task in
                Assignment(
                    title: task.title,
                    className: selectedClassName.isEmpty ? "General" : selectedClassName,
                    dueDate: task.dueDate,
                    priority: task.priority,
                    reminderDate: Calendar.current.date(byAdding: .hour, value: -2, to: task.dueDate),
                    reminderEnabled: true
                )
            }
    }

    func recognizeText(from image: CGImage) {
        isProcessing = true
        scanError = nil

        let request = VNRecognizeTextRequest { [weak self] request, error in
            Task { @MainActor [weak self] in
                guard let self else { return }
                if let error {
                    self.scanError = error.localizedDescription
                    self.isProcessing = false
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    self.scanError = "Could not read text from image"
                    self.isProcessing = false
                    return
                }

                let text = observations
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n")

                self.processScannedText(text)
            }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: image, options: [:])
        Task.detached { [weak self] in
            do {
                try handler.perform([request])
            } catch {
                await MainActor.run { [weak self] in
                    self?.scanError = error.localizedDescription
                    self?.isProcessing = false
                }
            }
        }
    }

    private func cleanTaskLine(_ line: String) -> String {
        var cleaned = line
        let prefixes = ["•", "-", "*", "○", "●", "→", "▸", "▪"]
        for prefix in prefixes {
            if cleaned.hasPrefix(prefix) {
                cleaned = String(cleaned.dropFirst(prefix.count))
            }
        }

        let numberPattern = /^\d+[\.\)\:]?\s*/
        if let match = cleaned.firstMatch(of: numberPattern) {
            cleaned = String(cleaned[match.range.upperBound...])
        }

        let checkboxPattern = /^\[[\sx✓✔]?\]\s*/
        if let match = cleaned.firstMatch(of: checkboxPattern) {
            cleaned = String(cleaned[match.range.upperBound...])
        }

        return cleaned.trimmingCharacters(in: .whitespaces)
    }
}
