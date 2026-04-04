import SwiftUI

struct SessionHistoryView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var selectedFilter: HistoryFilter = .all
    @Environment(\.dismiss) private var dismiss

    enum HistoryFilter: String, CaseIterable {
        case all = "All"
        case today = "Today"
        case week = "This Week"
        case month = "This Month"
    }

    private var filteredSessions: [StudySession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let sorted = viewModel.sessions.sorted { $0.date > $1.date }

        switch selectedFilter {
        case .all:
            return sorted
        case .today:
            return sorted.filter { calendar.isDateInToday($0.date) }
        case .week:
            let weekAgo = calendar.date(byAdding: .day, value: -7, to: today) ?? today
            return sorted.filter { $0.date >= weekAgo }
        case .month:
            let monthAgo = calendar.date(byAdding: .day, value: -30, to: today) ?? today
            return sorted.filter { $0.date >= monthAgo }
        }
    }

    private var groupedSessions: [(key: String, sessions: [StudySession])] {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"
        let calendar = Calendar.current

        let grouped = Dictionary(grouping: filteredSessions) { session -> String in
            if calendar.isDateInToday(session.date) {
                return "Today"
            } else if calendar.isDateInYesterday(session.date) {
                return "Yesterday"
            }
            return formatter.string(from: session.date)
        }

        let sortedKeys = grouped.keys.sorted { key1, key2 in
            let date1 = grouped[key1]?.first?.date ?? Date.distantPast
            let date2 = grouped[key2]?.first?.date ?? Date.distantPast
            return date1 > date2
        }

        return sortedKeys.map { key in
            (key: key, sessions: grouped[key]?.sorted { $0.date > $1.date } ?? [])
        }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                filterPicker
                    .padding(.horizontal)
                    .padding(.top, 12)
                    .padding(.bottom, 8)

                summaryBar
                    .padding(.horizontal)
                    .padding(.bottom, 12)

                if filteredSessions.isEmpty {
                    Spacer()
                    emptyState
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 16, pinnedViews: .sectionHeaders) {
                            ForEach(groupedSessions, id: \.key) { group in
                                Section {
                                    VStack(spacing: 0) {
                                        ForEach(Array(group.sessions.enumerated()), id: \.element.id) { index, session in
                                            if index > 0 {
                                                Divider().padding(.leading, 56)
                                            }
                                            HistorySessionRow(session: session, viewModel: viewModel)
                                        }
                                    }
                                    .background(Color(.secondarySystemGroupedBackground))
                                    .clipShape(.rect(cornerRadius: 14))
                                    .padding(.horizontal)
                                } header: {
                                    HStack {
                                        Text(group.key)
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.secondary)

                                        Spacer()

                                        let dayTotal = group.sessions.reduce(0.0) { $0 + $1.durationMinutes }
                                        Text(String(format: "%.0f min", dayTotal))
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(.orange)
                                    }
                                    .padding(.horizontal)
                                    .padding(.vertical, 6)
                                    .background(Color(.systemGroupedBackground))
                                }
                            }
                        }
                        .padding(.bottom, 32)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Session History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var filterPicker: some View {
        HStack(spacing: 0) {
            ForEach(HistoryFilter.allCases, id: \.self) { filter in
                Button {
                    withAnimation(.snappy(duration: 0.3)) {
                        selectedFilter = filter
                    }
                } label: {
                    Text(filter.rawValue)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(selectedFilter == filter ? .white : .secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(selectedFilter == filter ? Color.orange : Color.clear)
                        .clipShape(Capsule())
                }
            }
        }
        .padding(3)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(Capsule())
    }

    private var summaryBar: some View {
        let totalMinutes = filteredSessions.reduce(0.0) { $0 + $1.durationMinutes }
        let sessionCount = filteredSessions.count
        let subjectCount = Set(filteredSessions.map { $0.subjectId }).count

        return HStack(spacing: 0) {
            SummaryItem(value: "\(sessionCount)", label: "Sessions", color: .blue)
            SummaryItem(value: formatMinutes(totalMinutes), label: "Total", color: .orange)
            SummaryItem(value: "\(subjectCount)", label: "Subjects", color: .purple)
        }
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "clock.badge.questionmark")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)
            Text("No sessions found")
                .font(.headline)
            Text("Complete a study session to see it here")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func formatMinutes(_ minutes: Double) -> String {
        if minutes >= 60 {
            return String(format: "%.1fh", minutes / 60.0)
        }
        return String(format: "%.0fm", minutes)
    }
}

private struct SummaryItem: View {
    let value: String
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private struct HistorySessionRow: View {
    let session: StudySession
    let viewModel: StudyViewModel

    var body: some View {
        HStack(spacing: 12) {
            if let subject = viewModel.subject(for: session.subjectId) {
                Image(systemName: subject.iconName)
                    .font(.caption)
                    .foregroundStyle(Color.fromName(subject.colorName))
                    .frame(width: 34, height: 34)
                    .background(Color.fromName(subject.colorName).opacity(0.12))
                    .clipShape(.rect(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 3) {
                    Text(subject.name)
                        .font(.subheadline.weight(.medium))
                    Text(session.date, format: .dateTime.hour().minute())
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            } else {
                Image(systemName: "book.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 34, height: 34)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(.rect(cornerRadius: 9))

                VStack(alignment: .leading, spacing: 3) {
                    Text("Unknown Subject")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text(session.date, format: .dateTime.hour().minute())
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            Text("\(Int(session.durationMinutes))m")
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(.orange)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
