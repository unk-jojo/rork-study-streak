import SwiftUI

struct ClassScheduleView: View {
    @State private var viewModel = ClassScheduleViewModel()
    @State private var showAddClass: Bool = false
    @State private var showAddExam: Bool = false
    @State private var editingClass: ClassPeriod?
    @State private var editingExam: Exam?
    @State private var selectedSegment: Int = 0
    @State private var showImportSheet: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    segmentControl
                    if selectedSegment == 0 {
                        scheduleContent
                    } else {
                        examsContent
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Schedule")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            showImportSheet = true
                        } label: {
                            Label("Import from Classroom", systemImage: "square.and.arrow.down")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.body)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        if selectedSegment == 0 {
                            showAddClass = true
                        } else {
                            showAddExam = true
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddClass) {
                AddClassPeriodView(viewModel: viewModel)
            }
            .sheet(isPresented: $showAddExam) {
                AddExamView(viewModel: viewModel)
            }
            .sheet(item: $editingClass) { classPeriod in
                AddClassPeriodView(viewModel: viewModel, editingClass: classPeriod)
            }
            .sheet(item: $editingExam) { exam in
                AddExamView(viewModel: viewModel, editingExam: exam)
            }
            .sheet(isPresented: $showImportSheet) {
                ImportToScheduleView(scheduleViewModel: viewModel)
            }
            .onAppear {
                viewModel.requestNotificationPermission()
            }
        }
    }

    private var segmentControl: some View {
        HStack(spacing: 0) {
            segmentButton(title: "Classes", icon: "clock.fill", index: 0)
            segmentButton(title: "Exams", icon: "doc.text.fill", index: 1)
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 12))
    }

    private func segmentButton(title: String, icon: String, index: Int) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectedSegment = index
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(selectedSegment == index ? Color(.secondarySystemGroupedBackground) : .clear)
            .clipShape(.rect(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .padding(2)
    }

    private var scheduleContent: some View {
        VStack(spacing: 20) {
            daySelector
            if viewModel.classesForSelectedDay.isEmpty {
                emptyScheduleState
            } else {
                todayTimeline
                studySuggestionsSection
            }
        }
    }

    private var daySelector: some View {
        HStack(spacing: 6) {
            ForEach(Weekday.allCases) { day in
                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.selectedDay = day
                    }
                } label: {
                    VStack(spacing: 4) {
                        Text(day.initial)
                            .font(.caption2.weight(.bold))
                        Circle()
                            .fill(viewModel.selectedDay == day ? Color.accentColor : .clear)
                            .frame(width: 5, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        viewModel.selectedDay == day
                            ? Color.accentColor.opacity(0.12)
                            : Color(.tertiarySystemFill)
                    )
                    .clipShape(.rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var emptyScheduleState: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.plus")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
                .symbolEffect(.pulse)
            Text("No classes on \(viewModel.selectedDay.shortName)")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Tap + to add your class schedule")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
            Button {
                showAddClass = true
            } label: {
                Text("Add Class")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var todayTimeline: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Today's Classes")
                    .font(.title3.bold())
                Spacer()
                Text("\(viewModel.classesForSelectedDay.count) classes")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color(.tertiarySystemFill))
                    .clipShape(Capsule())
            }

            ForEach(viewModel.classesForSelectedDay) { classPeriod in
                classCard(classPeriod)
                    .contextMenu {
                        Button {
                            editingClass = classPeriod
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            viewModel.deleteClass(classPeriod)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
    }

    private func classCard(_ classPeriod: ClassPeriod) -> some View {
        let accent = Color.fromName(classPeriod.colorName)
        return HStack(spacing: 0) {
            RoundedRectangle(cornerRadius: 2)
                .fill(accent)
                .frame(width: 4)
                .padding(.vertical, 8)

            HStack(spacing: 14) {
                VStack(spacing: 2) {
                    Text(classPeriod.startTimeString)
                        .font(.caption.weight(.semibold))
                    Text(classPeriod.endTimeString)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(width: 64)

                VStack(alignment: .leading, spacing: 4) {
                    Text(classPeriod.name)
                        .font(.subheadline.weight(.semibold))
                    HStack(spacing: 12) {
                        if !classPeriod.location.isEmpty {
                            Label(classPeriod.location, systemImage: "mappin")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if !classPeriod.teacher.isEmpty {
                            Label(classPeriod.teacher, systemImage: "person")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                Image(systemName: classPeriod.iconName)
                    .font(.body)
                    .foregroundStyle(accent)
                    .frame(width: 36, height: 36)
                    .background(accent.opacity(0.12))
                    .clipShape(.rect(cornerRadius: 10))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var studySuggestionsSection: some View {
        let slots = viewModel.todayStudySlots
        return Group {
            if !slots.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .foregroundStyle(.yellow)
                        Text("Study Windows")
                            .font(.title3.bold())
                        Spacer()
                        Text("\(viewModel.totalFreeMinutesToday) min free")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.green.opacity(0.12))
                            .clipShape(Capsule())
                    }

                    ForEach(slots) { slot in
                        studySlotCard(slot)
                    }
                }
            }
        }
    }

    private func studySlotCard(_ slot: StudyTimeSlot) -> some View {
        let accent = Color.fromName(slot.qualityColor)
        return HStack(spacing: 14) {
            Image(systemName: slot.qualityIcon)
                .font(.title3)
                .foregroundStyle(accent)
                .frame(width: 44, height: 44)
                .background(accent.opacity(0.12))
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(slot.qualityLabel)
                        .font(.subheadline.weight(.semibold))
                    Text("• \(slot.durationMinutes) min")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(slot.timeRangeString)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let after = slot.afterClass, let before = slot.beforeClass {
                    Text("Between \(after) & \(before)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                } else if let before = slot.beforeClass {
                    Text("Before \(before)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                } else if let after = slot.afterClass {
                    Text("After \(after)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var examsContent: some View {
        VStack(spacing: 20) {
            if let nextExam = viewModel.nextExam {
                nextExamCard(nextExam)
            }

            if viewModel.upcomingExams.isEmpty && viewModel.pastExams.isEmpty {
                emptyExamsState
            } else {
                if !viewModel.upcomingExams.isEmpty {
                    upcomingExamsSection
                }
                if !viewModel.pastExams.isEmpty {
                    pastExamsSection
                }
            }
        }
    }

    private func nextExamCard(_ exam: Exam) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("Next Exam")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.orange)
                Spacer()
                Text(exam.daysUntil == 0 ? "Today!" : exam.daysUntil == 1 ? "Tomorrow" : "In \(exam.daysUntil) days")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(exam.daysUntil <= 1 ? Color.red : Color.orange)
                    .clipShape(Capsule())
            }

            Text(exam.title)
                .font(.headline)

            HStack(spacing: 16) {
                if !exam.subjectName.isEmpty {
                    Label(exam.subjectName, systemImage: "book.fill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Label(exam.date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if !exam.location.isEmpty {
                Label(exam.location, systemImage: "mappin")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color.orange.opacity(0.1), Color.red.opacity(0.05)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private var emptyExamsState: some View {
        VStack(spacing: 16) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("No Exams Scheduled")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Add exams to get reminders and study suggestions")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
            Button {
                showAddExam = true
            } label: {
                Text("Add Exam")
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(.blue)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private var upcomingExamsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Upcoming")
                .font(.title3.bold())

            ForEach(viewModel.upcomingExams) { exam in
                examRow(exam)
                    .contextMenu {
                        Button {
                            editingExam = exam
                        } label: {
                            Label("Edit", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            viewModel.deleteExam(exam)
                        } label: {
                            Label("Delete", systemImage: "trash")
                        }
                    }
            }
        }
    }

    private var pastExamsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Past")
                .font(.title3.bold())
                .foregroundStyle(.secondary)

            ForEach(viewModel.pastExams.prefix(5)) { exam in
                examRow(exam, isPast: true)
            }
        }
    }

    private func examRow(_ exam: Exam, isPast: Bool = false) -> some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(exam.date.formatted(.dateTime.day()))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(isPast ? .secondary : .primary)
                Text(exam.date.formatted(.dateTime.month(.abbreviated)))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 48)

            VStack(alignment: .leading, spacing: 4) {
                Text(exam.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isPast ? .secondary : .primary)
                HStack(spacing: 8) {
                    if !exam.subjectName.isEmpty {
                        Text(exam.subjectName)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    if exam.isReminderSet && !isPast {
                        Image(systemName: "bell.fill")
                            .font(.caption2)
                            .foregroundStyle(.orange)
                    }
                }
            }

            Spacer()

            if !isPast {
                Text(exam.daysUntil == 0 ? "Today" : "\(exam.daysUntil)d")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(exam.daysUntil <= 3 ? .red : .secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .opacity(isPast ? 0.7 : 1)
    }
}
