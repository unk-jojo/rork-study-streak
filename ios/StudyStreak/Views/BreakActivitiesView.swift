import SwiftUI
import Combine

struct BreakActivitiesView: View {
    let isLongBreak: Bool
    let onDismiss: () -> Void
    @State private var activities: [BreakActivity] = []
    @State private var selectedActivity: BreakActivity?
    @State private var activityTimer: Int = 0
    @State private var isActivityRunning: Bool = false
    @State private var currentStep: Int = 0
    @State private var showCompletion: Bool = false

    var body: some View {
        NavigationStack {
            Group {
                if let activity = selectedActivity {
                    activityDetailView(activity)
                } else {
                    activityListView
                }
            }
            .navigationTitle(selectedActivity != nil ? "" : "Break Activities")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Skip") {
                        onDismiss()
                    }
                    .foregroundStyle(.secondary)
                }
            }
        }
        .onAppear {
            activities = BreakActivity.randomForBreak(isLongBreak: isLongBreak)
        }
    }

    private var activityListView: some View {
        ScrollView {
            VStack(spacing: 20) {
                headerCard

                VStack(spacing: 12) {
                    ForEach(activities) { activity in
                        Button {
                            withAnimation(.snappy) {
                                selectedActivity = activity
                                activityTimer = activity.durationSeconds
                                currentStep = 0
                            }
                        } label: {
                            activityCard(activity)
                        }
                    }
                }

                moreActivitiesSection
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
    }

    private var headerCard: some View {
        VStack(spacing: 12) {
            Image(systemName: isLongBreak ? "cup.and.saucer.fill" : "leaf.fill")
                .font(.system(size: 36))
                .foregroundStyle(isLongBreak ? .teal : .green)
                .symbolEffect(.breathe)

            Text(isLongBreak ? "Long Break" : "Short Break")
                .font(.title2.weight(.bold))

            Text("Pick an activity to recharge")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private func activityCard(_ activity: BreakActivity) -> some View {
        HStack(spacing: 14) {
            Image(systemName: activity.category.iconName)
                .font(.title3)
                .foregroundStyle(categoryColor(activity.category))
                .frame(width: 44, height: 44)
                .background(categoryColor(activity.category).opacity(0.12))
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                Text(activity.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(activity.description)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(activity.durationLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(categoryColor(activity.category))

                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var moreActivitiesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Or try something else")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView(.horizontal) {
                HStack(spacing: 10) {
                    ForEach(BreakActivityCategory.allCases, id: \.self) { category in
                        let categoryActivities = BreakActivity.all.filter { $0.category == category }
                        if let random = categoryActivities.randomElement(),
                           !activities.contains(where: { $0.id == random.id }) {
                            Button {
                                withAnimation(.snappy) {
                                    selectedActivity = random
                                    activityTimer = random.durationSeconds
                                    currentStep = 0
                                }
                            } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: category.iconName)
                                        .font(.body)
                                        .foregroundStyle(categoryColor(category))
                                    Text(category.rawValue)
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                                .frame(width: 80, height: 72)
                                .background(categoryColor(category).opacity(0.08))
                                .clipShape(.rect(cornerRadius: 12))
                            }
                        }
                    }
                }
            }
            .contentMargins(.horizontal, 0)
            .scrollIndicators(.hidden)
        }
    }

    private func activityDetailView(_ activity: BreakActivity) -> some View {
        ScrollView {
            VStack(spacing: 24) {
                if showCompletion {
                    completionView(activity)
                } else {
                    activeActivityView(activity)
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func activeActivityView(_ activity: BreakActivity) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .stroke(categoryColor(activity.category).opacity(0.15), lineWidth: 8)
                        .frame(width: 140, height: 140)

                    Circle()
                        .trim(from: 0, to: timerProgress(activity))
                        .stroke(
                            categoryColor(activity.category),
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .frame(width: 140, height: 140)
                        .rotationEffect(.degrees(-90))
                        .animation(.smooth, value: activityTimer)

                    VStack(spacing: 4) {
                        Image(systemName: activity.category.iconName)
                            .font(.title2)
                            .foregroundStyle(categoryColor(activity.category))
                            .symbolEffect(.breathe, isActive: isActivityRunning)

                        let mins = activityTimer / 60
                        let secs = activityTimer % 60
                        Text(String(format: "%d:%02d", mins, secs))
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .contentTransition(.numericText(countsDown: true))
                            .animation(.smooth, value: activityTimer)
                    }
                }
                .padding(.top, 8)

                Text(activity.title)
                    .font(.title3.weight(.bold))

                Text(activity.description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 0) {
                ForEach(Array(activity.steps.enumerated()), id: \.offset) { index, step in
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(index <= currentStep ? categoryColor(activity.category) : Color(.tertiarySystemFill))
                                .frame(width: 28, height: 28)

                            if index < currentStep {
                                Image(systemName: "checkmark")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(.white)
                            } else {
                                Text("\(index + 1)")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(index == currentStep ? .white : .secondary)
                            }
                        }

                        Text(step)
                            .font(.subheadline)
                            .foregroundStyle(index <= currentStep ? .primary : .secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.vertical, 4)
                    }
                    .padding(.vertical, 8)
                    .animation(.snappy, value: currentStep)

                    if index < activity.steps.count - 1 {
                        HStack(spacing: 14) {
                            Rectangle()
                                .fill(index < currentStep ? categoryColor(activity.category).opacity(0.3) : Color(.tertiarySystemFill))
                                .frame(width: 2, height: 16)
                                .padding(.leading, 13)
                            Spacer()
                        }
                    }
                }
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            HStack(spacing: 12) {
                Button {
                    withAnimation(.snappy) {
                        selectedActivity = nil
                        isActivityRunning = false
                    }
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(width: 52, height: 52)
                }
                .buttonStyle(.bordered)

                if isActivityRunning {
                    Button {
                        if currentStep < activity.steps.count - 1 {
                            withAnimation(.snappy) {
                                currentStep += 1
                            }
                        } else {
                            withAnimation(.snappy) {
                                showCompletion = true
                                isActivityRunning = false
                            }
                        }
                    } label: {
                        Label(
                            currentStep < activity.steps.count - 1 ? "Next Step" : "Complete",
                            systemImage: currentStep < activity.steps.count - 1 ? "arrow.right" : "checkmark"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .frame(height: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(categoryColor(activity.category))
                } else {
                    Button {
                        isActivityRunning = true
                    } label: {
                        Label("Start Activity", systemImage: "play.fill")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(categoryColor(activity.category))
                }
            }
        }
        .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in
            guard isActivityRunning, activityTimer > 0 else { return }
            activityTimer -= 1
            if activityTimer <= 0 {
                withAnimation(.snappy) {
                    showCompletion = true
                    isActivityRunning = false
                }
            }
        }
    }

    private func completionView(_ activity: BreakActivity) -> some View {
        VStack(spacing: 24) {
            Spacer()
                .frame(height: 40)

            Image(systemName: "sparkles")
                .font(.system(size: 52))
                .foregroundStyle(categoryColor(activity.category))
                .symbolEffect(.bounce, value: showCompletion)

            VStack(spacing: 8) {
                Text("Great Job!")
                    .font(.title.weight(.bold))

                Text("You completed \(activity.title)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text("Taking breaks makes you more productive")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
            }

            VStack(spacing: 12) {
                HStack(spacing: 24) {
                    VStack(spacing: 4) {
                        Image(systemName: activity.category.iconName)
                            .font(.title3)
                            .foregroundStyle(categoryColor(activity.category))
                        Text(activity.category.rawValue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Divider()
                        .frame(height: 32)

                    VStack(spacing: 4) {
                        Text(activity.durationLabel)
                            .font(.title3.weight(.semibold))
                        Text("Duration")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }

                    Divider()
                        .frame(height: 32)

                    VStack(spacing: 4) {
                        Text("\(activity.steps.count)")
                            .font(.title3.weight(.semibold))
                        Text("Steps")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .padding(20)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 16))

            Button {
                onDismiss()
            } label: {
                Label("Continue Studying", systemImage: "arrow.right")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
            }
            .buttonStyle(.borderedProminent)
            .tint(categoryColor(activity.category))
        }
    }

    private func timerProgress(_ activity: BreakActivity) -> Double {
        guard activity.durationSeconds > 0 else { return 0 }
        return 1.0 - (Double(activityTimer) / Double(activity.durationSeconds))
    }

    private func categoryColor(_ category: BreakActivityCategory) -> Color {
        switch category {
        case .stretching: return .purple
        case .breathing: return .cyan
        case .movement: return .green
        case .mindfulness: return .indigo
        }
    }
}
