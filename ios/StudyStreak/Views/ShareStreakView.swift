import SwiftUI

struct ShareStreakView: View {
    @Bindable var viewModel: FriendsViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var message: String = ""
    @State private var selectedStyle: ShareStyle = .fire

    enum ShareStyle: String, CaseIterable {
        case fire = "🔥"
        case trophy = "🏆"
        case rocket = "🚀"
        case star = "⭐"

        var gradient: [Color] {
            switch self {
            case .fire: return [.orange, .red]
            case .trophy: return [.yellow, .orange]
            case .rocket: return [.blue, .purple]
            case .star: return [.indigo, .pink]
            }
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                sharePreview
                styleSelector
                messageInput
                shareButton
                Spacer()
            }
            .padding(24)
            .navigationTitle("Share Streak")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }

    private var sharePreview: some View {
        VStack(spacing: 16) {
            Text(selectedStyle.rawValue)
                .font(.system(size: 48))

            Text("7-Day Streak!")
                .font(.system(size: 28, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: selectedStyle.gradient,
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )

            HStack(spacing: 24) {
                VStack(spacing: 2) {
                    Text("7")
                        .font(.title2.bold())
                    Text("Days")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 2) {
                    Text("12h")
                        .font(.title2.bold())
                    Text("Total")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                VStack(spacing: 2) {
                    Text("3")
                        .font(.title2.bold())
                    Text("Badges")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if !message.isEmpty {
                Text("\"\(message)\"")
                    .font(.subheadline.italic())
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(24)
        .background(
            LinearGradient(
                colors: [selectedStyle.gradient[0].opacity(0.08), selectedStyle.gradient[1].opacity(0.04)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private var styleSelector: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Style")
                .font(.subheadline.bold())

            HStack(spacing: 10) {
                ForEach(ShareStyle.allCases, id: \.self) { style in
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            selectedStyle = style
                        }
                    } label: {
                        Text(style.rawValue)
                            .font(.title2)
                            .frame(width: 52, height: 52)
                            .background(
                                selectedStyle == style
                                ? LinearGradient(colors: style.gradient.map { $0.opacity(0.2) }, startPoint: .topLeading, endPoint: .bottomTrailing)
                                : LinearGradient(colors: [Color(.tertiarySystemFill)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            )
                            .clipShape(.rect(cornerRadius: 14))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(selectedStyle == style ? style.gradient[0] : .clear, lineWidth: 2)
                            )
                    }
                }
                Spacer()
            }
        }
    }

    private var messageInput: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Message (optional)")
                .font(.subheadline.bold())
            TextField("Add a message...", text: $message)
                .padding(14)
                .background(Color(.tertiarySystemFill))
                .clipShape(.rect(cornerRadius: 12))
        }
    }

    private var shareButton: some View {
        Button {
            viewModel.shareStreak(streak: 7, totalHours: 12, message: message)
            dismiss()
        } label: {
            Label("Share with Friends", systemImage: "paperplane.fill")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(
                        colors: selectedStyle.gradient,
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(.rect(cornerRadius: 16))
        }
        .sensoryFeedback(.success, trigger: false)
    }
}
