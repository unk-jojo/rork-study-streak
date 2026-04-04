import SwiftUI

struct StudyPetView: View {
    @Bindable var petViewModel: StudyPetViewModel
    @Bindable var studyViewModel: StudyViewModel
    @State private var showAdoptSheet: Bool = false
    @State private var petScale: CGFloat = 1.0
    @State private var petRotation: Double = 0
    @State private var floatOffset: CGFloat = 0
    @State private var sparkleOpacity: Double = 0
    @State private var selectedTab: PetTab = .care
    @State private var heartOffsets: [(x: CGFloat, y: CGFloat)] = []
    @State private var showHearts: Bool = false

    private enum PetTab: String, CaseIterable {
        case care = "Care"
        case style = "Style"
        case milestones = "Milestones"

        var icon: String {
            switch self {
            case .care: return "heart.fill"
            case .style: return "sparkles"
            case .milestones: return "trophy.fill"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if petViewModel.hasPet {
                    petHeroSection
                    tabPicker
                    switch selectedTab {
                    case .care:
                        interactionsSection
                        feedSection
                        statsSection
                    case .style:
                        accessoriesSection
                    case .milestones:
                        milestonesSection
                    }
                } else {
                    adoptSection
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Study Pet")
        .navigationBarTitleDisplayMode(.large)
        .sheet(isPresented: $showAdoptSheet) {
            AdoptPetSheet(petViewModel: petViewModel)
                .presentationDetents([.large])
        }
        .sensoryFeedback(.success, trigger: petViewModel.showLevelUp)
        .sensoryFeedback(.impact(weight: .medium), trigger: petViewModel.showFeedAnimation)
        .sensoryFeedback(.impact(weight: .light), trigger: petViewModel.heartParticles)
    }

    // MARK: - Pet Hero

    private var petHeroSection: some View {
        VStack(spacing: 0) {
            ZStack {
                petBackground
                    .frame(height: 220)

                VStack(spacing: 0) {
                    ZStack {
                        if petViewModel.showSpeechBubble {
                            speechBubble
                                .transition(.scale(scale: 0.5, anchor: .bottom).combined(with: .opacity))
                                .offset(y: -60)
                        }

                        Text(petViewModel.pet.species.emoji)
                            .font(.system(size: 80 * petViewModel.pet.petSizeMultiplier))
                            .scaleEffect(petScale)
                            .rotationEffect(.degrees(petRotation))
                            .offset(y: floatOffset)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 2).repeatForever(autoreverses: true)) {
                                    floatOffset = -10
                                }
                            }

                        if let hat = petViewModel.pet.hatAccessory {
                            Image(systemName: hat.icon)
                                .font(.system(size: 28))
                                .foregroundStyle(.yellow.gradient)
                                .offset(y: -55 * petViewModel.pet.petSizeMultiplier + floatOffset)
                        }

                        if showHearts {
                            ForEach(0..<heartOffsets.count, id: \.self) { i in
                                Text("❤️")
                                    .font(.title3)
                                    .offset(x: heartOffsets[i].x, y: heartOffsets[i].y)
                                    .opacity(showHearts ? 0 : 1)
                                    .animation(.easeOut(duration: 1.0).delay(Double(i) * 0.08), value: showHearts)
                            }
                        }

                        if petViewModel.showFeedAnimation {
                            ForEach(0..<6, id: \.self) { i in
                                Text(["✨", "⭐", "💫"][i % 3])
                                    .font(.title3)
                                    .offset(
                                        x: CGFloat.random(in: -50...50),
                                        y: CGFloat.random(in: -70...(-20))
                                    )
                                    .opacity(sparkleOpacity)
                                    .onAppear {
                                        withAnimation(.easeOut(duration: 0.8).delay(Double(i) * 0.08)) {
                                            sparkleOpacity = 1
                                        }
                                        withAnimation(.easeIn(duration: 0.4).delay(0.9)) {
                                            sparkleOpacity = 0
                                        }
                                        if i == 0 {
                                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) {
                                                petViewModel.showFeedAnimation = false
                                            }
                                        }
                                    }
                            }
                        }
                    }

                    Text(petViewModel.pet.mood.emoji)
                        .font(.title3)
                        .padding(.top, 4)
                }
            }
            .clipShape(.rect(cornerRadius: 20, style: .continuous))

