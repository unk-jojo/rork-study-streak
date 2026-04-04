import SwiftUI

struct WeeklyStudyPlanView: View {
    @State private var viewModel = WeeklyStudyPlanViewModel()
    @State private var selectedDay: Weekday = Weekday.current()
    @State private var showAddEntry: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    weeklyOverviewCard
                    daySelector
                    dayScheduleSection
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Study Plan")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showAddEntry = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(.orange)
                    }
                }
            }
            .sheet(isPresented: $showAddEntry) {
                AddStudyPlanEntryView(viewModel: viewModel, preselectedDay: selectedDay)
                    .presentationDetents([.medium, .large])
                    .presentationContentInteraction(.scrolls)
            }
        }
    }

    private var weeklyOverviewCard: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Weekly Progress")
                        .font(.headline)
                    Text("\(Int(viewModel.completionRate * 100))% complete")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("\(viewModel.totalWeeklyMinutes)")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                    Text("min planned")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            HStack(spacing: 6) {
                ForEach(Weekday.allCases) { day in
                    let rate = viewModel.dayCompletionRate(day)
                    let count = viewModel.entriesFor(day).count
                    let isCurrent = day == Weekday.current()

                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .stroke(Color(.tertiarySystemFill), lineWidth: 3)
                                .frame(width: 32, height: 32)

                            if count > 0 {
                                Circle()
                                    .trim(from: 0, to: rate)
                                    .stroke(rate >= 1.0 ? Color.green : Color.orange, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                                    .frame(width: 32, height: 32)
                                    .rotationEffect(.degrees(-90))
                            }

                            if rate >= 1.0 && count > 0 {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(.green)
                            } else {
                                Text("\(count)")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(count > 0 ? .primary : .tertiary)
                            }
                        }

                        Text(day.shortName)
                            .font(.system(size: 10, weight: isCurrent ? .bold : .regular))
                            .foregroundStyle(isCurrent ? .orange : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(20)
        .background(.regularMaterial)
        .clipShape(.rect(cornerRadius: 20))
    }

    private var daySelector: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(Weekday.allCases) { day in
                    let isSelected = day == selectedDay
                    let isCurrent = day == Weekday.current()
                    let entryCount = viewModel.entriesFor(day).count

                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            selectedDay = day
                        }
                    } label: {
                        VStack(spacing: 6) {
                            Text(day.shortName)
                                .font(.system(size: 13, weight: isSelected ? .bold : .medium))

                            if entryCount > 0 {
                                HStack(spacing: 2) {
                                    ForEach(0..<min(entryCount, 3), id: \.self) { _ in
                                        Circle()
                                            .frame(width: 4, height: 4)
                                    }
                                }
                                .foregroundStyle(isSelected ? .white : .orange)
                            }
                        }
                        .foregroundStyle(isSelected ? .white : .primary)
                        .frame(width: 52, height: 56)
                        .background(
                            Group {
                                if isSelected {
                                    LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .topLeading, endPoint: .bottomTrailing)
                                } else if isCurrent {
                                    Color.orange.opacity(0.1)
                                } else {
                                    Color(.secondarySystemGroupedBackground)
                                }
                            }
                        )
                        .clipShape(.rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.selection, trigger: selectedDay)
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    private var dayScheduleSection: some View {
        let dayEntries = viewModel.entriesFor(selectedDay)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(selectedDay.name)
                    .font(.title3.bold())
                Spacer()
                if !dayEntries.isEmpty {
                    let completed = dayEntries.filter(\.isCompleted).count
                    Text("\(completed)/\(dayEntries.count)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            if dayEntries.isEmpty {
                emptyDayView
            } else {
                ForEach(dayEntries) { entry in
                    StudyPlanEntryRow(
                        entry: entry,
                        subject: viewModel.subject(for: entry),
                        onToggle: { viewModel.toggleCompletion(for: entry) },
                        onDelete: { viewModel.deleteEntry(entry) }
                    )
                }
            }
        }
    }

    private var emptyDayView: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)

            Text("No study sessions planned")
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Button {
                showAddEntry = true
            } label: {
                Label("Add Session", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        LinearGradient(colors: [.orange, .red.opacity(0.8)], startPoint: .leading, endPoint: .trailing)
                    )
                    .clipShape(Capsule())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

private struct StudyPlanEntryRow: View {
    let entry: StudyPlanEntry
    let subject: Subject?
    let onToggle: () -> Void
    let onDelete: () -> Void

    private var accentColor: Color {
        guard let subject else { return .gray }
        return Color.fromName(subject.colorName)
    }

    var body: some View {
        HStack(spacing: 14) {
            Button {
                withAnimation(.spring(duration: 0.3)) {
                    onToggle()
                }
            } label: {
                Image(systemName: entry.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(entry.isCompleted ? .green : Color(.tertiaryLabel))
            }
            .buttonStyle(.plain)

            if let subject {
                Image(systemName: subject.iconName)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accentColor)
                    .frame(width: 36, height: 36)
                    .background(accentColor.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 10))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(subject?.name ?? "Unknown Subject")
                    .font(.subheadline.bold())
                    .strikethrough(entry.isCompleted, color: .secondary)
                    .foregroundStyle(entry.isCompleted ? .secondary : .primary)

                HStack(spacing: 8) {
                    Label(entry.startTime.formatted(date: .omitted, time: .shortened), systemImage: "clock")
                    Label("\(entry.durationMinutes) min", systemImage: "hourglass")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                if !entry.notes.isEmpty {
                    Text(entry.notes)
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Button(role: .destructive) {
                withAnimation(.spring(duration: 0.3)) {
                    onDelete()
                }
            } label: {
                Image(systemName: "trash")
                    .font(.caption)
                    .foregroundStyle(.red.opacity(0.6))
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .opacity(entry.isCompleted ? 0.8 : 1.0)
    }
}
