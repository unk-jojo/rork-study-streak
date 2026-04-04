import SwiftUI

@Observable
class FlashcardViewModel {
    var decks: [FlashcardDeck] = []
    var currentStudyIndex: Int = 0
    var isShowingAnswer: Bool = false
    var studySessionCards: [Flashcard] = []
    var studyDeckId: UUID?
    var cardsReviewedThisSession: Int = 0
    var selectedStudyMode: StudyMode = .all
    var sessionStartTime: Date?
    var sessionRatings: [Flashcard.Rating] = []
    var currentStreak: Int = 0
    var bestStreak: Int = 0
    var showingHint: Bool = false
    var searchText: String = ""

    private var undoStack: [(deckSnapshot: [FlashcardDeck], index: Int, ratings: [Flashcard.Rating], reviewed: Int, streak: Int, bestStreak: Int)] = []

    private let storageKey = "flashcard_decks"
    private let database = DatabaseService.shared

    init() {
        loadDecks()
        resetDailyCountsIfNeeded()
    }

    var totalCards: Int { decks.reduce(0) { $0 + $1.cards.count } }
    var totalMastered: Int { decks.reduce(0) { $0 + $1.masteredCount } }
    var totalDue: Int { decks.reduce(0) { $0 + $1.dueCount } }
    var totalFavorites: Int { decks.reduce(0) { $0 + $1.favoriteCards.count } }
    var todayTotal: Int { decks.reduce(0) { $0 + $1.todayReviewedCount } }

    var filteredDecks: [FlashcardDeck] {
        guard !searchText.isEmpty else { return decks }
        return decks.filter {
            $0.name.localizedStandardContains(searchText) ||
            $0.subject.localizedStandardContains(searchText)
        }
    }

    var currentStudyCard: Flashcard? {
        guard currentStudyIndex < studySessionCards.count else { return nil }
        return studySessionCards[currentStudyIndex]
    }

    var studyProgress: Double {
        guard !studySessionCards.isEmpty else { return 0 }
        return Double(currentStudyIndex) / Double(studySessionCards.count)
    }

    var isStudyComplete: Bool {
        currentStudyIndex >= studySessionCards.count && !studySessionCards.isEmpty
    }

    var canUndo: Bool { !undoStack.isEmpty }

    var sessionResult: StudySessionResult? {
        guard isStudyComplete else { return nil }
        let deckName = decks.first(where: { $0.id == studyDeckId })?.name ?? "Unknown"
        let duration = sessionStartTime.map { Date().timeIntervalSince($0) } ?? 0
        return StudySessionResult(
            totalCards: cardsReviewedThisSession,
            correctCount: sessionRatings.filter { $0 == .good || $0 == .easy }.count,
            againCount: sessionRatings.filter { $0 == .again }.count,
            hardCount: sessionRatings.filter { $0 == .hard }.count,
            goodCount: sessionRatings.filter { $0 == .good }.count,
            easyCount: sessionRatings.filter { $0 == .easy }.count,
            duration: duration,
            deckName: deckName,
            bestStreak: bestStreak
        )
    }

    func filteredCards(for deck: FlashcardDeck, mode: StudyMode) -> [Flashcard] {
        switch mode {
        case .all:
            return deck.cards
        case .dueOnly:
            return deck.cards.filter { $0.isDueForReview }
        case .newOnly:
            return deck.cards.filter { $0.confidence == .new }
        case .hardOnly:
            return deck.cards.filter { $0.confidence == .learning }
        }
    }

    func startStudySession(for deck: FlashcardDeck, mode: StudyMode = .all) {
        studyDeckId = deck.id
        selectedStudyMode = mode
        let cards = filteredCards(for: deck, mode: mode)
        studySessionCards = cards.shuffled()
        currentStudyIndex = 0
        isShowingAnswer = false
        cardsReviewedThisSession = 0
        sessionStartTime = Date()
        sessionRatings = []
        currentStreak = 0
        bestStreak = 0
        showingHint = false
        undoStack = []
    }

    func flipCard() {
        isShowingAnswer.toggle()
        showingHint = false
    }

    func revealHint() {
        showingHint = true
    }

    func rateCard(_ rating: Flashcard.Rating) {
        guard let deckIndex = decks.firstIndex(where: { $0.id == studyDeckId }),
              currentStudyIndex < studySessionCards.count else { return }

        undoStack.append((
            deckSnapshot: decks,
            index: currentStudyIndex,
            ratings: sessionRatings,
            reviewed: cardsReviewedThisSession,
            streak: currentStreak,
            bestStreak: bestStreak
        ))

        let cardId = studySessionCards[currentStudyIndex].id
        if let cardIndex = decks[deckIndex].cards.firstIndex(where: { $0.id == cardId }) {
            applySpacedRepetition(deckIndex: deckIndex, cardIndex: cardIndex, rating: rating)
        }

        sessionRatings.append(rating)
        cardsReviewedThisSession += 1

        if rating == .good || rating == .easy {
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
        } else {
            currentStreak = 0
        }

        currentStudyIndex += 1
        isShowingAnswer = false
        showingHint = false

        if isStudyComplete {
            decks[deckIndex].lastStudiedDate = Date()
        }

        decks[deckIndex].todayReviewedCount += 1

        saveDecks()
    }

    func undoLastRating() {
        guard let last = undoStack.popLast() else { return }
        decks = last.deckSnapshot
        currentStudyIndex = last.index
        sessionRatings = last.ratings
        cardsReviewedThisSession = last.reviewed
        currentStreak = last.streak
        bestStreak = last.bestStreak
        isShowingAnswer = false
        showingHint = false
        saveDecks()
    }

