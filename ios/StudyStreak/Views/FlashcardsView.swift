import SwiftUI

struct FlashcardsView: View {
    @State var viewModel = FlashcardViewModel()
    @State private var showAddDeck: Bool = false
    @State private var selectedDeck: FlashcardDeck?
    @State private var showStudy: Bool = false
    @State private var studyModePick: StudyMode = .all
    @State private var showStudyModeSheet: Bool = false
    @State private var pendingStudyDeck: FlashcardDeck?
    @State private var isSearching: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    statsHeader
                    if viewModel.totalDue > 0 {
                        dueReviewBanner
                    }
                    if !viewModel.decks.isEmpty {
                        todayProgressSection
                    }
                    decksSection
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Flashcards")
            .searchable(text: $viewModel.searchText, isPresented: $isSearching, prompt: "Search decks")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    NavigationLink {
                        ScanToFlashcardsView(flashcardVM: viewModel)
                    } label: {
                        Image(systemName: "doc.text.magnifyingglass")
                            .font(.subheadline)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showAddDeck = true } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddDeck) {
                AddDeckSheet(viewModel: viewModel)
            }
            .sheet(item: $selectedDeck) { deck in
                DeckDetailSheet(viewModel: viewModel, deck: deck, onStudy: { mode in
                    selectedDeck = nil
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        viewModel.startStudySession(for: deck, mode: mode)
                        showStudy = true
                    }
                })
            }
            .confirmationDialog("Study Mode", isPresented: $showStudyModeSheet, titleVisibility: .visible) {
                if let deck = pendingStudyDeck {
                    ForEach(StudyMode.allCases, id: \.self) { mode in
                        let count = viewModel.filteredCards(for: deck, mode: mode).count
                        Button("\(mode.rawValue) (\(count))") {
                            guard count > 0 else { return }
                            viewModel.startStudySession(for: deck, mode: mode)
                            showStudy = true
                        }
                        .disabled(count == 0)
                    }
                }
                Button("Cancel", role: .cancel) { pendingStudyDeck = nil }
            }
            .fullScreenCover(isPresented: $showStudy) {
                FlashcardStudyView(viewModel: viewModel)
            }
        }
    }

    private var statsHeader: some View {
        HStack(spacing: 10) {
            StatCard(icon: "rectangle.on.rectangle", value: "\(viewModel.decks.count)", label: "Decks", color: .blue)
            StatCard(icon: "doc.text", value: "\(viewModel.totalCards)", label: "Cards", color: .orange)
            StatCard(icon: "star.fill", value: "\(viewModel.totalMastered)", label: "Mastered", color: .purple)
            StatCard(icon: "heart.fill", value: "\(viewModel.totalFavorites)", label: "Starred", color: .pink)
        }
    }

    private var todayProgressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.subheadline)
                    .foregroundStyle(.orange)
                Text("Today's Progress")
                    .font(.subheadline.bold())
                Spacer()
                Text("\(viewModel.todayTotal) reviewed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            let totalGoal = max(viewModel.decks.reduce(0) { $0 + $1.dailyGoal }, 1)
            let progress = min(Double(viewModel.todayTotal) / Double(totalGoal), 1.0)

            VStack(spacing: 6) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: progress >= 1.0 ? [.green, .mint] : [.orange, .yellow],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: geo.size.width * progress)
                    }
                }
                .frame(height: 8)

                HStack {
                    if progress >= 1.0 {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(.green)
                            Text("Daily goal reached!")
                                .font(.caption)
                                .foregroundStyle(.green)
                        }
                    } else {
                        Text("\(totalGoal - viewModel.todayTotal) more to hit your goal")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(viewModel.todayTotal)/\(totalGoal)")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var dueReviewBanner: some View {
        Button {
            if let deck = viewModel.decks.first(where: { $0.dueCount > 0 }) {
                viewModel.startStudySession(for: deck, mode: .dueOnly)
                showStudy = true
            }
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(.orange.gradient)
                        .frame(width: 44, height: 44)
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .font(.title3)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(viewModel.totalDue) cards due for review")
                        .font(.subheadline.bold())
                        .foregroundStyle(.primary)
                    Text("Keep your streak going!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right.circle.fill")
                    .font(.title3)
                    .foregroundStyle(.orange.opacity(0.6))
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }

    private var decksSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            if viewModel.decks.isEmpty {
                emptyState
            } else if viewModel.filteredDecks.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.title2)
                        .foregroundStyle(.tertiary)
                    Text("No decks match \"\(viewModel.searchText)\"")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 40)
            } else {
                ForEach(viewModel.filteredDecks) { deck in
                    DeckCard(deck: deck, onTap: {
                        selectedDeck = deck
                    }, onQuickStudy: {
                        if deck.cards.count <= 5 {
                            viewModel.startStudySession(for: deck)
                            showStudy = true
                        } else {
                            pendingStudyDeck = deck
                            showStudyModeSheet = true
                        }
                    })
                    .contextMenu {
                        Button {
                            pendingStudyDeck = deck
                            showStudyModeSheet = true
                        } label: {
                            Label("Study", systemImage: "play.fill")
                        }
                        .disabled(deck.cards.isEmpty)

                        Button {
                            viewModel.duplicateDeck(deck)
                        } label: {
                            Label("Duplicate", systemImage: "doc.on.doc")
                        }

                        Button {
                            viewModel.resetDeckProgress(deck)
                        } label: {
                            Label("Reset Progress", systemImage: "arrow.counterclockwise")
                        }

                        Divider()

                        Button(role: .destructive) {
                            viewModel.deleteDeck(deck)
                        } label: {
                            Label("Delete Deck", systemImage: "trash")
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "rectangle.on.rectangle.angled")
                .font(.system(size: 56))
                .foregroundStyle(.tertiary)

            Text("No Flashcard Decks")
                .font(.title3.bold())

            Text("Create your first deck to start studying with flashcards.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showAddDeck = true
            } label: {
                Label("Create Deck", systemImage: "plus")
                    .font(.subheadline.bold())
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.orange)
                    .foregroundStyle(.white)
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }
}

private struct StatCard: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 14))
    }
}

