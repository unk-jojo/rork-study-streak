import SwiftUI
import UIKit
import AVFoundation

@Observable
class StudyCoachViewModel {
    var messages: [CoachMessage] = []
    var inputText: String = ""
    var isLoading: Bool = false
    var errorMessage: String?
    var selectedCategory: CoachCategory?
    var showCategoryPicker: Bool = false
    var messageCount: Int = 0
    var isRecording: Bool = false
    var recordingDuration: TimeInterval = 0
    var conversations: [SavedConversation] = []
    var currentConversationId: UUID = UUID()
    var streamingText: String = ""
    var smartQuickActions: [CoachQuickAction] = CoachQuickAction.allCases.map { $0 }

    private let service = StudyCoachService()
    private var studyViewModel: StudyViewModel?
    private var examViewModel: ExamCountdownViewModel?
    private var homeworkViewModel: HomeworkViewModel?
    private var audioRecorder: AVAudioRecorder?
    private var recordingTimer: Timer?
    private let storage = AsyncStorageService.shared
    private var currentStreamTask: Task<Void, Never>?

    func configure(with viewModel: StudyViewModel, examVM: ExamCountdownViewModel? = nil, homeworkVM: HomeworkViewModel? = nil) {
        self.studyViewModel = viewModel
        self.examViewModel = examVM
        self.homeworkViewModel = homeworkVM
        if messages.isEmpty {
            addWelcomeMessage()
        }
        updateSmartActions()
        Task { await loadConversationsList() }
    }

    private func updateSmartActions() {
        let streak = studyViewModel?.currentStreak ?? 0
        let todayMin = studyViewModel?.todayTotalMinutes ?? 0
        let hasExams = !(examViewModel?.upcomingExams.isEmpty ?? true)
        let hasOverdue = homeworkViewModel?.assignments.contains(where: { !$0.isCompleted && $0.isOverdue }) ?? false
        let hour = Calendar.current.component(.hour, from: Date())
        smartQuickActions = CoachQuickAction.smartActions(streak: streak, todayMinutes: todayMin, hasExams: hasExams, hasOverdueHW: hasOverdue, hour: hour)
    }

    private func addWelcomeMessage() {
        let greeting = greetingForTimeOfDay()
        var parts: [String] = [greeting]

        if let vm = studyViewModel {
            if vm.currentStreak > 0 {
                parts.append("You're on a **\(vm.currentStreak)-day streak** — nice!")
            }
            let mins = vm.todayTotalMinutes
            if mins > 0 {
                parts.append("You've studied **\(String(format: "%.0f", mins)) minutes** today.")
            }
        }

        if let examVM = examViewModel, let next = examVM.upcomingExams.first, next.daysUntil <= 7 {
            parts.append("Heads up — **\(next.title)** is in \(next.daysUntil) day\(next.daysUntil == 1 ? "" : "s").")
        }

        if let hwVM = homeworkViewModel {
            let overdue = hwVM.assignments.filter { !$0.isCompleted && $0.isOverdue }.count
            if overdue > 0 {
                parts.append("You have **\(overdue) overdue** assignment\(overdue == 1 ? "" : "s") — let's tackle that.")
            }
        }

        parts.append("What can I help you with? 🎯")

        messages.append(CoachMessage(
            role: .assistant,
            content: parts.joined(separator: " "),
            category: .general
        ))
    }

