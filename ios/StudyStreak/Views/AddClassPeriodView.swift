import SwiftUI

struct AddClassPeriodView: View {
    @Environment(\.dismiss) private var dismiss
    let viewModel: ClassScheduleViewModel
    let editingClass: ClassPeriod?

    @State private var name: String = ""
    @State private var location: String = ""
    @State private var teacher: String = ""
    @State private var colorName: String = "blue"
    @State private var iconName: String = "book.fill"
    @State private var selectedDays: Set<Weekday> = []
    @State private var startTime: Date = Calendar.current.date(bySettingHour: 9, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var endTime: Date = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()

    private let colors = Subject.availableColors
    private let icons = [
        "book.fill", "function", "atom", "globe.americas.fill", "paintpalette.fill",
        "music.note", "laptopcomputer", "heart.fill", "leaf.fill", "flask.fill",
        "theatermasks.fill", "figure.run", "pencil.and.ruler.fill", "chart.bar.fill",
        "building.columns.fill", "brain.head.profile.fill"
    ]

    private let quickSchedules: [(label: String, days: Set<Weekday>)] = [
        ("MWF", [.monday, .wednesday, .friday]),
        ("T/Th", [.tuesday, .thursday]),
        ("Weekdays", [.monday, .tuesday, .wednesday, .thursday, .friday]),
        ("Daily", Set(Weekday.allCases))
    ]

    init(viewModel: ClassScheduleViewModel, editingClass: ClassPeriod? = nil) {
        self.viewModel = viewModel
        self.editingClass = editingClass
        if let c = editingClass {
            _name = State(initialValue: c.name)
            _location = State(initialValue: c.location)
            _teacher = State(initialValue: c.teacher)
            _colorName = State(initialValue: c.colorName)
            _iconName = State(initialValue: c.iconName)
            _selectedDays = State(initialValue: Set(c.days))
            _startTime = State(initialValue: c.startTime)
            _endTime = State(initialValue: c.endTime)
        }
    }

    private var accent: Color { Color.fromName(colorName) }

    var body: some View {
        NavigationStack {
            Form {
                previewSection

                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "textformat")
                            .foregroundStyle(accent)
                            .frame(width: 24)
                        TextField("Class Name", text: $name)
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "mappin")
                            .foregroundStyle(.orange)
                            .frame(width: 24)
                        TextField("Location (optional)", text: $location)
                    }
                    HStack(spacing: 12) {
                        Image(systemName: "person.fill")
                            .foregroundStyle(.purple)
                            .frame(width: 24)
                        TextField("Teacher (optional)", text: $teacher)
                    }
                } header: {
                    Text("Details")
                }

                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickSchedules, id: \.label) { schedule in
                                    let isActive = selectedDays == schedule.days
                                    Button {
                                        withAnimation(.snappy(duration: 0.2)) {
                                            selectedDays = schedule.days
                                        }
                                    } label: {
                                        Text(schedule.label)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(isActive ? accent.opacity(0.15) : Color(.tertiarySystemFill))
                                            .foregroundStyle(isActive ? accent : .secondary)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))

                        dayPicker
                    }
                    .padding(.vertical, 4)

                    DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)

                    if endTime > startTime {
                        HStack {
                            Image(systemName: "timer")
                                .foregroundStyle(.secondary)
                            Text("Duration")
                                .foregroundStyle(.secondary)
                            Spacer()
                            let mins = Int(endTime.timeIntervalSince(startTime) / 60)
                            Text(mins >= 60 ? "\(mins / 60)h \(mins % 60)m" : "\(mins) min")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(accent)
                        }
                    }
                } header: {
                    Text("Schedule")
                }

                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(colors, id: \.self) { color in
                                Button {
                                    colorName = color
                                } label: {
                                    Circle()
                                        .fill(Color.fromName(color))
                                        .frame(width: 32, height: 32)
                                        .overlay {
                                            if colorName == color {
                                                Image(systemName: "checkmark")
                                                    .font(.caption.weight(.bold))
                                                    .foregroundStyle(.white)
                                            }
                                        }
                                        .scaleEffect(colorName == color ? 1.15 : 1)
                                        .animation(.spring(duration: 0.2), value: colorName)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                } header: {
                    Text("Color")
                }

                Section {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                iconName = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.body)
                                    .foregroundStyle(iconName == icon ? .white : accent)
                                    .frame(width: 36, height: 36)
                                    .background(iconName == icon ? accent : accent.opacity(0.12))
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("Icon")
                }
            }
            .navigationTitle(editingClass != nil ? "Edit Class" : "Add Class")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(editingClass != nil ? "Save" : "Add") {
                        save()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(name.isEmpty || selectedDays.isEmpty)
                }
            }
        }
    }

    private var previewSection: some View {
        Section {
            HStack(spacing: 14) {
                Image(systemName: iconName)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(accent.gradient)
                    .clipShape(.rect(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 4) {
                    Text(name.isEmpty ? "Class Name" : name)
                        .font(.headline)
                        .foregroundStyle(name.isEmpty ? .tertiary : .primary)
                    HStack(spacing: 8) {
                        if !location.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "mappin")
                                    .font(.system(size: 9))
                                Text(location)
                                    .font(.caption)
                            }
                            .foregroundStyle(.secondary)
                        }
                        if !teacher.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "person")
                                    .font(.system(size: 9))
                                Text(teacher)
                                    .font(.caption)
                            }
                            .foregroundStyle(.secondary)
                        }
                        if location.isEmpty && teacher.isEmpty {
                            Text("Preview")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
                Spacer()
            }
            .listRowBackground(accent.opacity(0.06))
        }
    }

    private var dayPicker: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.allCases) { day in
                Button {
                    withAnimation(.snappy(duration: 0.15)) {
                        if selectedDays.contains(day) {
                            selectedDays.remove(day)
                        } else {
                            selectedDays.insert(day)
                        }
                    }
                } label: {
                    Text(day.initial)
                        .font(.caption.weight(.bold))
                        .frame(width: 34, height: 34)
                        .background(selectedDays.contains(day) ? accent : Color(.tertiarySystemFill))
                        .foregroundStyle(selectedDays.contains(day) ? .white : .primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: selectedDays.contains(day))
            }
        }
    }

    private func save() {
        let classPeriod = ClassPeriod(
            id: editingClass?.id ?? UUID(),
            name: name,
            location: location,
            teacher: teacher,
            colorName: colorName,
            iconName: iconName,
            days: Array(selectedDays).sorted(),
            startTime: startTime,
            endTime: endTime
        )
        if editingClass != nil {
            viewModel.updateClass(classPeriod)
        } else {
            viewModel.addClass(classPeriod)
        }
    }
}
