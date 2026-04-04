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

    var body: some View {
        NavigationStack {
            Form {
                Section("Class Details") {
                    TextField("Class Name", text: $name)
                    TextField("Location (optional)", text: $location)
                    TextField("Teacher (optional)", text: $teacher)
                }

                Section("Schedule") {
                    dayPicker
                    DatePicker("Start Time", selection: $startTime, displayedComponents: .hourAndMinute)
                    DatePicker("End Time", selection: $endTime, displayedComponents: .hourAndMinute)
                }

                Section("Color") {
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
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }

                Section("Icon") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 12) {
                        ForEach(icons, id: \.self) { icon in
                            Button {
                                iconName = icon
                            } label: {
                                Image(systemName: icon)
                                    .font(.body)
                                    .foregroundStyle(iconName == icon ? .white : Color.fromName(colorName))
                                    .frame(width: 36, height: 36)
                                    .background(iconName == icon ? Color.fromName(colorName) : Color.fromName(colorName).opacity(0.12))
                                    .clipShape(.rect(cornerRadius: 8))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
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
                    .disabled(name.isEmpty || selectedDays.isEmpty)
                }
            }
        }
    }

    private var dayPicker: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.allCases) { day in
                Button {
                    if selectedDays.contains(day) {
                        selectedDays.remove(day)
                    } else {
                        selectedDays.insert(day)
                    }
                } label: {
                    Text(day.initial)
                        .font(.caption.weight(.bold))
                        .frame(width: 34, height: 34)
                        .background(selectedDays.contains(day) ? Color.fromName(colorName) : Color(.tertiarySystemFill))
                        .foregroundStyle(selectedDays.contains(day) ? .white : .primary)
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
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
