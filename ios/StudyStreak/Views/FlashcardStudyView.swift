import SwiftUI

struct FlashcardStudyView: View {
    @Bindable var viewModel: FlashcardViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var isFlipped: Bool = false
    @State private var dragOffset: CGSize = .zero
    @State private var cardOpacity: Double = 1
    @State private var showConfetti: Bool = false
    @State private var swipeHint: Flashcard.Rating?
    @State private var streakPulse: Bool = false
    @State private var cardId: UUID = UUID()

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground).ignoresSafeArea()

            if viewModel.isStudyComplete {
                completionView
            } else if let card = viewModel.currentStudyCard {
                VStack(spacing: 0) {
                    header
                    Spacer()
                    swipeIndicators
                    cardView(card)
                        .opacity(cardOpacity)
                        .offset(x: dragOffset.width, y: dragOffset.height * 0.3)
                        .rotationEffect(.degrees(Double(dragOffset.width) / 25))
                        .gesture(swipeGesture)
                    Spacer()
                    if viewModel.isShowingAnswer {
                        ratingButtons
                    } else {
                        flipPrompt(card: card)
                    }
                }
                .padding()
            }
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if viewModel.currentStreak >= 3 {
                HStack(spacing: 3) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13))
                        .foregroundStyle(.orange)
                        .symbolEffect(.bounce, value: streakPulse)
                    Text("\(viewModel.currentStreak)")
                        .font(.system(size: 14, weight: .heavy, design: .rounded))
                        .foregroundStyle(.orange)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.orange.opacity(0.12))
                .clipShape(Capsule())
                .transition(.scale.combined(with: .opacity))
            }

            progressRing

            Spacer()

            HStack(spacing: 8) {
                if viewModel.canUndo {
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.undoLastRating()
                        }
                    } label: {
                        Image(systemName: "arrow.uturn.backward.circle.fill")
                            .font(.title3)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    }
                }

                Button {
                    viewModel.toggleFavorite()
                } label: {
                    Image(systemName: viewModel.currentStudyCard?.isFavorite == true ? "heart.fill" : "heart")
                        .font(.subheadline)
                        .foregroundStyle(viewModel.currentStudyCard?.isFavorite == true ? .pink : .secondary)
                }
                .sensoryFeedback(.impact(flexibility: .soft), trigger: viewModel.currentStudyCard?.isFavorite)
            }
        }
        .padding(.bottom, 4)
        .animation(.spring(duration: 0.3), value: viewModel.currentStreak)
    }

    private var progressRing: some View {
        ZStack {
            Circle()
                .stroke(Color(.tertiarySystemFill), lineWidth: 3)
                .frame(width: 36, height: 36)
            Circle()
                .trim(from: 0, to: viewModel.studyProgress)
                .stroke(.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .frame(width: 36, height: 36)
                .rotationEffect(.degrees(-90))
                .animation(.spring(duration: 0.4), value: viewModel.studyProgress)
            Text("\(viewModel.currentStudyIndex + 1)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }

    private var swipeIndicators: some View {
        HStack {
            swipeLabel("Again", icon: "arrow.counterclockwise", color: .red)
                .opacity(dragOffset.width < -40 ? min(1, Double(-dragOffset.width - 40) / 60) : 0)

            Spacer()

            swipeLabel("Easy", icon: "star.fill", color: .purple)
                .opacity(dragOffset.width > 40 ? min(1, Double(dragOffset.width - 40) / 60) : 0)
        }
        .padding(.horizontal, 8)
        .frame(height: 32)
    }

    private func swipeLabel(_ text: String, icon: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption.bold())
            Text(text)
                .font(.caption.bold())
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(color.opacity(0.12))
        .clipShape(Capsule())
    }

    private var swipeGesture: some Gesture {
        DragGesture()
            .onChanged { value in
                guard viewModel.isShowingAnswer else { return }
                dragOffset = value.translation
                if value.translation.width < -60 {
                    swipeHint = .again
                } else if value.translation.width > 60 {
                    swipeHint = .easy
                } else {
                    swipeHint = nil
                }
            }
            .onEnded { value in
                guard viewModel.isShowingAnswer else {
                    withAnimation(.spring(duration: 0.3)) { dragOffset = .zero }
                    return
                }
                let threshold: CGFloat = 100
                if value.translation.width < -threshold {
                    dismissCard(direction: .left, rating: .again)
                } else if value.translation.width > threshold {
                    dismissCard(direction: .right, rating: .easy)
                } else {
                    withAnimation(.spring(duration: 0.3)) {
                        dragOffset = .zero
                        swipeHint = nil
                    }
                }
            }
    }

    private enum SwipeDirection { case left, right }

    private func dismissCard(direction: SwipeDirection, rating: Flashcard.Rating) {
        let targetX: CGFloat = direction == .left ? -400 : 400
        withAnimation(.easeIn(duration: 0.25)) {
            dragOffset = CGSize(width: targetX, height: dragOffset.height)
            cardOpacity = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isFlipped = false
            viewModel.rateCard(rating)
            dragOffset = .zero
            swipeHint = nil
            cardId = UUID()
            withAnimation(.spring(duration: 0.3)) {
                cardOpacity = 1
            }
            if rating == .good || rating == .easy {
                streakPulse.toggle()
            }
        }
    }

    private func cardView(_ card: Flashcard) -> some View {
        Button {
            withAnimation(.spring(duration: 0.5, bounce: 0.15)) {
                isFlipped.toggle()
                viewModel.flipCard()
            }
        } label: {
            ZStack {
                cardFace(card: card, showingAnswer: false)
                    .opacity(isFlipped ? 0 : 1)
                    .rotation3DEffect(
                        .degrees(isFlipped ? -90 : 0),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.4
                    )

                cardFace(card: card, showingAnswer: true)
                    .opacity(isFlipped ? 1 : 0)
                    .rotation3DEffect(
                        .degrees(isFlipped ? 0 : 90),
                        axis: (x: 0, y: 1, z: 0),
                        perspective: 0.4
                    )
            }
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity)
        .frame(height: 360)
        .id(cardId)
        .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.5), trigger: isFlipped)
    }

    private func cardFace(card: Flashcard, showingAnswer: Bool) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.secondarySystemGroupedBackground))
                .shadow(color: .black.opacity(0.06), radius: 20, y: 10)

            RoundedRectangle(cornerRadius: 24)
                .strokeBorder(
                    showingAnswer
                    ? LinearGradient(colors: [.orange, .red.opacity(0.5)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    : LinearGradient(colors: [Color(.quaternarySystemFill)], startPoint: .top, endPoint: .bottom),
                    lineWidth: 1.5
                )

            VStack(spacing: 16) {
                HStack {
                    HStack(spacing: 5) {
                        Image(systemName: showingAnswer ? "lightbulb.fill" : "questionmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(showingAnswer ? .orange : .blue)
                        Text(showingAnswer ? "ANSWER" : "QUESTION")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(.secondary)
                            .tracking(1.5)
                    }
                    Spacer()
                    HStack(spacing: 6) {
                        if card.isFavorite {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.pink)
                        }
                        if card.reviewCount > 0 {
                            HStack(spacing: 3) {
                                Image(systemName: card.confidence.iconName)
                                    .font(.system(size: 10))
                                Text(card.confidence.rawValue)
                                    .font(.system(size: 10, weight: .semibold))
                            }
                            .foregroundStyle(Color.fromName(card.confidence.colorName))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.fromName(card.confidence.colorName).opacity(0.1))
                            .clipShape(Capsule())
                        }
                    }
                }

                Spacer()

                Text(showingAnswer ? card.back : card.front)
                    .font(.title3)
                    .fontWeight(.medium)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)

                if !showingAnswer && viewModel.showingHint && !card.hint.isEmpty {
                    HStack(spacing: 5) {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(.yellow)
                        Text(card.hint)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .italic()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(.yellow.opacity(0.08))
                    .clipShape(.rect(cornerRadius: 10))
                    .transition(.scale.combined(with: .opacity))
                }

                Spacer()

                if !showingAnswer {
                    HStack(spacing: 14) {
                        HStack(spacing: 4) {
                            Image(systemName: "hand.tap.fill")
                                .font(.system(size: 11))
                            Text("Tap to flip")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundStyle(.tertiary)

                        if !card.hint.isEmpty && !viewModel.showingHint {
                            Button {
                                withAnimation(.spring(duration: 0.3)) {
                                    viewModel.revealHint()
                                }
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "lightbulb.fill")
                                        .font(.system(size: 10))
                                    Text("Hint")
                                        .font(.system(size: 11, weight: .semibold))
                                }
                                .foregroundStyle(.yellow)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(.yellow.opacity(0.12))
                                .clipShape(Capsule())
                            }
                        }
                    }
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.left.and.right")
                            .font(.system(size: 11))
                        Text("Swipe or tap below to rate")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundStyle(.tertiary)
                }
            }
            .padding(24)
        }
    }

    private func flipPrompt(card: Flashcard) -> some View {
        VStack(spacing: 10) {
            Image(systemName: "hand.tap.fill")
                .font(.title2)
                .foregroundStyle(.secondary)
                .symbolEffect(.pulse)
            Text("Tap the card to reveal the answer")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 20)
    }

    private var ratingButtons: some View {
        VStack(spacing: 12) {
            Text("How well did you know this?")
                .font(.caption)
                .foregroundStyle(.tertiary)
                .textCase(.uppercase)
                .tracking(0.5)

            HStack(spacing: 8) {
                RatingButton(label: "Again", icon: "arrow.counterclockwise", color: .red) {
                    rateAndAdvance(.again)
                }
                RatingButton(label: "Hard", icon: "tortoise.fill", color: .orange) {
                    rateAndAdvance(.hard)
                }
                RatingButton(label: "Good", icon: "hand.thumbsup.fill", color: .green) {
                    rateAndAdvance(.good)
                }
                RatingButton(label: "Easy", icon: "star.fill", color: .purple) {
                    rateAndAdvance(.easy)
                }
            }
        }
        .padding(.vertical, 12)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func rateAndAdvance(_ rating: Flashcard.Rating) {
        withAnimation(.spring(duration: 0.35)) {
            cardOpacity = 0
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
            isFlipped = false
            viewModel.rateCard(rating)
            cardId = UUID()
            withAnimation(.spring(duration: 0.3)) {
                cardOpacity = 1
            }
            if rating == .good || rating == .easy {
                streakPulse.toggle()
            }
        }
    }

    private var completionView: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer(minLength: 40)

                Image(systemName: "party.popper.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom)
                    )
                    .symbolEffect(.bounce, value: showConfetti)

                VStack(spacing: 6) {
                    Text("Session Complete!")
                        .font(.title.bold())
                    if let result = viewModel.sessionResult {
                        Text(result.deckName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                if let result = viewModel.sessionResult {
                    VStack(spacing: 16) {
                        HStack(spacing: 10) {
                            resultStat(
                                value: "\(result.totalCards)",
                                label: "Reviewed",
                                icon: "rectangle.stack.fill",
                                color: .blue
                            )
                            resultStat(
                                value: "\(Int(result.accuracy * 100))%",
                                label: "Accuracy",
                                icon: "target",
                                color: .green
                            )
                            resultStat(
                                value: formatDuration(result.duration),
                                label: "Time",
                                icon: "clock.fill",
                                color: .orange
                            )
                            resultStat(
                                value: "\(result.bestStreak)",
                                label: "Best Streak",
                                icon: "flame.fill",
                                color: .red
                            )
                        }

                        VStack(spacing: 8) {
                            HStack(spacing: 0) {
                                ratingBar(count: result.againCount, total: result.totalCards, color: .red, label: "Again")
                                ratingBar(count: result.hardCount, total: result.totalCards, color: .orange, label: "Hard")
                                ratingBar(count: result.goodCount, total: result.totalCards, color: .green, label: "Good")
                                ratingBar(count: result.easyCount, total: result.totalCards, color: .purple, label: "Easy")
                            }
                            .frame(height: 8)
                            .clipShape(Capsule())

                            HStack(spacing: 16) {
                                ratingLegend(color: .red, label: "Again", count: result.againCount)
                                ratingLegend(color: .orange, label: "Hard", count: result.hardCount)
                                ratingLegend(color: .green, label: "Good", count: result.goodCount)
                                ratingLegend(color: .purple, label: "Easy", count: result.easyCount)
                                Spacer()
                            }
                        }
                        .padding(16)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 16))
                    }
                    .padding(.horizontal, 4)

                    if let deckId = viewModel.studyDeckId,
                       let deck = viewModel.decks.first(where: { $0.id == deckId }) {
                        VStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .stroke(Color(.tertiarySystemFill), lineWidth: 6)
                                    .frame(width: 80, height: 80)
                                Circle()
                                    .trim(from: 0, to: deck.masteryPercentage)
                                    .stroke(.orange, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                                    .frame(width: 80, height: 80)
                                    .rotationEffect(.degrees(-90))
                                Text("\(Int(deck.masteryPercentage * 100))%")
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .foregroundStyle(.orange)
                            }

                            Text("Deck Mastery")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .textCase(.uppercase)
                                .tracking(0.5)

                            masteryRing(deck: deck)
                                .frame(height: 6)
                                .padding(.top, 4)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(.rect(cornerRadius: 16))
                        .padding(.horizontal, 4)
                    }
                }

                Spacer(minLength: 20)

                VStack(spacing: 10) {
                    Button {
                        if let deckId = viewModel.studyDeckId,
                           let deck = viewModel.decks.first(where: { $0.id == deckId }) {
                            viewModel.startStudySession(for: deck, mode: viewModel.selectedStudyMode)
                            showConfetti = false
                        }
                    } label: {
                        Label("Study Again", systemImage: "arrow.counterclockwise")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(.orange)
                            .foregroundStyle(.white)
                            .clipShape(.rect(cornerRadius: 14))
                    }

                    Button {
                        dismiss()
                    } label: {
                        Text("Done")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(.primary)
                    }
                }
            }
            .padding(24)
        }
        .onAppear { showConfetti = true }
    }

    private func resultStat(value: String, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
            Text(value)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func ratingBar(count: Int, total: Int, color: Color, label: String) -> some View {
        GeometryReader { geo in
            let fraction = total > 0 ? CGFloat(count) / CGFloat(total) : 0
            Rectangle()
                .fill(count > 0 ? color : Color.clear)
                .frame(width: fraction * geo.size.width)
        }
    }

    private func ratingLegend(color: Color, label: String, count: Int) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text("\(count)")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }

    private func masteryRing(deck: FlashcardDeck) -> some View {
        GeometryReader { geo in
            let total = max(deck.cards.count, 1)
            HStack(spacing: 2) {
                if deck.masteredCount > 0 {
                    Capsule().fill(Color.purple)
                        .frame(width: CGFloat(deck.masteredCount) / CGFloat(total) * geo.size.width)
                }
                if deck.familiarCount > 0 {
                    Capsule().fill(Color.green)
                        .frame(width: CGFloat(deck.familiarCount) / CGFloat(total) * geo.size.width)
                }
                if deck.learningCount > 0 {
                    Capsule().fill(Color.orange)
                        .frame(width: CGFloat(deck.learningCount) / CGFloat(total) * geo.size.width)
                }
                if deck.newCount > 0 {
                    Capsule().fill(Color(.tertiarySystemFill))
                        .frame(width: CGFloat(deck.newCount) / CGFloat(total) * geo.size.width)
                }
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        if mins > 0 {
            return "\(mins)m \(secs)s"
        }
        return "\(secs)s"
    }
}

private struct RatingButton: View {
    let label: String
    let icon: String
    let color: Color
    let action: () -> Void

    @State private var tapped: Bool = false

    var body: some View {
        Button {
            tapped.toggle()
            action()
        } label: {
            VStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.headline)
                    .foregroundStyle(color)
                Text(label)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.08))
            .clipShape(.rect(cornerRadius: 14))
        }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: tapped)
    }
}