            VStack(spacing: 8) {
                HStack(spacing: 8) {
                    Text(petViewModel.pet.name)
                        .font(.title2.bold())

                    evolutionBadge
                }

                Text("\(petViewModel.pet.species.personality)")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                xpBar
                    .padding(.horizontal, 4)

                if petViewModel.pet.careStreak > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "flame.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                        Text("\(petViewModel.pet.careStreak) day care streak")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.orange)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
                }

                if petViewModel.showLevelUp {
                    levelUpBanner
                        .padding(.top, 4)
                }

                if petViewModel.showEvolutionAnimation {
                    evolutionBanner
                        .padding(.top, 4)
                }
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 20)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private var speechBubble: some View {
        Text(petViewModel.currentMessage)
            .font(.caption.weight(.medium))
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Color(.secondarySystemGroupedBackground)
                    .shadow(.drop(color: .black.opacity(0.08), radius: 8, y: 4))
            )
            .clipShape(.rect(cornerRadius: 12))
    }

    private var evolutionBadge: some View {
        HStack(spacing: 3) {
            Image(systemName: petViewModel.pet.evolutionTier.icon)
                .font(.system(size: 9))
            Text(petViewModel.pet.evolutionTier.title)
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(evolutionColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(evolutionColor.opacity(0.12))
        .clipShape(Capsule())
    }

    private var evolutionColor: Color {
        switch petViewModel.pet.evolutionTier {
        case .baby: return .green
        case .juvenile: return .blue
        case .adult: return .purple
        case .master: return .orange
        }
    }

    private var xpBar: some View {
        HStack(spacing: 6) {
            Text("Lvl \(petViewModel.pet.level)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(evolutionColor)
                .monospacedDigit()

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.tertiarySystemFill))
                    Capsule()
                        .fill(
                            LinearGradient(colors: [evolutionColor.opacity(0.7), evolutionColor], startPoint: .leading, endPoint: .trailing)
                        )
                        .frame(width: max(geo.size.width * petViewModel.pet.levelProgress, 4))
                        .animation(.spring(duration: 0.5), value: petViewModel.pet.levelProgress)
                }
            }
            .frame(height: 8)

            Text("\(petViewModel.pet.experience)/\(petViewModel.pet.experienceForNextLevel)")
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private var petBackground: some View {
        ZStack {
            if let bg = petViewModel.pet.backgroundAccessory {
                switch bg {
                case .flowerField:
                    LinearGradient(colors: [.green.opacity(0.25), .yellow.opacity(0.15), .green.opacity(0.08)], startPoint: .bottomLeading, endPoint: .topTrailing)
                case .nightSky:
                    LinearGradient(colors: [.indigo.opacity(0.4), .purple.opacity(0.2), .blue.opacity(0.1)], startPoint: .top, endPoint: .bottom)
                case .library:
                    LinearGradient(colors: [.brown.opacity(0.2), .orange.opacity(0.12), .brown.opacity(0.06)], startPoint: .bottomLeading, endPoint: .topTrailing)
                case .beach:
                    LinearGradient(colors: [.cyan.opacity(0.25), .yellow.opacity(0.15), .orange.opacity(0.08)], startPoint: .top, endPoint: .bottom)
                case .space:
                    LinearGradient(colors: [.black.opacity(0.3), .indigo.opacity(0.25), .purple.opacity(0.15)], startPoint: .top, endPoint: .bottom)
                case .cozyRoom:
                    LinearGradient(colors: [.orange.opacity(0.2), .yellow.opacity(0.1), .brown.opacity(0.08)], startPoint: .bottomLeading, endPoint: .topTrailing)
                default:
                    Color.clear
                }
            } else {
                MeshGradient(
                    width: 3, height: 3,
                    points: [
                        [0, 0], [0.5, 0], [1, 0],
                        [0, 0.5], [0.5, 0.5], [1, 0.5],
                        [0, 1], [0.5, 1], [1, 1]
                    ],
                    colors: [
                        .orange.opacity(0.08), .pink.opacity(0.06), .purple.opacity(0.05),
                        .yellow.opacity(0.06), .orange.opacity(0.12), .blue.opacity(0.04),
                        .green.opacity(0.04), .cyan.opacity(0.06), .indigo.opacity(0.05)
                    ]
                )
            }
        }
    }

    private var levelUpBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.up.circle.fill")
                .font(.title3)
                .foregroundStyle(.yellow)
                .symbolEffect(.bounce, value: petViewModel.showLevelUp)
            VStack(alignment: .leading, spacing: 2) {
                Text("Level Up!")
                    .font(.subheadline.bold())
                Text("\(petViewModel.pet.name) reached level \(petViewModel.pet.level)!")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                withAnimation(.spring) { petViewModel.showLevelUp = false }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(
            LinearGradient(colors: [.yellow.opacity(0.15), .orange.opacity(0.08)], startPoint: .leading, endPoint: .trailing)
        )
        .clipShape(.rect(cornerRadius: 12))
        .transition(.scale.combined(with: .opacity))
    }

    private var evolutionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: petViewModel.pet.evolutionTier.icon)
                .font(.title3)
                .foregroundStyle(evolutionColor)
                .symbolEffect(.bounce, value: petViewModel.showEvolutionAnimation)
            VStack(alignment: .leading, spacing: 2) {
                Text("Evolution!")
                    .font(.subheadline.bold())
                Text("\(petViewModel.pet.name) evolved to \(petViewModel.pet.evolutionTier.title)!")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                withAnimation(.spring) { petViewModel.showEvolutionAnimation = false }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .background(
            LinearGradient(colors: [evolutionColor.opacity(0.15), evolutionColor.opacity(0.05)], startPoint: .leading, endPoint: .trailing)
        )
        .clipShape(.rect(cornerRadius: 12))
        .transition(.scale.combined(with: .opacity))
    }

    // MARK: - Tab Picker

    private var tabPicker: some View {
        HStack(spacing: 4) {
            ForEach(PetTab.allCases, id: \.self) { tab in
                Button {
                    withAnimation(.snappy) { selectedTab = tab }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.icon)
                            .font(.caption2)
                        Text(tab.rawValue)
                            .font(.subheadline.weight(.medium))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(selectedTab == tab ? Color(.label).opacity(0.08) : Color.clear)
                    .foregroundStyle(selectedTab == tab ? .primary : .secondary)
                    .clipShape(.rect(cornerRadius: 10))
                }
            }
        }
        .padding(4)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Interactions

    private var interactionsSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Interact")
                .font(.headline)
                .padding(.horizontal, 4)

            HStack(spacing: 10) {
                interactionButton(
                    icon: "hand.raised.fill",
                    label: "Pet",
                    color: .pink,
                    count: petViewModel.pet.totalPets
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.4)) {
                        petScale = 1.15
                        petRotation = 3
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.4).delay(0.15)) {
                        petScale = 1.0
                        petRotation = 0
                    }
                    spawnHearts()
                    petViewModel.petThePet()
                }

                interactionButton(
                    icon: "figure.play",
                    label: "Play",
                    color: .blue,
                    count: petViewModel.pet.totalPlays
                ) {
                    withAnimation(.spring(response: 0.25, dampingFraction: 0.3)) {
                        petScale = 0.85
                    }
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.3).delay(0.12)) {
                        petScale = 1.15
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(0.3)) {
                        petScale = 1.0
                    }
                    petViewModel.playWithPet()
                }

                interactionButton(
                    icon: "cup.and.saucer.fill",
                    label: "Treat",
                    color: .orange,
                    count: petViewModel.pet.treatCount
                ) {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                        petScale = 1.1
                    }
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.5).delay(0.2)) {
                        petScale = 1.0
                    }
                    petViewModel.giveTreat()
                }
            }
        }
    }

    private func interactionButton(icon: String, label: String, color: Color, count: Int, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack(alignment: .topTrailing) {
                    Image(systemName: icon)
                        .font(.title2)
                        .foregroundStyle(color)
                        .frame(width: 44, height: 44)
                        .background(color.opacity(0.12))
                        .clipShape(Circle())

                    if count > 0 {
                        Text("\(min(count, 999))")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(color)
                            .clipShape(Capsule())
                            .offset(x: 4, y: -4)
                    }
                }
                Text(label)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
        }
    }

    private func spawnHearts() {
        heartOffsets = (0..<4).map { _ in
            (x: CGFloat.random(in: -40...40), y: CGFloat.random(in: -70...(-20)))
        }
        showHearts = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            showHearts = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            showHearts = false
        }
    }

    // MARK: - Stats

    private var statsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stats")
                .font(.headline)
                .padding(.horizontal, 4)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                PetStatTile(icon: "heart.fill", value: "\(Int(petViewModel.pet.hunger * 100))%", label: "Fullness", color: .red, progress: petViewModel.pet.hunger)
                PetStatTile(icon: "face.smiling.fill", value: "\(Int(petViewModel.pet.happiness * 100))%", label: "Happiness", color: .yellow, progress: petViewModel.pet.happiness)
                PetStatTile(icon: "clock.fill", value: formatMinutes(petViewModel.pet.totalStudyMinutesFed), label: "Total Fed", color: .blue, progress: nil)
                PetStatTile(icon: "hand.tap.fill", value: "\(petViewModel.pet.interactionCount)", label: "Interactions", color: .purple, progress: nil)
            }
        }
    }

    private func formatMinutes(_ minutes: Int) -> String {
        if minutes >= 60 {
            let hours = minutes / 60
            let mins = minutes % 60
            return mins > 0 ? "\(hours)h \(mins)m" : "\(hours)h"
        }
        return "\(minutes)m"
    }

    // MARK: - Feed

    private var feedSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "fork.knife")
                    .foregroundStyle(.orange)
                Text("Feed \(petViewModel.pet.name)")
                    .font(.headline)
            }

            let streakBonus = min(petViewModel.pet.careStreak, 7)
            if streakBonus > 0 {
                HStack(spacing: 4) {
                    Image(systemName: "bolt.fill")
                        .font(.caption2)
                        .foregroundStyle(.yellow)
                    Text("Care streak bonus: +\(streakBonus) XP per feed")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            let todayMinutes = Int(studyViewModel.todayTotalMinutes)

            if todayMinutes > 0 {
                Button {
                    petViewModel.feedWithStudy(minutes: min(todayMinutes, 30))
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "plus.circle.fill")
                        Text("Feed with today's study (\(todayMinutes)m)")
                            .font(.subheadline.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Color.orange.gradient)
                    .foregroundStyle(.white)
                    .clipShape(.rect(cornerRadius: 12))
                }
            } else {
                HStack(spacing: 8) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text("Study to earn food for \(petViewModel.pet.name)!")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    // MARK: - Accessories

    private var accessoriesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            if !petViewModel.unlockedAccessories.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.open.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text("Unlocked")
                            .font(.subheadline.weight(.semibold))
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(petViewModel.unlockedAccessories, id: \.self) { accessory in
                            let isEquipped = petViewModel.pet.hatAccessory == accessory || petViewModel.pet.backgroundAccessory == accessory
                            Button {
                                withAnimation(.spring) {
                                    petViewModel.equipAccessory(accessory)
                                }
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: accessory.icon)
                                        .font(.title3)
                                        .foregroundStyle(isEquipped ? .white : .primary)
                                        .frame(width: 40, height: 40)
                                        .background(isEquipped ? evolutionColor : Color(.tertiarySystemFill))
                                        .clipShape(Circle())

                                    Text(accessory.displayName)
                                        .font(.system(size: 10, weight: .medium))
                                        .foregroundStyle(isEquipped ? evolutionColor : .secondary)
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(isEquipped ? evolutionColor.opacity(0.1) : Color(.secondarySystemGroupedBackground))
                                .clipShape(.rect(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .strokeBorder(isEquipped ? evolutionColor : .clear, lineWidth: 1.5)
                                )
                            }
                        }
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }

            if !petViewModel.lockedAccessories.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Locked")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                        ForEach(petViewModel.lockedAccessories, id: \.self) { accessory in
                            VStack(spacing: 6) {
                                ZStack {
                                    Image(systemName: accessory.icon)
                                        .font(.title3)
                                        .foregroundStyle(.quaternary)
                                        .frame(width: 40, height: 40)
                                        .background(Color(.tertiarySystemFill).opacity(0.5))
                                        .clipShape(Circle())

                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(.secondary)
                                        .offset(x: 14, y: 14)
                                }

                                Text("Lvl \(accessory.requiredLevel)")
                                    .font(.system(size: 10, weight: .medium))
                                    .foregroundStyle(.tertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color(.secondarySystemGroupedBackground).opacity(0.6))
                            .clipShape(.rect(cornerRadius: 12))
                        }
                    }
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            }
        }
    }

    // MARK: - Milestones

    private var milestonesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Achievements")
                    .font(.headline)
                Spacer()
                Text("\(petViewModel.achievedMilestoneCount)/\(petViewModel.milestones.count)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .padding(.horizontal, 4)

            VStack(spacing: 8) {
                ForEach(Array(petViewModel.milestones.enumerated()), id: \.offset) { _, milestone in
                    HStack(spacing: 12) {
                        Image(systemName: milestone.achieved ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(milestone.achieved ? .green : Color(.tertiaryLabel))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(milestone.title)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(milestone.achieved ? .primary : .secondary)
                            Text(milestone.description)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }

                        Spacer()

                        if milestone.achieved {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundStyle(.yellow)
                        }
                    }
                    .padding(12)
                    .background(milestone.achieved ? Color.green.opacity(0.06) : Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                }
            }
        }
    }

    // MARK: - Adopt

    private var adoptSection: some View {
        VStack(spacing: 28) {
            Spacer().frame(height: 30)

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [.orange.opacity(0.2), .pink.opacity(0.08), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 90
                        )
                    )
                    .frame(width: 180, height: 180)

                VStack(spacing: 8) {
                    Text("🐾")
                        .font(.system(size: 64))
                        .phaseAnimator([false, true]) { content, phase in
                            content
                                .scaleEffect(phase ? 1.1 : 1.0)
                                .rotationEffect(.degrees(phase ? 5 : -5))
                        } animation: { _ in
                            .easeInOut(duration: 1.5)
                        }
                    Text("🥺")
                        .font(.system(size: 40))
                }
            }

            VStack(spacing: 10) {
                Text("Adopt a Study Pet")
                    .font(.title2.bold())
                Text("Your pet grows, evolves, and levels up as you study. Keep caring for it to unlock accessories and achieve milestones!")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }

            Button {
                showAdoptSheet = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "heart.fill")
                    Text("Adopt Now")
                        .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.orange.gradient)
                .foregroundStyle(.white)
                .clipShape(.rect(cornerRadius: 14))
            }
            .padding(.horizontal, 16)

            ScrollView(.horizontal) {
                HStack(spacing: 16) {
                    ForEach(StudyPet.PetSpecies.allCases, id: \.self) { species in
                        VStack(spacing: 4) {
                            Text(species.emoji)
                                .font(.system(size: 36))
                            Text(species.displayName)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 16)
            .scrollIndicators(.hidden)

            Spacer()
        }
    }
}

