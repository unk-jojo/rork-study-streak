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
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Exam Details") {
                    TextField("Exam Title", text: $title)
                    TextField("Subject (optional)", text: $subjectName)
                    TextField("Location (optional)", text: $location)
                }

                Section("Date & Time") {
                    DatePicker("Exam Date", selection: $date, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                }

                Section("Reminder") {
                    Toggle("Send Reminder", isOn: $isReminderSet)
                    if isReminderSet {
                        Picker("Remind Me", selection: $reminderMinutesBefore) {
                            ForEach(reminderOptions, id: \.value) { option in
                                Text(option.label).tag(option.value)
                            }
                        }
                    }
                }

                Section("Notes") {
                    TextField("Study notes or topics to review...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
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
            isReminderSet: isReminderSet
        )
        if editingExam != nil {
            viewModel.updateExam(exam)
        } else {
            viewModel.addExam(exam)
        }
    }
}
