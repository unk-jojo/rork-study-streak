import SwiftUI

struct AddAssignmentView: View {
    let viewModel: HomeworkViewModel
    let editingAssignment: Assignment?

    @Environment(\.dismiss) private var dismiss

    @State private var title: String = ""
    @State private var className: String = ""
    @State private var description: String = ""
    @State private var dueDate: Date = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var priority: Assignment.Priority = .medium
    @State private var type: Assignment.AssignmentType = .homework
    @State private var estimatedMinutes: Int = 30
    @State private var reminderEnabled: Bool = true
    @State private var reminderOffset: ReminderOffset = .twoHours
    @State private var subtasks: [Assignment.Subtask] = []
    @State private var newSubtaskTitle: String = ""
    @State private var showSmartSuggestions: Bool = false
    @FocusState private var subtaskFieldFocused: Bool
    @FocusState private var titleFocused: Bool

    init(viewModel: HomeworkViewModel, editingAssignment: Assignment? = nil) {
        self.viewModel = viewModel
        self.editingAssignment = editingAssignment
    }

    nonisolated enum ReminderOffset: String, CaseIterable, Sendable {
        case thirtyMin = "30 min before"
        case oneHour = "1 hour before"
        case twoHours = "2 hours before"
        case oneDay = "1 day before"

        var timeInterval: TimeInterval {
            switch self {
            case .thirtyMin: return -1800
            case .oneHour: return -3600
            case .twoHours: return -7200
            case .oneDay: return -86400
            }
        }
    }

    private let timeOptions = [10, 15, 20, 30, 45, 60, 90, 120, 180]