// MARK: - Stat Tile

private struct PetStatTile: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    let progress: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(label)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.title3.bold())
                .monospacedDigit()

            if let progress {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color(.tertiarySystemFill))
                        Capsule()
                            .fill(color.gradient)
                            .frame(width: max(geo.size.width * progress, 4))
                    }
                }
                .frame(height: 5)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}

// MARK: - Adopt Sheet

private struct AdoptPetSheet: View {
    @Bindable var petViewModel: StudyPetViewModel
    @State private var petName: String = ""
    @State private var selectedSpecies: StudyPet.PetSpecies = .cat
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    ZStack {
                        Circle()
                            .fill(
                                RadialGradient(
                                    colors: [.orange.opacity(0.15), .clear],
                                    center: .center,
                                    startRadius: 0,
                                    endRadius: 70
                                )
                            )
                            .frame(width: 150, height: 150)

                        Text(selectedSpecies.emoji)
                            .font(.system(size: 80))
                    }
                    .padding(.top, 8)

                    VStack(spacing: 6) {
                        Text(selectedSpecies.displayName)
                            .font(.title3.bold())
                        Text(selectedSpecies.personality)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Name")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                        TextField("Enter a name...", text: $petName)
                            .font(.body)
                            .padding(12)
                            .background(Color(.tertiarySystemFill))
                            .clipShape(.rect(cornerRadius: 10))
                    }
                    .padding(.horizontal, 20)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Choose Species")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 20)

                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 80))], spacing: 10) {
                            ForEach(StudyPet.PetSpecies.allCases, id: \.self) { species in
                                Button {
                                    withAnimation(.spring) { selectedSpecies = species }
                                } label: {
                                    VStack(spacing: 6) {
                                        Text(species.emoji)
                                            .font(.system(size: 36))
                                        Text(species.displayName)
                                            .font(.caption2.weight(.medium))
                                            .foregroundStyle(selectedSpecies == species ? .orange : .secondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(selectedSpecies == species ? Color.orange.opacity(0.12) : Color(.tertiarySystemFill))
                                    .clipShape(.rect(cornerRadius: 12))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .strokeBorder(selectedSpecies == species ? .orange : .clear, lineWidth: 2)
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                    }

                    Button {
                        let name = petName.trimmingCharacters(in: .whitespacesAndNewlines)
                        let finalName = name.isEmpty ? selectedSpecies.displayName : name
                        petViewModel.adoptPet(name: finalName, species: selectedSpecies)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "heart.fill")
                            Text("Adopt \(selectedSpecies.emoji)")
                                .font(.headline)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(Color.orange.gradient)
                        .foregroundStyle(.white)
                        .clipShape(.rect(cornerRadius: 14))
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 32)
            }
            .navigationTitle("Choose Your Pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}
