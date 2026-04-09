import SwiftUI
import Combine

struct ClassScheduleView: View {
    @State private var viewModel = ClassScheduleViewModel()
    @State private var showAddClass: Bool = false
    @State private var showAddExam: Bool = false
    @State private var editingClass: ClassPeriod?
    @State private var editingExam: Exam?
    @State private var selectedSegment: Int = 0
    @State private var showImportSheet: Bool = false
    @State private var currentTime: Date = Date()

    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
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
            .onReceive(timer) { time in
                currentTime = time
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

    // MARK: - Schedule Content

    private var scheduleContent: some View {
        VStack(spacing: 20) {
            weekStrip
            if viewModel.classesForSelectedDay.isEmpty {
                emptyScheduleState
            } else {
                daySummaryBar
                timelineView
                studySuggestionsSection
            }
        }
    }

    private var weekStrip: some View {
        let calendar = Calendar.current
        let today = Date()
        let todayWeekday = Weekday.current()

        return HStack(spacing: 4) {
            ForEach(Weekday.allCases) { day in
                let isToday = day == todayWeekday
                let isSelected = viewModel.selectedDay == day
                let hasClasses = !viewModel.classes.filter({ $0.days.contains(day) }).isEmpty

                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.selectedDay = day
                    }
                } label: {
                    VStack(spacing: 6) {
                        Text(day.initial)
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(isSelected ? .white : .secondary)

                        Text(dayNumberFor(day: day, referenceDate: today, calendar: calendar))
                            .font(.subheadline.weight(isSelected ? .bold : .semibold))
                            .foregroundStyle(isSelected ? .white : isToday ? .accentColor : .primary)

                        if hasClasses && !isSelected {
                            Circle()
                                .fill(Color.accentColor.opacity(0.5))
                                .frame(width: 4, height: 4)
                        } else {
                            Circle()
                                .fill(.clear)
                                .frame(width: 4, height: 4)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(
                        isSelected
                            ? AnyShapeStyle(Color.blue.gradient)
                            : isToday
                                ? AnyShapeStyle(Color.blue.opacity(0.08))
                                : AnyShapeStyle(Color(.tertiarySystemFill))
                    )
                    .clipShape(.rect(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.selection, trigger: isSelected)
            }
        }
    }

    private func dayNumberFor(day: Weekday, referenceDate: Date, calendar: Calendar) -> String {
        let currentWeekday = Weekday.current()
        let diff = day.rawValue - currentWeekday.rawValue
        guard let targetDate = calendar.date(byAdding: .day, value: diff, to: referenceDate) else {
            return ""
        }
        return targetDate.formatted(.dateTime.day())
    }

    private var daySummaryBar: some View {
        let classes = viewModel.classesForSelectedDay
        let totalMinutes = classes.reduce(0) { $0 + $1.durationMinutes }
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60

        return HStack(spacing: 16) {
            HStack(spacing: 6) {
                Image(systemName: "book.closed.fill")
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
                Text("\(classes.count) class\(classes.count == 1 ? "" : "es")")
                    .font(.caption.weight(.medium))
            }

            HStack(spacing: 6) {
                Image(systemName: "clock.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
                Text(hours > 0 ? "\(hours)h \(mins)m" : "\(mins) min")
                    .font(.caption.weight(.medium))
            }

            if let first = classes.first, let last = classes.last {
                HStack(spacing: 6) {
                    Image(systemName: "sunrise.fill")
                        .font(.caption)
                        .foregroundStyle(.yellow)
                    Text("\(first.startTimeString) – \(last.endTimeString)")
                        .font(.caption.weight(.medium))
                }
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    // MARK: - Timeline View

    private var timelineView: some View {
        let classes = viewModel.classesForSelectedDay
        let isToday = viewModel.selectedDay == Weekday.current()

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(viewModel.selectedDay.name)
                    .font(.title3.bold())
                Spacer()
                if isToday {
                    Text(currentTime.formatted(date: .omitted, time: .shortened))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.accentColor.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
            .padding(.bottom, 16)

            ForEach(Array(classes.enumerated()), id: \.element.id) { index, classPeriod in
                let status = classStatus(classPeriod, isToday: isToday)

                timelineClassRow(
                    classPeriod: classPeriod,
                    status: status,
                    isFirst: index == 0,
                    isLast: index == classes.count - 1,
                    gapAfter: index < classes.count - 1 ? gapMinutes(from: classPeriod, to: classes[index + 1]) : nil
                )
            }
        }
    }

    private enum ClassTimeStatus {
        case past
        case active
        case upcoming
    }

    private func classStatus(_ classPeriod: ClassPeriod, isToday: Bool) -> ClassTimeStatus {
        guard isToday else { return .upcoming }
        let now = currentTime
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: now) * 60 + cal.component(.minute, from: now)
        let startMins = cal.component(.hour, from: classPeriod.startTime) * 60 + cal.component(.minute, from: classPeriod.startTime)
        let endMins = cal.component(.hour, from: classPeriod.endTime) * 60 + cal.component(.minute, from: classPeriod.endTime)

        if nowMins >= startMins && nowMins < endMins { return .active }
        if nowMins >= endMins { return .past }
        return .upcoming
    }

    private func gapMinutes(from a: ClassPeriod, to b: ClassPeriod) -> Int {
        Int(b.startTime.timeIntervalSince(a.endTime) / 60)
    }

    private func timelineClassRow(classPeriod: ClassPeriod, status: ClassTimeStatus, isFirst: Bool, isLast: Bool, gapAfter: Int?) -> some View {
        let accent = Color.fromName(classPeriod.colorName)

        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 0) {
                    Circle()
                        .fill(status == .active ? accent : status == .past ? accent.opacity(0.4) : accent.opacity(0.7))
                        .frame(width: 12, height: 12)
                        .overlay {
                            if status == .active {
                                Circle()
                                    .stroke(accent.opacity(0.3), lineWidth: 3)
                                    .frame(width: 20, height: 20)
                            }
                        }

                    if !isLast || gapAfter != nil {
                        Rectangle()
                            .fill(accent.opacity(status == .past ? 0.2 : 0.15))
                            .frame(width: 2)
                            .frame(maxHeight: .infinity)
                    }
                }
                .frame(width: 20)

                VStack(spacing: 0) {
                    Button {
                        editingClass = classPeriod
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack(spacing: 8) {
                                    Text(classPeriod.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(status == .past ? .secondary : .primary)

                                    if status == .active {
                                        Text("NOW")
                                            .font(.system(size: 9, weight: .heavy))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(accent.gradient)
                                            .clipShape(Capsule())
                                    }
                                }

                                HStack(spacing: 4) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 10))
                                    Text("\(classPeriod.startTimeString) – \(classPeriod.endTimeString)")
                                        .font(.caption)
                                    Text("·")
                                    Text("\(classPeriod.durationMinutes) min")
                                        .font(.caption)
                                }
                                .foregroundStyle(.secondary)

                                HStack(spacing: 12) {
                                    if !classPeriod.location.isEmpty {
                                        HStack(spacing: 3) {
                                            Image(systemName: "mappin")
                                                .font(.system(size: 9))
                                            Text(classPeriod.location)
                                                .font(.caption)
                                        }
                                        .foregroundStyle(.secondary)
                                    }
                                    if !classPeriod.teacher.isEmpty {
                                        HStack(spacing: 3) {
                                            Image(systemName: "person")
                                                .font(.system(size: 9))
                                            Text(classPeriod.teacher)
                                                .font(.caption)
                                        }
                                        .foregroundStyle(.secondary)
                                    }
                                }
                            }

                            Spacer()

                            Image(systemName: classPeriod.iconName)
                                .font(.body)
                                .foregroundStyle(status == .past ? accent.opacity(0.5) : accent)
                                .frame(width: 38, height: 38)
                                .background(accent.opacity(status == .past ? 0.06 : 0.12))
                                .clipShape(.rect(cornerRadius: 10))
                        }
                        .padding(14)
                        .background(
                            status == .active
                                ? AnyShapeStyle(accent.opacity(0.06))
                                : AnyShapeStyle(Color(.secondarySystemGroupedBackground))
                        )
                        .overlay {
                            if status == .active {
                                RoundedRectangle(cornerRadius: 14)
                                    .strokeBorder(accent.opacity(0.25), lineWidth: 1)
                            }
                        }
                        .clipShape(.rect(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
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

                    if let gap = gapAfter, gap > 0 {
                        HStack(spacing: 6) {
                            Rectangle()
                                .fill(Color(.separator))
                                .frame(height: 0.5)
                            Text("\(gap) min break")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.tertiary)
                                .fixedSize()
                            Rectangle()
                                .fill(Color(.separator))
                                .frame(height: 0.5)
                        }
                        .padding(.vertical, 10)
                    } else if !isLast {
                        Spacer().frame(height: 10)
                    }
                }
            }
        }
    }

    // MARK: - Study Suggestions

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
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.green)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.green.opacity(0.1))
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

    // MARK: - Empty State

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

    // MARK: - Exams Content

    private var examsContent: some View {
        VStack(spacing: 20) {
            if let nextExam = viewModel.nextExam {
                nextExamHero(nextExam)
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

    private func nextExamHero(_ exam: Exam) -> some View {
        let urgencyColor: Color = {
            switch exam.urgencyLevel {
            case .today: return .red
            case .tomorrow: return .orange
            case .critical: return .orange
            case .thisWeek: return .blue
            case .comfortable: return .green
            }
        }()

        return VStack(spacing: 0) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Image(systemName: exam.urgencyLevel.icon)
                            .font(.caption.weight(.semibold))
                        Text("NEXT EXAM")
                            .font(.caption.weight(.heavy))
                    }
                    .foregroundStyle(urgencyColor)

                    Text(exam.title)
                        .font(.title3.weight(.bold))
                        .lineLimit(2)

                    if !exam.subjectName.isEmpty {
                        Text(exam.subjectName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                VStack(spacing: 2) {
                    Text("\(exam.daysUntil)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(urgencyColor)
                    Text(exam.daysUntil == 1 ? "day" : "days")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 60, height: 60)
                .background(urgencyColor.opacity(0.1))
                .clipShape(.rect(cornerRadius: 14))
            }

            Divider()
                .padding(.vertical, 12)

            HStack(spacing: 20) {
                if !exam.location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin")
                            .font(.system(size: 10))
                        Text(exam.location)
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }

                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 10))
                    Text(exam.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption)
                }
                .foregroundStyle(.secondary)

                Spacer()

                if exam.isReminderSet {
                    HStack(spacing: 3) {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 9))
                        Text("On")
                            .font(.caption2.weight(.medium))
                    }
                    .foregroundStyle(.orange)
                }
            }

            if exam.preparationProgress > 0 {
                VStack(spacing: 6) {
                    HStack {
                        Text("Preparation")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(exam.preparationProgress * 100))%")
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(urgencyColor)
                    }

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(Color(.tertiarySystemFill))
                            Capsule()
                                .fill(urgencyColor.gradient)
                                .frame(width: geo.size.width * exam.preparationProgress)
                        }
                    }
                    .frame(height: 6)
                    .clipShape(Capsule())
                }
                .padding(.top, 12)
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(urgencyColor.opacity(0.15), lineWidth: 1)
        }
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
                examCard(exam)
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
                examCard(exam, isPast: true)
            }
        }
    }

    private func examCard(_ exam: Exam, isPast: Bool = false) -> some View {
        let urgencyColor: Color = isPast ? .secondary : Color.fromName(exam.urgencyLevel.color)

        return HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(exam.date.formatted(.dateTime.day()))
                    .font(.title2.weight(.bold))
                    .foregroundStyle(isPast ? .secondary : .primary)
                Text(exam.date.formatted(.dateTime.month(.abbreviated)))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(width: 48, height: 48)
            .background(urgencyColor.opacity(isPast ? 0.05 : 0.08))
            .clipShape(.rect(cornerRadius: 10))

            VStack(alignment: .leading, spacing: 4) {
                Text(exam.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isPast ? .secondary : .primary)
                    .lineLimit(1)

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
                    if !exam.location.isEmpty {
                        HStack(spacing: 2) {
                            Image(systemName: "mappin")
                                .font(.system(size: 8))
                            Text(exam.location)
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                }
            }

            Spacer()

            if !isPast {
                VStack(spacing: 1) {
                    Text(exam.daysUntil == 0 ? "Today" : "\(exam.daysUntil)d")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(urgencyColor)
                    if exam.daysUntil > 0 {
                        Text("left")
                            .font(.system(size: 9))
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
        .opacity(isPast ? 0.7 : 1)
    }
}
