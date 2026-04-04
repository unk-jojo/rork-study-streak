import SwiftUI

struct CalendarView: View {
    @Bindable var viewModel: StudyViewModel
    @State private var selectedDate: Date = Date()
    @State private var displayedMonth: Date = Date()

    private let calendar = Calendar.current
    private let daysOfWeek = ["Su", "Mo", "Tu", "We", "Th", "Fr", "Sa"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    monthNavigator
                    calendarGrid
                    selectedDateDetail
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Calendar")
        }
    }

    private var monthNavigator: some View {
        HStack {
            Button {
                withAnimation(.snappy) {
                    displayedMonth = calendar.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.headline)
            }

            Spacer()

            Text(monthYearString(displayedMonth))
                .font(.title3.bold())

            Spacer()

            Button {
                withAnimation(.snappy) {
                    displayedMonth = calendar.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.headline)
            }
        }
        .padding(.horizontal, 4)
    }

    private var calendarGrid: some View {
        let days = daysInMonth()

        return VStack(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(daysOfWeek, id: \.self) { day in
                    Text(day)
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 4)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(days, id: \.self) { date in
                    if let date = date {
                        DayCell(
                            date: date,
                            isToday: calendar.isDateInToday(date),
                            isSelected: calendar.isDate(date, inSameDayAs: selectedDate),
                            hasStudied: viewModel.hasStudied(on: date),
                            minutes: viewModel.minutesForDate(date)
                        )
                        .onTapGesture { selectedDate = date }
                    } else {
                        Color.clear
                            .frame(height: 44)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private var selectedDateDetail: some View {
        let sessions = viewModel.sessionsForDate(selectedDate)
        let totalMin = viewModel.minutesForDate(selectedDate)

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(dateString(selectedDate))
                    .font(.headline)
                Spacer()
                if totalMin > 0 {
                    Text(String(format: "%.0f min total", totalMin))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            if sessions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "moon.zzz.fill")
                        .font(.title)
                        .foregroundStyle(.secondary)
                    Text("No study sessions")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                ForEach(sessions) { session in
                    let subject = viewModel.subject(for: session.subjectId)
                    HStack(spacing: 12) {
                        Image(systemName: subject?.iconName ?? "book.fill")
                            .font(.callout)
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.fromName(subject?.colorName ?? "blue"))
                            .clipShape(.rect(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(subject?.name ?? "Unknown")
                                .font(.subheadline.bold())
                            Text(String(format: "%.0f minutes", session.durationMinutes))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Text(session.date, format: .dateTime.hour().minute())
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(10)
                    .background(Color(.tertiarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 12))
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 20))
    }

    private func daysInMonth() -> [Date?] {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: displayedMonth))!
        let range = calendar.range(of: .day, in: .month, for: startOfMonth)!
        let weekdayOfFirst = calendar.component(.weekday, from: startOfMonth) - 1

        var days: [Date?] = Array(repeating: nil, count: weekdayOfFirst)
        for day in range {
            if let date = calendar.date(byAdding: .day, value: day - 1, to: startOfMonth) {
                days.append(date)
            }
        }
        return days
    }

    private func monthYearString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        return formatter.string(from: date)
    }

    private func dateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        return formatter.string(from: date)
    }
}

private struct DayCell: View {
    let date: Date
    let isToday: Bool
    let isSelected: Bool
    let hasStudied: Bool
    let minutes: Double

    var body: some View {
        let day = Calendar.current.component(.day, from: date)

        VStack(spacing: 2) {
            Text("\(day)")
                .font(.subheadline)
                .fontWeight(isToday ? .bold : .regular)
                .foregroundStyle(foregroundColor)

            Circle()
                .fill(hasStudied ? .orange : .clear)
                .frame(width: 6, height: 6)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 44)
        .background(backgroundColor)
        .clipShape(.rect(cornerRadius: 10))
    }

    private var foregroundColor: Color {
        if isSelected { return .white }
        if isToday { return .orange }
        return .primary
    }

    private var backgroundColor: Color {
        if isSelected { return .orange }
        return .clear
    }
}