    private var smartTimeEstimate: Int {
        switch type {
        case .homework: return 30
        case .essay: return 90
        case .project: return 120
        case .quiz: return 45
        case .exam: return 60
        case .reading: return 30
        case .lab: return 60
        case .presentation: return 90
        case .worksheet: return 20
        case .other: return 30
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Assignment Title", text: $title)
                        .font(.body.weight(.medium))
                        .focused($titleFocused)

                    if viewModel.classNames.isEmpty {
                        TextField("Class Name", text: $className)
                    } else {
                        HStack {
                            TextField("Class Name", text: $className)
                            Menu {
                                ForEach(viewModel.classNames, id: \.self) { name in
                                    Button(name) { className = name }
                                }
                            } label: {
                                Image(systemName: "chevron.down.circle.fill")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Type & Priority") {
                    Picker("Type", selection: $type) {
                        ForEach(Assignment.AssignmentType.allCases, id: \.self) { t in
                            Label(t.rawValue, systemImage: t.iconName)
                                .tag(t)
                        }
                    }
                    .onChange(of: type) { _, newType in
                        if editingAssignment == nil {
                            let smart = smartTimeForType(newType)
                            if estimatedMinutes == smartTimeEstimate || timeOptions.contains(estimatedMinutes) {
                                withAnimation { estimatedMinutes = smart }
                            }
                        }
                    }

                    Picker("Priority", selection: $priority) {
                        ForEach(Assignment.Priority.allCases, id: \.self) { p in
                            HStack {
                                Image(systemName: p.iconName)
                                Text(p.rawValue)
                            }
                            .tag(p)
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Estimated Time")
                            Spacer()
                            Text(formatMinutes(estimatedMinutes))
                                .foregroundStyle(.secondary)
                                .contentTransition(.numericText())
                        }

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(timeOptions, id: \.self) { mins in
                                    Button {
                                        withAnimation(.spring(duration: 0.2)) {
                                            estimatedMinutes = mins
                                        }
                                    } label: {
                                        Text(formatMinutes(mins))
                                            .font(.caption.weight(.medium))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(estimatedMinutes == mins ? Color.orange : Color(.quaternarySystemFill))
                                            .foregroundStyle(estimatedMinutes == mins ? .white : .primary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .contentMargins(.horizontal, 0)
                    }
                }

                Section("Due Date") {
                    DatePicker("Due Date", selection: $dueDate, displayedComponents: [.date, .hourAndMinute])

                    HStack(spacing: 8) {
                        QuickDateButton(label: "Today", isSelected: Calendar.current.isDateInToday(dueDate)) {
                            dueDate = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: Date()) ?? Date()
                        }
                        QuickDateButton(label: "Tomorrow", isSelected: Calendar.current.isDateInTomorrow(dueDate)) {
                            let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
                            dueDate = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: tomorrow) ?? tomorrow
                        }
                        QuickDateButton(label: "Next Week", isSelected: false) {
                            let nextWeek = Calendar.current.date(byAdding: .weekOfYear, value: 1, to: Date()) ?? Date()
                            dueDate = Calendar.current.date(bySettingHour: 23, minute: 59, second: 0, of: nextWeek) ?? nextWeek
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                    if editingAssignment == nil {
                        let dayCount = viewModel.assignmentsForDate(dueDate).count
                        if dayCount > 0 {
                            HStack(spacing: 6) {
                                Image(systemName: "info.circle.fill")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                                Text("You already have \(dayCount) assignment\(dayCount == 1 ? "" : "s") due this day")
                                    .font(.caption)
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                }

                Section("Description") {
                    TextField("Notes (optional)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section {
                    ForEach(subtasks) { subtask in
                        HStack(spacing: 10) {
                            Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(subtask.isCompleted ? .green : Color(.tertiaryLabel))
                                .font(.body)

                            Text(subtask.title)
                                .font(.subheadline)
                                .strikethrough(subtask.isCompleted)
                                .foregroundStyle(subtask.isCompleted ? .secondary : .primary)

                            Spacer()

                            Button {
                                withAnimation {
                                    subtasks.removeAll { $0.id == subtask.id }
                                }
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.tertiary)
                                    .font(.caption)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onMove { from, to in
                        subtasks.move(fromOffsets: from, toOffset: to)
                    }

                    HStack(spacing: 10) {
                        Image(systemName: "plus.circle")
                            .foregroundStyle(.orange)

                        TextField("Add subtask", text: $newSubtaskTitle)
                            .font(.subheadline)
                            .focused($subtaskFieldFocused)
                            .onSubmit {
                                addSubtask()
                            }
                            .submitLabel(.done)

                        if !newSubtaskTitle.isEmpty {
                            Button {
                                addSubtask()
                            } label: {
                                Text("Add")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.orange)
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("Subtasks")
                        Spacer()
                        if !subtasks.isEmpty {
                            Text("\(subtasks.count)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.orange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(Color.orange.opacity(0.12))
                                .clipShape(Capsule())
                        }
                    }
                }

                Section("Reminder") {
                    Toggle("Reminder", isOn: $reminderEnabled)

                    if reminderEnabled {
                        Picker("Remind Me", selection: $reminderOffset) {
                            ForEach(ReminderOffset.allCases, id: \.self) { offset in
                                Text(offset.rawValue).tag(offset)
                            }
                        }
                    }
                }

                if editingAssignment != nil {
                    Section {
                        Button(role: .destructive) {
                            if let assignment = editingAssignment {
                                viewModel.deleteAssignment(assignment)
                            }
                            dismiss()
                        } label: {
                            HStack {
                                Spacer()
                                Label("Delete Assignment", systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .navigationTitle(editingAssignment != nil ? "Edit Assignment" : "New Assignment")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        saveAssignment()
                        dismiss()
                    }
                    .disabled(title.isEmpty || className.isEmpty)
                    .fontWeight(.semibold)
                }
            }
            .onAppear {
                if let assignment = editingAssignment {
                    title = assignment.title
                    className = assignment.className
                    description = assignment.description
                    dueDate = assignment.dueDate
                    priority = assignment.priority
                    type = assignment.type
                    estimatedMinutes = assignment.estimatedMinutes
                    reminderEnabled = assignment.reminderEnabled
                    subtasks = assignment.subtasks
                } else {
                    titleFocused = true
                }
            }
        }
    }

    private func smartTimeForType(_ assignmentType: Assignment.AssignmentType) -> Int {
        switch assignmentType {
        case .homework: return 30
        case .essay: return 90
        case .project: return 120
        case .quiz: return 45
        case .exam: return 60
        case .reading: return 30
        case .lab: return 60
        case .presentation: return 90
        case .worksheet: return 20
        case .other: return 30
        }
    }

    private func addSubtask() {
        let trimmed = newSubtaskTitle.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        withAnimation {
            subtasks.append(Assignment.Subtask(title: trimmed))
            newSubtaskTitle = ""
        }
        subtaskFieldFocused = true
    }

    private func formatMinutes(_ mins: Int) -> String {
        if mins < 60 { return "\(mins) min" }
        let h = mins / 60
        let m = mins % 60
        return m > 0 ? "\(h)h \(m)m" : "\(h) hour\(h > 1 ? "s" : "")"
    }

    private func saveAssignment() {
        let reminderDate = reminderEnabled ? dueDate.addingTimeInterval(reminderOffset.timeInterval) : nil

        if let existing = editingAssignment {
            var updated = existing
            updated.title = title
            updated.className = className
            updated.description = description
            updated.dueDate = dueDate
            updated.priority = priority
            updated.type = type
            updated.estimatedMinutes = estimatedMinutes
            updated.reminderEnabled = reminderEnabled
            updated.reminderDate = reminderDate
            updated.subtasks = subtasks
            viewModel.updateAssignment(updated)
        } else {
            let assignment = Assignment(
                title: title,
                className: className,
                description: description,
                dueDate: dueDate,
                priority: priority,
                reminderDate: reminderDate,
                reminderEnabled: reminderEnabled,
                type: type,
                estimatedMinutes: estimatedMinutes,
                subtasks: subtasks
            )
            viewModel.addAssignment(assignment)
        }
    }
}

private struct QuickDateButton: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.caption.weight(.medium))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(isSelected ? Color.orange.opacity(0.15) : Color(.quaternarySystemFill))
                .foregroundStyle(isSelected ? .orange : .secondary)
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