    private func greetingForTimeOfDay() -> String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Good morning! ☀️"
        case 12..<17: return "Good afternoon!"
        case 17..<22: return "Good evening! 🌙"
        default: return "Burning the midnight oil? 🦉"
        }
    }

    func sendMessage(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !isLoading else { return }

        currentStreamTask?.cancel()

        let userMessage = CoachMessage(role: .user, content: trimmed, category: selectedCategory)
        messages.append(userMessage)
        inputText = ""
        isLoading = true
        errorMessage = nil
        messageCount += 1

        let category = selectedCategory ?? detectCategory(from: trimmed)

        let placeholderId = UUID()
        messages.append(CoachMessage(id: placeholderId, role: .assistant, content: "", category: category, isStreaming: true))

        currentStreamTask = Task {
            do {
                let context = buildStudyContext()
                let nonStreamingMessages = messages.filter { !$0.isStreaming && !$0.isError }

                let finalText = try await service.streamMessage(
                    messages: nonStreamingMessages,
                    studyContext: context,
                    category: category
                ) { [weak self] streamedText in
                    guard let self, !Task.isCancelled else { return }
                    if let idx = self.messages.firstIndex(where: { $0.id == placeholderId }) {
                        self.messages[idx].content = streamedText
                    }
                }

                guard !Task.isCancelled else { return }

                if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                    messages[idx].content = finalText
                    messages[idx].isStreaming = false

                    let followUps = try? await service.generateFollowUps(for: finalText, category: category, studyContext: context)
                    if let followUps, !followUps.isEmpty, !Task.isCancelled {
                        if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                            messages[idx].suggestedFollowUps = followUps
                        }
                    }
                }

                await saveCurrentConversation()
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled else { return }

                if let idx = messages.firstIndex(where: { $0.id == placeholderId }) {
                    messages.remove(at: idx)
                }

                let errorContent: String
                if let coachError = error as? CoachError {
                    switch coachError {
                    case .invalidURL:
                        errorContent = "The AI Coach service isn't configured yet. Please try again later. ⚙️"
                        errorMessage = "Service not configured"
                    case .serverError(let code):
                        errorContent = "The server returned an error (\(code)). Give it a moment and try again! 🔄"
                        errorMessage = "Server error (\(code))"
                    case .networkError:
                        errorContent = "Looks like there's a connection issue. Check your internet and try again. 📶"
                        errorMessage = "Connection failed"
                    case .decodingError:
                        errorContent = "I got a response but couldn't read it properly. Please try again! 🔄"
                        errorMessage = "Response parsing failed"
                    }
                } else if (error as NSError).code == NSURLErrorTimedOut {
                    errorContent = "The request took too long. Try a shorter question or try again in a moment. ⏱️"
                    errorMessage = "Request timed out"
                } else if (error as NSError).code == NSURLErrorNotConnectedToInternet {
                    errorContent = "You're not connected to the internet. Check your connection and try again. 📶"
                    errorMessage = "No internet connection"
                } else {
                    errorContent = "Something went wrong. Please try again in a moment. 🔄"
                    errorMessage = error.localizedDescription
                }

                messages.append(CoachMessage(
                    role: .assistant,
                    content: errorContent,
                    category: .general,
                    isError: true,
                    originalPrompt: trimmed
                ))
            }
            isLoading = false
        }
    }

    func retryLastMessage() {
        guard let lastError = messages.last(where: { $0.isError }),
              let prompt = lastError.originalPrompt else { return }
        messages.removeAll { $0.isError }
        if let lastUser = messages.last, lastUser.role == .user {
            messages.removeLast()
        }
        errorMessage = nil
        sendMessage(prompt)
    }

    func sendQuickAction(_ action: CoachQuickAction) {
        selectedCategory = action.category
        sendMessage(action.rawValue)
    }

    func sendFollowUp(_ text: String) {
        sendMessage(text)
    }

    func toggleReaction(messageId: UUID, reaction: MessageReaction) {
        guard let index = messages.firstIndex(where: { $0.id == messageId }) else { return }
        if messages[index].reaction == reaction {
            messages[index].reaction = nil
        } else {
            messages[index].reaction = reaction
        }
    }

    func clearChat() {
        currentStreamTask?.cancel()
        messages.removeAll()
        selectedCategory = nil
        messageCount = 0
        currentConversationId = UUID()
        errorMessage = nil
        isLoading = false
        addWelcomeMessage()
        updateSmartActions()
    }

    func copyMessage(_ message: CoachMessage) {
        UIPasteboard.general.string = message.content
    }

    // MARK: - Voice Input

    func toggleRecording() {
        if isRecording {
            stopRecording()
        } else {
            startRecording()
        }
    }

    private func startRecording() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try session.setActive(true)
        } catch {
            errorMessage = "Microphone access failed"
            return
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("coach_recording.wav")

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatLinearPCM),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVLinearPCMBitDepthKey: 16,
            AVLinearPCMIsFloatKey: false
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: url, settings: settings)
            audioRecorder?.record()
            isRecording = true
            recordingDuration = 0

            recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                Task { @MainActor in
                    self?.recordingDuration += 0.1
                }
            }
        } catch {
            errorMessage = "Recording failed to start"
        }
    }

    private func stopRecording() {
        audioRecorder?.stop()
        recordingTimer?.invalidate()
        recordingTimer = nil
        isRecording = false

        guard let url = audioRecorder?.url,
              let data = try? Data(contentsOf: url) else {
            errorMessage = "Failed to read recording"
            return
        }

        isLoading = true

        Task {
            do {
                let text = try await service.transcribeSpeech(audioData: data, fileExtension: "wav")
                if !text.isEmpty {
                    inputText = text
                }
            } catch {
                errorMessage = "Transcription failed"
            }
            isLoading = false
        }
    }

    // MARK: - Conversation Persistence

    private func saveCurrentConversation() async {
        let saveable = messages.filter { !$0.isError }.map { msg in
            SavedMessage(
                id: msg.id,
                role: msg.role,
                content: msg.content,
                timestamp: msg.timestamp,
                reaction: msg.reaction,
                category: msg.category,
                suggestedFollowUps: msg.suggestedFollowUps
            )
        }

        await storage.setCodable("coach_conv_\(currentConversationId.uuidString)", value: saveable)

        let title = generateTitle()
        let preview = messages.last(where: { $0.role == .assistant && !$0.content.isEmpty && !$0.isError })?.content.prefix(80).description ?? ""
        let conv = SavedConversation(
            id: currentConversationId,
            title: title,
            preview: preview,
            category: selectedCategory,
            messageCount: messages.filter { !$0.isError }.count,
            createdAt: messages.first?.timestamp ?? Date(),
            updatedAt: Date()
        )

        var existing = conversations
        if let idx = existing.firstIndex(where: { $0.id == conv.id }) {
            existing[idx] = conv
        } else {
            existing.insert(conv, at: 0)
        }

        if existing.count > 20 {
            let removed = existing.suffix(from: 20)
            for old in removed {
                await storage.removeItem("coach_conv_\(old.id.uuidString)")
            }
            existing = Array(existing.prefix(20))
        }

        await storage.setCodable("coach_conversations_list", value: existing)
        conversations = existing
    }

    func loadConversationsList() async {
        if let list: [SavedConversation] = await storage.getCodable("coach_conversations_list", as: [SavedConversation].self) {
            conversations = list.sorted { $0.updatedAt > $1.updatedAt }
        }
    }

    func loadConversation(_ conv: SavedConversation) async {
        currentStreamTask?.cancel()
        isLoading = false

        if let saved: [SavedMessage] = await storage.getCodable("coach_conv_\(conv.id.uuidString)", as: [SavedMessage].self) {
            currentConversationId = conv.id
            messages = saved.map { msg in
                CoachMessage(
                    id: msg.id,
                    role: msg.role,
                    content: msg.content,
                    timestamp: msg.timestamp,
                    reaction: msg.reaction,
                    category: msg.category,
                    suggestedFollowUps: msg.suggestedFollowUps
                )
            }
            selectedCategory = conv.category
            messageCount = conv.messageCount
        }
    }

    func deleteConversation(_ conv: SavedConversation) async {
        await storage.removeItem("coach_conv_\(conv.id.uuidString)")
        conversations.removeAll { $0.id == conv.id }
        await storage.setCodable("coach_conversations_list", value: conversations)
    }

    private func generateTitle() -> String {
        if let first = messages.first(where: { $0.role == .user }) {
            let text = first.content
            if text.count <= 40 { return text }
            return String(text.prefix(37)) + "..."
        }
        return "New Conversation"
    }

    // MARK: - Category Detection

    private func detectCategory(from text: String) -> CoachCategory? {
        let lower = text.lowercased()
        if lower.contains("schedule") || lower.contains("plan") || lower.contains("timetable") || lower.contains("when should") {
            return .schedule
        } else if lower.contains("focus") || lower.contains("distract") || lower.contains("concentrate") || lower.contains("attention") {
            return .focus
        } else if lower.contains("motivat") || lower.contains("tired") || lower.contains("lazy") || lower.contains("can't study") || lower.contains("burnout") || lower.contains("stressed") {
            return .motivation
        } else if lower.contains("exam") || lower.contains("test") || lower.contains("quiz") || lower.contains("midterm") || lower.contains("final") {
            return .examPrep
        } else if lower.contains("homework") || lower.contains("assignment") || lower.contains("due") || lower.contains("submit") {
            return .homework
        } else if lower.contains("note") || lower.contains("cornell") || lower.contains("mind map") || lower.contains("summariz") {
            return .noteTaking
        } else if lower.contains("memoriz") || lower.contains("remember") || lower.contains("flashcard") || lower.contains("mnemonic") || lower.contains("spaced repetition") {
            return .memory
        }
        return nil
    }

    // MARK: - Study Context

    func buildStudyContext() -> String {
        guard let vm = studyViewModel else { return "No study data available." }

        var context = "STUDY OVERVIEW:\n"
        context += "- Streak: \(vm.currentStreak)d (best: \(vm.longestStreak)d)\n"
        context += "- Today: \(String(format: "%.0f", vm.todayTotalMinutes))min\n"
        context += "- Sessions: \(vm.totalSessions), Total: \(String(format: "%.1f", vm.totalStudyHours))h\n"
        context += "- Avg session: \(String(format: "%.0f", vm.averageSessionLengthMinutes))min\n"
        context += "- Consistency: \(String(format: "%.0f", vm.consistencyPercentage))%\n"
        context += "- Focus: \(vm.focusScore.totalScore)/100\n"

        context += "\nSUBJECTS:\n"
        for subject in vm.subjects.prefix(8) {
            let todayMin = vm.todayMinutes(for: subject)
            let progress = vm.todayProgress(for: subject)
            context += "- \(subject.name): \(subject.dailyGoalMinutes)min goal, \(String(format: "%.0f", todayMin))min done (\(String(format: "%.0f", progress * 100))%)\n"
        }

        if let weakest = vm.weakestSubject {
            context += "Weakest: \(weakest.name)\n"
        }
        if let improved = vm.mostImprovedSubject {
            context += "Most improved: \(improved.name)\n"
        }

        context += "\nFOCUS: today \(String(format: "%.0f", vm.focusPercentageToday))%, week \(String(format: "%.0f", vm.focusPercentageWeekly))%\n"
        context += "Pomodoro: \(vm.pomodoroFocusMinutes)/\(vm.pomodoroBreakMinutes)min, done \(vm.completedPomodoros) today\n"
        context += "Studying: \(vm.isTimerRunning ? "Yes (\(vm.timerSubject?.name ?? "?"))" : "No")\n"

        if let examVM = examViewModel {
            let upcoming = examVM.upcomingExams
            if !upcoming.isEmpty {
                context += "\nUPCOMING EXAMS:\n"
                let df = DateFormatter()
                df.dateStyle = .short
                for exam in upcoming.prefix(5) {
                    context += "- \(exam.title): \(df.string(from: exam.date)), \(exam.daysUntil)d away, prep \(String(format: "%.0f", exam.preparationProgress * 100))%\n"
                }
                let urgent = upcoming.filter { $0.daysUntil <= 3 }
                if !urgent.isEmpty {
                    context += "⚠️ \(urgent.count) exam(s) in 3 days or less!\n"
                }
            }
        }

        if let hwVM = homeworkViewModel {
            let upcoming = hwVM.assignments.filter { !$0.isCompleted }
            if !upcoming.isEmpty {
                context += "\nHOMEWORK:\n"
                let df = DateFormatter()
                df.dateStyle = .short
                for hw in upcoming.sorted(by: { $0.dueDate < $1.dueDate }).prefix(5) {
                    context += "- \(hw.title): due \(df.string(from: hw.dueDate)), \(hw.priority.rawValue)\n"
                }
                let overdue = upcoming.filter { $0.isOverdue }.count
                if overdue > 0 {
                    context += "⚠️ \(overdue) OVERDUE assignment(s)!\n"
                }
            }
        }

        let hour = Calendar.current.component(.hour, from: Date())
        if hour >= 23 || hour < 5 {
            context += "\nNOTE: It's very late — consider suggesting the student gets rest.\n"
        } else if hour >= 5 && hour < 8 {
            context += "\nNOTE: Early morning — good time for focused review.\n"
        }

        return context
    }
}