private struct DeckCard: View {
    let deck: FlashcardDeck
    let onTap: () -> Void
    let onQuickStudy: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 14)
                            .fill(
                                LinearGradient(
                                    colors: [Color.fromName(deck.colorName).opacity(0.2), Color.fromName(deck.colorName).opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 48, height: 48)
                        Image(systemName: deck.iconName)
                            .font(.title2)
                            .foregroundStyle(Color.fromName(deck.colorName))
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(deck.name)
                            .font(.headline)
                            .foregroundStyle(.primary)

                        HStack(spacing: 6) {
                            Text("\(deck.cards.count) cards")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)

                            if deck.dueCount > 0 {
                                Text("\(deck.dueCount) due")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.orange)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.orange.opacity(0.1))
                                    .clipShape(Capsule())
                            }

                            if deck.favoriteCards.count > 0 {
                                HStack(spacing: 2) {
                                    Image(systemName: "heart.fill")
                                        .font(.system(size: 9))
                                    Text("\(deck.favoriteCards.count)")
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(.pink)
                            }
                        }

                        if let lastStudied = deck.lastStudiedText {
                            Text("Studied \(lastStudied)")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 8) {
                        ZStack {
                            Circle()
                                .stroke(Color(.tertiarySystemFill), lineWidth: 3)
                                .frame(width: 40, height: 40)
                            Circle()
                                .trim(from: 0, to: deck.masteryPercentage)
                                .stroke(Color.fromName(deck.colorName), style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                .frame(width: 40, height: 40)
                                .rotationEffect(.degrees(-90))
                            Text("\(Int(deck.masteryPercentage * 100))")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.fromName(deck.colorName))
                        }

                        if !deck.cards.isEmpty {
                            Button {
                                onQuickStudy()
                            } label: {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.white)
                                    .frame(width: 28, height: 28)
                                    .background(Color.fromName(deck.colorName).gradient)
                                    .clipShape(Circle())
                            }
                        }
                    }
                }

                if !deck.cards.isEmpty {
                    GeometryReader { geo in
                        HStack(spacing: 2) {
                            let total = Double(deck.cards.count)
                            if deck.masteredCount > 0 {
                                Capsule().fill(Color.purple).frame(width: (Double(deck.masteredCount) / total) * geo.size.width)
                            }
                            if deck.familiarCount > 0 {
                                Capsule().fill(Color.green).frame(width: (Double(deck.familiarCount) / total) * geo.size.width)
                            }
                            if deck.learningCount > 0 {
                                Capsule().fill(Color.orange).frame(width: (Double(deck.learningCount) / total) * geo.size.width)
                            }
                            Capsule().fill(Color(.tertiarySystemFill))
                        }
                    }
                    .frame(height: 5)
                    .clipShape(Capsule())

                    HStack(spacing: 12) {
                        ConfidencePill(label: "New", count: deck.newCount, color: .blue)
                        ConfidencePill(label: "Learning", count: deck.learningCount, color: .orange)
                        ConfidencePill(label: "Familiar", count: deck.familiarCount, color: .green)
                        ConfidencePill(label: "Mastered", count: deck.masteredCount, color: .purple)
                        Spacer()
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

private struct ConfidencePill: View {
    let label: String
    let count: Int
    let color: Color

    var body: some View {
        HStack(spacing: 3) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(count)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }
}

private struct AddDeckSheet: View {
    let viewModel: FlashcardViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var name: String = ""
    @State private var subject: String = ""
    @State private var selectedColor: String = "blue"
    @State private var selectedIcon: String = "rectangle.on.rectangle"
    @State private var dailyGoal: Int = 10

    private let colors = ["blue", "purple", "orange", "green", "red", "pink", "teal", "indigo"]
    private let icons = ["rectangle.on.rectangle", "book.fill", "function", "flask.fill", "globe.americas.fill",
                         "paintpalette.fill", "laptopcomputer", "music.note", "brain.head.profile.fill", "star.fill"]
    private let goalOptions = [5, 10, 15, 20, 30, 50]

    var body: some View {
        NavigationStack {
            Form {
                Section("Deck Info") {
                    TextField("Deck Name", text: $name)
                    TextField("Subject", text: $subject)
                }

                Section("Daily Goal") {
                    Picker("Cards per day", selection: $dailyGoal) {
                        ForEach(goalOptions, id: \.self) { goal in
                            Text("\(goal) cards").tag(goal)
                        }
                    }
                }

                Section("Color") {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(colors, id: \.self) { color in
                                Button {
                                    selectedColor = color
                                } label: {
                                    Circle()
                                        .fill(Color.fromName(color))
                                        .frame(width: 36, height: 36)
                                        .overlay {
                                            if selectedColor == color {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                selectedIcon = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .background(selectedIcon == icon ? Color.fromName(selectedColor).opacity(0.15) : Color(.tertiarySystemFill))
                                    .foregroundStyle(selectedIcon == icon ? Color.fromName(selectedColor) : .secondary)
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
            }
            .navigationTitle("New Deck")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        let deck = FlashcardDeck(
                            name: name,
                            subject: subject,
                            colorName: selectedColor,
                            iconName: selectedIcon,
                            dailyGoal: dailyGoal
                        )
                        viewModel.addDeck(deck)
                        dismiss()
                    }
                    .disabled(name.isEmpty || subject.isEmpty)
                }
            }
        }
        .presentationDetents([.large])
    }
}

private struct DeckDetailSheet: View {
    @Bindable var viewModel: FlashcardViewModel
    let deck: FlashcardDeck
    let onStudy: (StudyMode) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var showAddCard: Bool = false
    @State private var editingCard: Flashcard?
    @State private var sortByConfidence: Bool = false
    @State private var showFavoritesOnly: Bool = false

    private var currentDeck: FlashcardDeck {
        viewModel.decks.first(where: { $0.id == deck.id }) ?? deck
    }

    private var sortedCards: [Flashcard] {
        var cards = currentDeck.cards
        if showFavoritesOnly {
            cards = cards.filter { $0.isFavorite }
        }
        if sortByConfidence {
            cards = cards.sorted { $0.confidence.sortOrder < $1.confidence.sortOrder }
        }
        return cards
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(spacing: 14) {
                        HStack {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(currentDeck.name)
                                    .font(.title2.bold())
                                HStack(spacing: 8) {
                                    Text("\(currentDeck.cards.count) cards")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                    if currentDeck.dueCount > 0 {
                                        Text("\(currentDeck.dueCount) due")
                                            .font(.caption.bold())
                                            .foregroundStyle(.orange)
                                    }
                                    if currentDeck.favoriteCards.count > 0 {
                                        HStack(spacing: 2) {
                                            Image(systemName: "heart.fill")
                                                .font(.system(size: 10))
                                            Text("\(currentDeck.favoriteCards.count)")
                                                .font(.caption.bold())
                                        }
                                        .foregroundStyle(.pink)
                                    }
                                }
                            }
                            Spacer()
                        }

                        if !currentDeck.cards.isEmpty {
                            HStack(spacing: 8) {
                                studyModeButton("All", mode: .all, count: currentDeck.cards.count)
                                studyModeButton("Due", mode: .dueOnly, count: currentDeck.dueCount)
                                studyModeButton("New", mode: .newOnly, count: currentDeck.newCount)
                                studyModeButton("Hard", mode: .hardOnly, count: currentDeck.learningCount)
                            }
                        }
                    }
                }

                Section {
                    HStack {
                        Text("Cards")
                            .font(.headline)
                        Spacer()

                        Button {
                            showFavoritesOnly.toggle()
                        } label: {
                            Image(systemName: showFavoritesOnly ? "heart.fill" : "heart")
                                .foregroundStyle(showFavoritesOnly ? .pink : .secondary)
                        }
                        .padding(.trailing, 8)

                        Button {
                            sortByConfidence.toggle()
                        } label: {
                            Image(systemName: sortByConfidence ? "arrow.up.arrow.down.circle.fill" : "arrow.up.arrow.down.circle")
                                .foregroundStyle(sortByConfidence ? Color.fromName(currentDeck.colorName) : .secondary)
                        }
                    }

                    if sortedCards.isEmpty {
                        HStack {
                            Spacer()
                            VStack(spacing: 8) {
                                Image(systemName: showFavoritesOnly ? "heart.slash" : "doc.text")
                                    .font(.title2)
                                    .foregroundStyle(.tertiary)
                                Text(showFavoritesOnly ? "No starred cards" : "No cards yet")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(.vertical, 20)
                            Spacer()
                        }
                    } else {
                        ForEach(sortedCards) { card in
                            Button {
                                editingCard = card
                            } label: {
                                HStack(spacing: 10) {
                                    if card.isFavorite {
                                        Image(systemName: "heart.fill")
                                            .font(.system(size: 10))
                                            .foregroundStyle(.pink)
                                    }
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text(card.front)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(.primary)
                                        HStack {
                                            Text(card.back)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                            Spacer()
                                            HStack(spacing: 4) {
                                                Image(systemName: card.confidence.iconName)
                                                    .font(.system(size: 10))
                                                if card.reviewCount > 0 {
                                                    Text("\(card.reviewCount)x")
                                                        .font(.system(size: 10, weight: .medium))
                                                }
                                            }
                                            .foregroundStyle(Color.fromName(card.confidence.colorName))
                                        }
                                        if !card.hint.isEmpty {
                                            HStack(spacing: 3) {
                                                Image(systemName: "lightbulb.fill")
                                                    .font(.system(size: 9))
                                                Text(card.hint)
                                                    .font(.system(size: 11))
                                                    .lineLimit(1)
                                            }
                                            .foregroundStyle(.yellow.opacity(0.8))
                                        }
                                    }
                                }
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    viewModel.deleteCard(from: deck.id, card: card)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading) {
                                Button {
                                    viewModel.toggleFavoriteCard(in: deck.id, card: card)
                                } label: {
                                    Label(card.isFavorite ? "Unstar" : "Star", systemImage: card.isFavorite ? "heart.slash" : "heart.fill")
                                }
                                .tint(.pink)

                                Button {
                                    editingCard = card
                                } label: {
                                    Label("Edit", systemImage: "pencil")
                                }
                                .tint(.blue)
                            }
                        }
                    }

                    Button {
                        showAddCard = true
                    } label: {
                        Label("Add Card", systemImage: "plus.circle.fill")
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showAddCard) {
                AddCardSheet(viewModel: viewModel, deckId: deck.id)
            }
            .sheet(item: $editingCard) { card in
                EditCardSheet(viewModel: viewModel, deckId: deck.id, card: card)
            }
        }
        .presentationDetents([.large])
    }

    private func studyModeButton(_ label: String, mode: StudyMode, count: Int) -> some View {
        Button {
            guard count > 0 else { return }
            onStudy(mode)
        } label: {
            VStack(spacing: 4) {
                Text("\(count)")
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                Text(label)
                    .font(.system(size: 10, weight: .medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(count > 0 ? Color.fromName(currentDeck.colorName).opacity(0.1) : Color(.tertiarySystemFill))
            .foregroundStyle(count > 0 ? AnyShapeStyle(Color.fromName(currentDeck.colorName)) : AnyShapeStyle(.tertiary))
            .clipShape(.rect(cornerRadius: 10))
        }
        .disabled(count == 0)
    }
}

private struct AddCardSheet: View {
    let viewModel: FlashcardViewModel
    let deckId: UUID
    @Environment(\.dismiss) private var dismiss
    @State private var front: String = ""
    @State private var back: String = ""
    @State private var hint: String = ""
    @State private var cardCount: Int = 0
    @FocusState private var focusedField: Field?

    private enum Field { case front, back, hint }

    var body: some View {
        NavigationStack {
            Form {
                Section("Front (Question)") {
                    TextEditor(text: $front)
                        .frame(minHeight: 80)
                        .focused($focusedField, equals: .front)
                }
                Section("Back (Answer)") {
                    TextEditor(text: $back)
                        .frame(minHeight: 80)
                        .focused($focusedField, equals: .back)
                }
                Section {
                    TextField("Optional hint", text: $hint)
                        .focused($focusedField, equals: .hint)
                } header: {
                    Text("Hint")
                } footer: {
                    Text("A clue shown before revealing the answer")
                }
                if cardCount > 0 {
                    Section {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("\(cardCount) card\(cardCount == 1 ? "" : "s") added")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Add Cards")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let card = Flashcard(
                            front: front.trimmingCharacters(in: .whitespacesAndNewlines),
                            back: back.trimmingCharacters(in: .whitespacesAndNewlines),
                            hint: hint.trimmingCharacters(in: .whitespacesAndNewlines)
                        )
                        viewModel.addCard(to: deckId, card: card)
                        cardCount += 1
                        front = ""
                        back = ""
                        hint = ""
                        focusedField = .front
                    }
                    .disabled(front.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || back.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear { focusedField = .front }
        }
        .presentationDetents([.medium, .large])
        .presentationContentInteraction(.scrolls)
    }
}

private struct EditCardSheet: View {
    let viewModel: FlashcardViewModel
    let deckId: UUID
    let card: Flashcard
    @Environment(\.dismiss) private var dismiss
    @State private var front: String = ""
    @State private var back: String = ""
    @State private var hint: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Front (Question)") {
                    TextEditor(text: $front)
                        .frame(minHeight: 80)
                }
                Section("Back (Answer)") {
                    TextEditor(text: $back)
                        .frame(minHeight: 80)
                }
                Section {
                    TextField("Optional hint", text: $hint)
                } header: {
                    Text("Hint")
                } footer: {
                    Text("A clue shown before revealing the answer")
                }
                Section {
                    HStack {
                        Text("Confidence")
                        Spacer()
                        HStack(spacing: 4) {
                            Image(systemName: card.confidence.iconName)
                                .font(.caption)
                            Text(card.confidence.rawValue)
                                .font(.subheadline)
                        }
                        .foregroundStyle(Color.fromName(card.confidence.colorName))
                    }
                    HStack {
                        Text("Times Reviewed")
                        Spacer()
                        Text("\(card.reviewCount)")
                            .foregroundStyle(.secondary)
                    }
                    if let days = card.daysSinceLastReview {
                        HStack {
                            Text("Last Reviewed")
                            Spacer()
                            Text("\(days) day\(days == 1 ? "" : "s") ago")
                                .foregroundStyle(.secondary)
                        }
                    }
                    HStack {
                        Text("Starred")
                        Spacer()
                        Image(systemName: card.isFavorite ? "heart.fill" : "heart")
                            .foregroundStyle(card.isFavorite ? .pink : .secondary)
                    }
                }
            }
            .navigationTitle("Edit Card")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = card
                        updated.front = front.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.back = back.trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.hint = hint.trimmingCharacters(in: .whitespacesAndNewlines)
                        viewModel.updateCard(in: deckId, card: updated)
                        dismiss()
                    }
                    .disabled(front.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || back.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
            .onAppear {
                front = card.front
                back = card.back
                hint = card.hint
            }
        }
        .presentationDetents([.medium, .large])
        .presentationContentInteraction(.scrolls)
    }
}
