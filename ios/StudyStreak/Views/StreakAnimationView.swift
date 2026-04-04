import SwiftUI

struct StreakCelebrationOverlay: View {
    let streak: Int
    @Binding var isPresented: Bool
    @State private var flameScale: CGFloat = 0.3
    @State private var textOpacity: Double = 0
    @State private var particlesVisible: Bool = false
    @State private var ringScale: CGFloat = 0.5
    @State private var ringOpacity: Double = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.5)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.spring) { isPresented = false }
                }

            VStack(spacing: 20) {
                ZStack {
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .stroke(streakColor.opacity(0.3 - Double(i) * 0.1), lineWidth: 2)
                            .frame(width: CGFloat(120 + i * 40), height: CGFloat(120 + i * 40))
                            .scaleEffect(ringScale)
                            .opacity(ringOpacity)
                    }

                    if particlesVisible {
                        ForEach(0..<12, id: \.self) { i in
                            StreakParticle(
                                index: i,
                                color: streakColor,
                                streak: streak
                            )
                        }
                    }

                    Text(streakEmoji)
                        .font(.system(size: 72))
                        .scaleEffect(flameScale)
                }
                .frame(width: 200, height: 200)

                VStack(spacing: 8) {
                    Text("\(streak) Day Streak!")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(
                            LinearGradient(colors: streakGradient, startPoint: .topLeading, endPoint: .bottomTrailing)
                        )

                    Text(streakMessage)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .opacity(textOpacity)

                Button {
                    withAnimation(.spring) { isPresented = false }
                } label: {
                    Text("Keep Going!")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 12)
                        .background(streakColor.gradient)
                        .clipShape(Capsule())
                }
                .opacity(textOpacity)
                .padding(.top, 8)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.5)) {
                flameScale = 1.0
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                ringScale = 1.0
                ringOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.4).delay(0.3)) {
                textOpacity = 1.0
            }
            withAnimation(.easeOut(duration: 0.3).delay(0.15)) {
                particlesVisible = true
            }
        }
    }

    private var streakEmoji: String {
        switch streak {
        case 0..<7: return "🔥"
        case 7..<14: return "⚡"
        case 14..<30: return "🌟"
        case 30..<50: return "🏆"
        case 50..<100: return "💎"
        default: return "👑"
        }
    }

    private var streakColor: Color {
        switch streak {
        case 0..<7: return .orange
        case 7..<14: return .yellow
        case 14..<30: return .blue
        case 30..<50: return .purple
        case 50..<100: return .indigo
        default: return .yellow
        }
    }

    private var streakGradient: [Color] {
        switch streak {
        case 0..<7: return [.yellow, .orange, .red]
        case 7..<14: return [.yellow, .orange]
        case 14..<30: return [.cyan, .blue]
        case 30..<50: return [.purple, .pink]
        case 50..<100: return [.indigo, .purple]
        default: return [.yellow, .orange]
        }
    }

    private var streakMessage: String {
        switch streak {
        case 0..<3: return "You're building a habit!"
        case 3..<7: return "Great consistency!"
        case 7..<14: return "A whole week! Incredible!"
        case 14..<30: return "Two weeks strong! Amazing!"
        case 30..<50: return "A month of dedication!"
        case 50..<100: return "Legendary commitment!"
        default: return "You're a true scholar!"
        }
    }
}

private struct StreakParticle: View {
    let index: Int
    let color: Color
    let streak: Int
    @State private var offset: CGSize = .zero
    @State private var opacity: Double = 1
    @State private var scale: CGFloat = 0.5

    private var particleEmoji: String {
        let options = ["✨", "⭐", "🔥", "💫", "🌟"]
        return options[index % options.count]
    }

    var body: some View {
        Text(particleEmoji)
            .font(.system(size: 18))
            .scaleEffect(scale)
            .offset(offset)
            .opacity(opacity)
            .onAppear {
                let angle = Double(index) * (360.0 / 12.0) * .pi / 180.0
                let distance: CGFloat = CGFloat.random(in: 60...100)
                withAnimation(.easeOut(duration: 0.8).delay(Double(index) * 0.05)) {
                    offset = CGSize(
                        width: cos(angle) * distance,
                        height: sin(angle) * distance
                    )
                    scale = 1.0
                }
                withAnimation(.easeIn(duration: 0.4).delay(0.8)) {
                    opacity = 0
                }
            }
    }
}

struct StreakFlameAnimation: View {
    let streak: Int
    @State private var bounce: Int = 0
    @State private var glowPulse: Bool = false

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [flameColor.opacity(glowPulse ? 0.3 : 0.1), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 55
                    )
                )
                .frame(width: 110, height: 110)
                .onAppear {
                    withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                        glowPulse = true
                    }
                }

            Image(systemName: "flame.fill")
                .font(.system(size: 44))
                .foregroundStyle(
                    LinearGradient(
                        colors: flameGradient,
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .symbolEffect(.bounce, value: bounce)
                .onAppear {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        bounce += 1
                    }
                }

            if streak >= 7 {
                ForEach(0..<min(streak / 7, 5), id: \.self) { i in
                    Image(systemName: "sparkle")
                        .font(.system(size: 8))
                        .foregroundStyle(flameColor)
                        .offset(
                            x: cos(Double(i) * 1.2) * 35,
                            y: sin(Double(i) * 1.2) * 35
                        )
                        .symbolEffect(.variableColor.iterative, options: .repeating.speed(0.3))
                }
            }
        }
    }

    private var flameColor: Color {
        switch streak {
        case 0..<7: return .orange
        case 7..<30: return .red
        case 30..<100: return .purple
        default: return .yellow
        }
    }

    private var flameGradient: [Color] {
        switch streak {
        case 0..<7: return [.yellow, .orange, .red]
        case 7..<30: return [.orange, .red, .pink]
        case 30..<100: return [.red, .purple, .indigo]
        default: return [.yellow, .orange, .red]
        }
    }
}

struct DashboardPetWidget: View {
    let pet: StudyPet
    let hasPet: Bool
    @State private var floatY: CGFloat = 0

    private var tierColor: Color {
        switch pet.evolutionTier {
        case .baby: return .green
        case .juvenile: return .blue
        case .adult: return .purple
        case .master: return .orange
        }
    }

    var body: some View {
        if hasPet {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [tierColor.opacity(0.15), .clear],
                                center: .center,
                                startRadius: 0,
                                endRadius: 28
                            )
                        )
                        .frame(width: 56, height: 56)

                    Text(pet.species.emoji)
                        .font(.system(size: 32))
                        .offset(y: floatY)
                        .onAppear {
                            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                                floatY = -3
                            }
                        }
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(pet.name)
                            .font(.subheadline.bold())
                        Text(pet.mood.emoji)
                            .font(.caption)
                        Spacer()

                        HStack(spacing: 3) {
                            Image(systemName: pet.evolutionTier.icon)
                                .font(.system(size: 8))
                            Text("Lvl \(pet.level)")
                                .font(.caption2.weight(.bold))
                        }
                        .foregroundStyle(tierColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(tierColor.opacity(0.12))
                        .clipShape(Capsule())
                    }

                    HStack(spacing: 8) {
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color(.tertiarySystemFill))
                                Capsule()
                                    .fill(tierColor.gradient)
                                    .frame(width: max(geo.size.width * pet.levelProgress, 4))
                            }
                        }
                        .frame(height: 6)

                        if pet.careStreak > 0 {
                            HStack(spacing: 2) {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 9))
                                Text("\(pet.careStreak)")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                            }
                            .foregroundStyle(.orange)
                        }
                    }
                }
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))
        }
    }
}
