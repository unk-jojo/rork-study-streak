import SwiftUI

struct AddStudyPlanEntryView: View {
    @Bindable var viewModel: WeeklyStudyPlanViewModel
    let preselectedDay: Weekday
    @Environment(\.dismiss) private var dismiss

    @State private var selectedDay: Weekday
    @State private var selectedSubjectId: UUID?
    @State private var startTime: Date = {
        let cal = Calendar.current
        var comps = cal.dateComponents([.year, .month, .day], from: Date())
        comps.hour = 16
        comps.minute = 0
        return cal.date(from: comps) ?? Date()
    }()
    @State private var durationMinutes: Int = 60
    @State private var notes: String = ""

    private let durationOptions = [15, 30, 45, 60, 90, 120]

    init(viewModel: WeeklyStudyPlanViewModel, preselectedDay: Weekday) {
        self.viewModel = viewModel
        self.preselectedDay = preselectedDay
        _selectedDay = State(initialValue: preselectedDay)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Day") {
                    Picker("Weekday", selection: $selectedDay) {
                        ForEach(Weekday.allCases) { day in
                            Text(day.name).tag(day)
                        }
                    }
                }

                Section("Subject") {
                    if viewModel.subjects.isEmpty {
                        Label("Add subjects in the Subjects tab first", systemImage: "exclamationmark.triangle")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(viewModel.subjects) { subject in
                            Button {
                                selectedSubjectId = subject.id
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: subject.iconName)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.fromName(subject.colorName))
                                        .frame(width: 32, height: 32)
                                        .background(Color.fromName(subject.colorName).opacity(0.12))
                                        .clipShape(.rect(cornerRadius: 8))

                                    Text(subject.name)
                                        .foregroundStyle(.primary)

                                    Spacer()

                                    if selectedSubjectId == subject.id {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.orange)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                Section("Time") {
                    DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Duration")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                        HStack(spacing: 8) {
                            ForEach(durationOptions, id: \.self) { mins in
                                Button {
                                    durationMinutes = mins
                                } label: {
                                    Text("\(mins)m")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundStyle(durationMinutes == mins ? .white : .primary)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 8)
                                        .background(durationMinutes == mins ? Color.orange : Color(.tertiarySystemFill))
                                        .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                Section("Notes (optional)") {
                    TextField("e.g. Chapter 5 review", text: $notes)
                }
            }
            .navigationTitle("Add Session")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        guard let subjectId = selectedSubjectId else { return }
                        let entry = StudyPlanEntry(
                            weekday: selectedDay,
                            subjectId: subjectId,
                            startTime: startTime,
                            durationMinutes: durationMinutes,
                            notes: notes
                        )
                        viewModel.addEntry(entry)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedSubjectId == nil)
                }
            }
        }
    }
}