    func toggleFavorite() {
        guard let deckIndex = decks.firstIndex(where: { $0.id == studyDeckId }),
              currentStudyIndex < studySessionCards.count else { return }
        let cardId = studySessionCards[currentStudyIndex].id
        if let cardIndex = decks[deckIndex].cards.firstIndex(where: { $0.id == cardId }) {
            decks[deckIndex].cards[cardIndex].isFavorite.toggle()
            studySessionCards[currentStudyIndex].isFavorite = decks[deckIndex].cards[cardIndex].isFavorite
            saveDecks()
        }
    }

    func toggleFavoriteCard(in deckId: UUID, card: Flashcard) {
        guard let deckIndex = decks.firstIndex(where: { $0.id == deckId }),
              let cardIndex = decks[deckIndex].cards.firstIndex(where: { $0.id == card.id }) else { return }
        decks[deckIndex].cards[cardIndex].isFavorite.toggle()
        saveDecks()
    }

    private func applySpacedRepetition(deckIndex: Int, cardIndex: Int, rating: Flashcard.Rating) {
        var card = decks[deckIndex].cards[cardIndex]
        card.lastReviewed = Date()
        card.reviewCount += 1
        card.confidence = rating.confidence

        var ease = card.easeFactor
        let quality = Double(rating.rawValue)

        ease = ease + (0.1 - (3.0 - quality) * (0.08 + (3.0 - quality) * 0.02))
        ease = max(1.3, ease)
        card.easeFactor = ease

        switch rating {
        case .again:
            card.correctStreak = 0
            card.intervalDays = 0.0007
        case .hard:
            card.correctStreak = 0
            card.intervalDays = max(1, card.intervalDays * 1.2)
        case .good:
            card.correctStreak += 1
            if card.correctStreak == 1 {
                card.intervalDays = 1
            } else if card.correctStreak == 2 {
                card.intervalDays = 3
            } else {
                card.intervalDays = card.intervalDays * ease
            }
        case .easy:
            card.correctStreak += 1
            if card.correctStreak <= 2 {
                card.intervalDays = 4
            } else {
                card.intervalDays = card.intervalDays * ease * 1.3
            }
        }

        card.intervalDays = min(card.intervalDays, 365)
        card.nextReviewDate = Calendar.current.date(
            byAdding: .second,
            value: Int(card.intervalDays * 86400),
            to: Date()
        )

        decks[deckIndex].cards[cardIndex] = card
    }

    func addDeck(_ deck: FlashcardDeck) {
        decks.append(deck)
        saveDecks()
    }

    func updateDeck(_ deck: FlashcardDeck) {
        guard let index = decks.firstIndex(where: { $0.id == deck.id }) else { return }
        decks[index] = deck
        saveDecks()
    }

    func deleteDeck(_ deck: FlashcardDeck) {
        decks.removeAll { $0.id == deck.id }
        saveDecks()
    }

    func addCard(to deckId: UUID, card: Flashcard) {
        guard let index = decks.firstIndex(where: { $0.id == deckId }) else { return }
        decks[index].cards.append(card)
        saveDecks()
    }

    func updateCard(in deckId: UUID, card: Flashcard) {
        guard let deckIndex = decks.firstIndex(where: { $0.id == deckId }),
              let cardIndex = decks[deckIndex].cards.firstIndex(where: { $0.id == card.id }) else { return }
        decks[deckIndex].cards[cardIndex] = card
        saveDecks()
    }

    func deleteCard(from deckId: UUID, card: Flashcard) {
        guard let deckIndex = decks.firstIndex(where: { $0.id == deckId }) else { return }
        decks[deckIndex].cards.removeAll { $0.id == card.id }
        saveDecks()
    }

    func resetDeckProgress(_ deck: FlashcardDeck) {
        guard let index = decks.firstIndex(where: { $0.id == deck.id }) else { return }
        for i in decks[index].cards.indices {
            decks[index].cards[i].confidence = .new
            decks[index].cards[i].lastReviewed = nil
            decks[index].cards[i].nextReviewDate = nil
            decks[index].cards[i].reviewCount = 0
            decks[index].cards[i].correctStreak = 0
            decks[index].cards[i].easeFactor = 2.5
            decks[index].cards[i].intervalDays = 0
        }
        saveDecks()
    }

    func duplicateDeck(_ deck: FlashcardDeck) {
        let newCards = deck.cards.map { card in
            Flashcard(front: card.front, back: card.back, hint: card.hint)
        }
        let newDeck = FlashcardDeck(
            name: "\(deck.name) (Copy)",
            subject: deck.subject,
            colorName: deck.colorName,
            iconName: deck.iconName,
            cards: newCards
        )
        decks.append(newDeck)
        saveDecks()
    }

    private func resetDailyCountsIfNeeded() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        for i in decks.indices {
            if let lastReset = decks[i].lastGoalResetDate,
               calendar.isDate(lastReset, inSameDayAs: today) {
                continue
            }
            decks[i].todayReviewedCount = 0
            decks[i].lastGoalResetDate = today
        }
        saveDecks()
    }

    private func loadDecks() {
        guard let decoded = database.loadCollection(forKey: storageKey, as: [FlashcardDeck].self) else { return }
        decks = decoded
    }

    private func saveDecks() {
        database.saveCollection(decks, forKey: storageKey)
    }
}
