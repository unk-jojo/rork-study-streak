import SwiftUI

struct AddExamView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: ClassScheduleViewModel
    let editingExam: Exam?

    @State private var title: String = ""
    @State private var subjectName: String = ""
    @State private var date: Date = Date().addingTimeInterval(86400 * 7)
    @State private var location: String = ""
    @State private var notes: String = ""
    @State private var reminderMinutesBefore: Int = 1440
    @State private var isReminderSet: Bool = true
    @State private var examType: ExamType = .test
    @State private var colorName: String = "blue"

    private let reminderOptions: [(label: String, value: Int)] = [
        ("30 minutes before", 30),
        ("1 hour before", 60),
        ("2 hours before", 120),
        ("1 day before", 1440),
        ("2 days before", 2880),
        ("1 week before", 10080)
    ]

    init(viewModel: ClassScheduleViewModel, editingExam: Exam? = nil) {
        self.viewModel = viewModel
        self.editingExam = editingExam
        if let e = editingExam {
            _title = State(initialValue: e.title)
            _subjectName = State(initialValue: e.subjectName)
            _date = State(initialValue: e.date)
            _location = State(initialValue: e.location)
            _notes = State(initialValue: e.notes)
            _reminderMinutesBefore = State(initialValue: e.reminderMinutesBefore)
            _isReminderSet = State(initialValue: e.isReminderSet)
            _examType = State(initialValue: e.examType)
            _colorName = State(initialValue: e.colorName)
        }
    }

    private var accent: Color { Color.fromName(colorName) }

    private var daysUntilExam: Int {
        let cal = Calendar.current
        let components = cal.dateComponents([.day], from: cal.startOfDay(for: Date()), to: cal.startOfDay(for: date))
        return max(components.day ?? 0, 0)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: examType.icon)
                            .font(.title2)
                            .foregroundStyle(.white)
                            .frame(width: 48, height: 48)
                            .background(accent.gradient)
                            .clipShape(.rect(cornerRadius: 12))

                        VStack(alignment: .leading, spacing: 4) {
                            Text(title.isEmpty ? "Exam Title" : title)
                                .font(.headline)
                                .foregroundStyle(title.isEmpty ? .tertiary : .primary)
                            HStack(spacing: 8) {
                                if !subjectName.isEmpty {
                                    Text(subjectName)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Text(daysUntilExam == 0 ? "Today" : "in \(daysUntilExam) day\(daysUntilExam == 1 ? "" : "s")")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(daysUntilExam <= 3 ? .orange : accent)
                            }
                        }
                        Spacer()
                    }
                    .listRowBackground(accent.opacity(0.06))
                }

                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "textformat")
                            .foregroundStyle(accent)
                            .frame(width: 24)
                        TextField("Exam Title", text: $title)
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "book.closed.fill")
                            .foregroundStyle(.purple)
                            .frame(width: 24)
                        TextField("Subject (optional)", text: $subjectName)
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "mappin")
                            .foregroundStyle(.orange)
                            .frame(width: 24)
                        TextField("Location (optional)", text: $location)
                    }
                } header: {
                    Text("Details")
                }

                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ExamType.allCases, id: \.rawValue) { type in
                                let isSelected = examType == type
                                Button {
                                    withAnimation(.snappy(duration: 0.2)) {
                                        examType = type
                                    }
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: type.icon)
                                            .font(.caption)
                                        Text(type.displayName)
                                            .font(.caption.weight(.medium))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 8)
                                    .background(isSelected ? accent.opacity(0.15) : Color(.tertiarySystemFill))
                                    .foregroundStyle(isSelected ? accent : .secondary)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                } header: {
                    Text("Type")
                }

                Section {
                    DatePicker("Exam Date", selection: $date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                } header: {
                    Text("Date & Time")
                }

                Section {
                    Toggle(isOn: $isReminderSet) {
                        HStack(spacing: 8) {
                            Image(systemName: "bell.fill")
                                .foregroundStyle(isReminderSet ? .orange : .secondary)
                                .frame(width: 24)
                            Text("Reminder")
                        }
                    }
                    .tint(accent)

                    if isReminderSet {
                        Picker("Remind Me", selection: $reminderMinutesBefore) {
                            ForEach(reminderOptions, id: \.value) { option in
                                Text(option.label).tag(option.value)
                            }
                        }
                    }
                } header: {
                    Text("Reminder")
                }

                Section {
                    TextField("Study notes or topics to review...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                } header: {
                    Text("Notes")
                }
            }
            .navigationTitle(editingExam != nil ? "Edit Exam" : "Add Exam")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editingExam != nil ? "Save" : "Add") {
                        save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(title.isEmpty)
                }
            }
        }
    }

    private func save() {
        let exam = Exam(
            id: editingExam?.id ?? UUID(),
            title: title,
            subjectName: subjectName,
            date: date,
            location: location,
            notes: notes,
            reminderMinutesBefore: reminderMinutesBefore,
            isReminderSet: isReminderSet,
            examType: examType,
            colorName: colorName
        )
        if editingExam != nil {
            viewModel.updateExam(exam)
        } else {
            viewModel.addExam(exam)
        }
    }
}
