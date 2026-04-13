import SwiftUI

struct SessionCompletionView: View {
    let subjectName: String
    let subjectColor: String
    let subjectIcon: String
    let durationMinutes: Int
    let streak: Int
    let newBadge: Badge?
    let onDismiss: () -> Void

    @State private var showContent: Bool = false
    @State private var showStats: Bool = false
    @State private var showBadge: Bool = false
    @State private var particlePhase: Int = 0
    @State private var ringProgress: Double = 0
    @State private var showShareSheet: Bool = false
    @State private var confettiParticles: [ConfettiParticle] = []

    private var color: Color { Color.fromName(subjectColor) }

    var body: some View {
        ZStack {
            backgroundLayer

            VStack(spacing: 0) {
                Spacer()

                celebrationIcon
                    .padding(.bottom, 24)

                Text("Session Complete!")
                    .font(.system(size: 28, weight: .bold, design: .rounded))
                    .opacity(showContent ? 1 : 0)
                    .offset(y: showContent ? 0 : 20)

                Text(subjectName)
                    .font(.title3.weight(.medium))
                    .foregroundStyle(color)
                    .padding(.top, 4)
                    .opacity(showContent ? 1 : 0)

                statsRow
                    .padding(.top, 32)

                if let badge = newBadge {
                    newBadgeCard(badge)
                        .padding(.top, 24)
                }

                motivationalText
                    .padding(.top, 28)

                Spacer()

                HStack(spacing: 12) {
                    Button {
                        showShareSheet = true
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                            .font(.headline)
                            .frame(width: 52, height: 52)
                    }
                    .buttonStyle(.bordered)
                    .tint(color)
                    .clipShape(.rect(cornerRadius: 14))

                    Button {
                        onDismiss()
                    } label: {
                        Text("Continue")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(color)
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
                .opacity(showStats ? 1 : 0)
                .offset(y: showStats ? 0 : 20)
            }
        }
        .overlay {
            ForEach(confettiParticles) { particle in
                Circle()
                    .fill(particle.color)
                    .frame(width: particle.size, height: particle.size)
                    .position(particle.position)
                    .opacity(particle.opacity)
            }
            .allowsHitTesting(false)
        }
        .sheet(isPresented: $showShareSheet) {
            ShareSessionSheet(subjectName: subjectName, durationMinutes: durationMinutes, streak: streak)
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.1)) {
                showContent = true
            }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(0.4)) {
                showStats = true
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7).delay(0.8)) {
                showBadge = true
            }
            withAnimation(.easeOut(duration: 1.2).delay(0.2)) {
                ringProgress = 1.0
            }
            particlePhase += 1
            spawnConfetti()
        }
        .sensoryFeedback(.success, trigger: showContent)
    }

    private func spawnConfetti() {
        let colors: [Color] = [color, .orange, .yellow, .pink, .purple, .blue, .green, .mint]
        let screenWidth = UIScreen.main.bounds.width
        for i in 0..<30 {
            let particle = ConfettiParticle(
                color: colors[i % colors.count],
                size: CGFloat.random(in: 4...8),
                position: CGPoint(x: CGFloat.random(in: 0...screenWidth), y: -20),
                opacity: 1.0
            )
            confettiParticles.append(particle)
            let delay = Double(i) * 0.03 + 0.2
            withAnimation(.easeIn(duration: Double.random(in: 1.0...2.0)).delay(delay)) {
                confettiParticles[i].position.y = UIScreen.main.bounds.height + 40
                confettiParticles[i].position.x += CGFloat.random(in: -60...60)
            }
            withAnimation(.easeIn(duration: 0.5).delay(delay + 1.2)) {
                confettiParticles[i].opacity = 0
            }
        }
    }

    private var backgroundLayer: some View {
        ZStack {
            Color(.systemBackground)

            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5, 0], [1, 0],
                    [0, 0.5], [0.5, 0.5], [1, 0.5],
                    [0, 1], [0.5, 1], [1, 1]
                ],
                colors: [
                    color.opacity(0.12), .clear, color.opacity(0.06),
                    .clear, color.opacity(0.08), .clear,
                    color.opacity(0.04), .clear, .clear
                ]
            )
        }
        .ignoresSafeArea()
    }

    private var celebrationIcon: some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                Circle()
                    .fill(color.opacity(0.6))
                    .frame(width: 6, height: 6)
                    .offset(y: showContent ? -70 : -30)
                    .rotationEffect(.degrees(Double(i) * 45))
                    .opacity(showContent ? 0 : 0.8)
                    .scaleEffect(showContent ? 1.5 : 0.5)
                    .animation(
                        .spring(response: 0.8, dampingFraction: 0.5).delay(Double(i) * 0.04),
                        value: showContent
                    )
            }

            Circle()
                .stroke(Color(.quaternarySystemFill), lineWidth: 6)
                .frame(width: 120, height: 120)

            Circle()
                .trim(from: 0, to: ringProgress)
                .stroke(color.gradient, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .frame(width: 120, height: 120)
                .rotationEffect(.degrees(-90))

            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 52))
                .foregroundStyle(color)
                .symbolEffect(.bounce, value: showContent)
                .scaleEffect(showContent ? 1 : 0.3)
                .opacity(showContent ? 1 : 0)
        }
    }

    private var statsRow: some View {
        HStack(spacing: 0) {
            completionStat(
                icon: "clock.fill",
                value: formattedDuration,
                label: "Duration",
                statColor: .blue
            )

            Rectangle()
                .fill(Color(.separator).opacity(0.3))
                .frame(width: 1, height: 40)

            completionStat(
                icon: "flame.fill",
                value: "\(streak)",
                label: "Day Streak",
                statColor: .orange
            )

            Rectangle()
                .fill(Color(.separator).opacity(0.3))
                .frame(width: 1, height: 40)

            completionStat(
                icon: "star.fill",
                value: focusRating,
                label: "Focus",
                statColor: .yellow
            )
        }
        .padding(.vertical, 20)
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
        .padding(.horizontal, 24)
        .opacity(showStats ? 1 : 0)
        .offset(y: showStats ? 0 : 30)
    }

    private func completionStat(icon: String, value: String, label: String, statColor: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(statColor)
            Text(value)
                .font(.title3.weight(.bold).monospacedDigit())
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private func newBadgeCard(_ badge: Badge) -> some View {
        HStack(spacing: 14) {
            Image(systemName: badge.iconName)
                .font(.title2)
                .foregroundStyle(.yellow)
                .frame(width: 48, height: 48)
                .background(.yellow.opacity(0.12))
                .clipShape(Circle())
                .symbolEffect(.bounce, value: showBadge)

            VStack(alignment: .leading, spacing: 3) {
                Text("New Badge Earned!")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.yellow)
                Text(badge.name)
                    .font(.headline)
                Text(badge.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [.yellow.opacity(0.08), .orange.opacity(0.04)],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(.yellow.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal, 24)
        .opacity(showBadge ? 1 : 0)
        .scaleEffect(showBadge ? 1 : 0.9)
    }

    private var motivationalText: some View {
        Text(motivationalMessage)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
            .opacity(showStats ? 1 : 0)
    }

    private var formattedDuration: String {
        if durationMinutes >= 60 {
            let h = durationMinutes / 60
            let m = durationMinutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(durationMinutes)m"
    }

    private var focusRating: String {
        if durationMinutes >= 45 { return "Great" }
        if durationMinutes >= 25 { return "Good" }
        if durationMinutes >= 10 { return "Solid" }
        return "Quick"
    }

    private var motivationalMessage: String {
        if durationMinutes >= 60 {
            return "Incredible focus session! You're building serious momentum."
        } else if durationMinutes >= 30 {
            return "Solid work! Consistency like this builds mastery."
        } else if durationMinutes >= 15 {
            return "Every session counts. Keep showing up!"
        }
        return "Quick but effective. Small steps lead to big results."
    }
}

struct ConfettiParticle: Identifiable {
    let id = UUID()
    let color: Color
    let size: CGFloat
    var position: CGPoint
    var opacity: Double
}

private struct ShareSessionSheet: View {
    let subjectName: String
    let durationMinutes: Int
    let streak: Int
    @Environment(\.dismiss) private var dismiss

    private var shareText: String {
        var text = "Just completed a \(formattedDuration) study session on \(subjectName)!"
        if streak > 1 {
            text += " \(streak)-day streak and counting!"
        }
        text += " #StudyStreak"
        return text
    }

    private var formattedDuration: String {
        if durationMinutes >= 60 {
            let h = durationMinutes / 60
            let m = durationMinutes % 60
            return m > 0 ? "\(h)h \(m)m" : "\(h)h"
        }
        return "\(durationMinutes)m"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 48))
                        .foregroundStyle(.green)

                    Text("Share Your Progress")
                        .font(.title3.bold())

                    Text(shareText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .padding(.top, 24)

                if let url = URL(string: "https://apps.apple.com") {
                    ShareLink(item: url, subject: Text("StudyStreak"), message: Text(shareText)) {
                        Label("Share", systemImage: "square.and.arrow.up")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .padding(.horizontal, 32)
                }

                Spacer()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
