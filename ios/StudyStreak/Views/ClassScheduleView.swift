import SwiftUI
import Combine

struct ClassScheduleView: View {
    @State private var viewModel = ClassScheduleViewModel()
    @State private var homeworkViewModel = HomeworkViewModel()
    @State private var showAddClass: Bool = false
    @State private var showAddExam: Bool = false
    @State private var showAddAssignment: Bool = false
    @State private var editingClass: ClassPeriod?
    @State private var editingExam: Exam?
    @State private var selectedSegment: Int = 0
    @State private var showImportSheet: Bool = false
    @State private var currentTime: Date = Date()

    private let timer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    segmentControl
                    switch selectedSegment {
                    case 0:
                        scheduleContent
                    case 1:
                        examsContent
                    case 2:
                        tasksContent
                    default:
                        EmptyView()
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
                        switch selectedSegment {
                        case 0: showAddClass = true
                        case 1: showAddExam = true
                        case 2: showAddAssignment = true
                        default: break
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
            .sheet(isPresented: $showAddAssignment) {
                AddAssignmentView(viewModel: homeworkViewModel, editingAssignment: nil)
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

    // MARK: - Segment Control

    private var segmentControl: some View {
        HStack(spacing: 0) {
            segmentButton(title: "Classes", icon: "clock.fill", index: 0, badge: viewModel.classesForSelectedDay.count)
            segmentButton(title: "Exams", icon: "doc.text.fill", index: 1, badge: viewModel.upcomingExams.count)
            segmentButton(title: "Tasks", icon: "checklist", index: 2, badge: homeworkViewModel.pendingCount)
        }
        .background(Color(.tertiarySystemFill))
        .clipShape(.rect(cornerRadius: 12))
    }

    private func segmentButton(title: String, icon: String, index: Int, badge: Int = 0) -> some View {
        Button {
            withAnimation(.snappy(duration: 0.25)) {
                selectedSegment = index
            }
        } label: {
            HStack(spacing: 5) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
                if badge > 0 && selectedSegment != index {
                    Text("\(badge)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(index == 2 && homeworkViewModel.overdueCount > 0 ? Color.red : Color.blue)
                        .clipShape(Capsule())
                }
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
                weeklyLoadOverview
                emptyScheduleState
            } else {
                currentOrNextClassBanner
                daySummaryBar
                timelineView
                weeklyLoadOverview
                studySuggestionsSection
            }
        }
    }

    // MARK: - Week Strip

    private var weekStrip: some View {
        let calendar = Calendar.current
        let today = Date()
        let todayWeekday = Weekday.current()

        return HStack(spacing: 4) {
            ForEach(Weekday.allCases) { day in
                let isToday = day == todayWeekday
                let isSelected = viewModel.selectedDay == day
                let classCount = viewModel.classCountForDay(day)

                Button {
                    withAnimation(.snappy(duration: 0.2)) {
                        viewModel.selectedDay = day
                    }
                } label: {
                    VStack(spacing: 5) {
                        Text(day.initial)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(isSelected ? .white.opacity(0.8) : .secondary)

                        Text(dayNumberFor(day: day, referenceDate: today, calendar: calendar))
                            .font(.system(size: 15, weight: isSelected ? .bold : .semibold))
                            .foregroundStyle(isSelected ? .white : isToday ? .accentColor : .primary)

                        if classCount > 0 && !isSelected {
                            HStack(spacing: 2) {
                                ForEach(0..<min(classCount, 3), id: \.self) { _ in
                                    Circle()
                                        .fill(Color.accentColor.opacity(0.6))
                                        .frame(width: 4, height: 4)
                                }
                            }
                            .frame(height: 4)
                        } else {
                            Spacer().frame(height: 4)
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

    // MARK: - Current or Next Class Banner

    private var currentOrNextClassBanner: some View {
        let isToday = viewModel.selectedDay == Weekday.current()
        let classes = viewModel.classesForSelectedDay

        return Group {
            if isToday {
                if let active = classes.first(where: { classStatus($0, isToday: true) == .active }) {
                    activeClassBanner(active)
                } else if let next = classes.first(where: { classStatus($0, isToday: true) == .upcoming }) {
                    nextClassCountdown(next)
                }
            }
        }
    }

    private func activeClassBanner(_ active: ClassPeriod) -> some View {
        let accent = Color.fromName(active.colorName)
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: currentTime) * 60 + cal.component(.minute, from: currentTime)
        let startMins = cal.component(.hour, from: active.startTime) * 60 + cal.component(.minute, from: active.startTime)
        let endMins = cal.component(.hour, from: active.endTime) * 60 + cal.component(.minute, from: active.endTime)
        let progress = endMins > startMins ? Double(nowMins - startMins) / Double(endMins - startMins) : 0
        let remaining = max(endMins - nowMins, 0)

        return VStack(spacing: 12) {
            HStack(spacing: 12) {
                Image(systemName: active.iconName)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.2))
                    .clipShape(.rect(cornerRadius: 12))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("IN PROGRESS")
                            .font(.system(size: 9, weight: .heavy))
                            .foregroundStyle(.white.opacity(0.8))
                        Circle()
                            .fill(.white)
                            .frame(width: 5, height: 5)
                            .opacity(0.8)
                    }
                    Text(active.name)
                        .font(.headline)
                        .foregroundStyle(.white)
                }

                Spacer()

                VStack(spacing: 2) {
                    Text("\(remaining)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("min left")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.7))
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.2))
                    Capsule()
                        .fill(.white.opacity(0.9))
                        .frame(width: geo.size.width * min(max(progress, 0.02), 1))
                }
            }
            .frame(height: 4)
            .clipShape(Capsule())

            HStack {
                if !active.location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "mappin")
                            .font(.system(size: 9))
                        Text(active.location)
                            .font(.caption)
                    }
                    .foregroundStyle(.white.opacity(0.7))
                }
                Spacer()
                Text("Ends at \(active.endTimeString)")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding(16)
        .background(accent.gradient)
        .clipShape(.rect(cornerRadius: 16))
    }

    private func nextClassCountdown(_ next: ClassPeriod) -> some View {
        let accent = Color.fromName(next.colorName)
        let cal = Calendar.current
        let nowMins = cal.component(.hour, from: currentTime) * 60 + cal.component(.minute, from: currentTime)
        let startMins = cal.component(.hour, from: next.startTime) * 60 + cal.component(.minute, from: next.startTime)
        let minutesUntil = max(startMins - nowMins, 0)

        return HStack(spacing: 14) {
            Image(systemName: next.iconName)
                .font(.title3)
                .foregroundStyle(accent)
                .frame(width: 44, height: 44)
                .background(accent.opacity(0.12))
                .clipShape(.rect(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(accent)
                    Text("NEXT UP")
                        .font(.system(size: 9, weight: .heavy))
                        .foregroundStyle(accent)
                }
                Text(next.name)
                    .font(.subheadline.weight(.semibold))
                HStack(spacing: 8) {
                    Text("Starts at \(next.startTimeString)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    if !next.location.isEmpty {
                        HStack(spacing: 3) {
                            Image(systemName: "mappin")
                                .font(.system(size: 8))
                            Text(next.location)
                                .font(.caption)
                        }
                        .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            VStack(spacing: 2) {
                if minutesUntil >= 60 {
                    Text("\(minutesUntil / 60)h \(minutesUntil % 60)m")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(accent)
                } else {
                    Text("\(minutesUntil)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(accent)
                    Text("min")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay {
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(accent.opacity(0.2), lineWidth: 1)
        }
        .clipShape(.rect(cornerRadius: 14))
    }

    // MARK: - Day Summary

    private var daySummaryBar: some View {
        let classes = viewModel.classesForSelectedDay
        let totalMinutes = classes.reduce(0) { $0 + $1.durationMinutes }
        let hours = totalMinutes / 60
        let mins = totalMinutes % 60
        let isToday = viewModel.selectedDay == Weekday.current()

        return HStack(spacing: 0) {
            summaryPill(icon: "book.closed.fill", color: .blue, value: "\(classes.count)", label: classes.count == 1 ? "class" : "classes")
            Divider().frame(height: 24).padding(.horizontal, 8)
            summaryPill(icon: "clock.fill", color: .orange, value: hours > 0 ? "\(hours)h \(mins)m" : "\(mins)m", label: "total")
            Divider().frame(height: 24).padding(.horizontal, 8)
            if let first = classes.first {
                summaryPill(icon: isToday ? "sunrise.fill" : "calendar", color: .yellow, value: first.startTimeString, label: "starts")
            }
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private func summaryPill(icon: String, color: Color, value: String, label: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
                .foregroundStyle(color)
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.caption.weight(.bold))
                Text(label)
                    .font(.system(size: 9))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: - Weekly Load Overview

    private var weeklyLoadOverview: some View {
        let maxCount = Weekday.allCases.map { viewModel.classCountForDay($0) }.max() ?? 1
        let totalWeekly = viewModel.totalWeeklyMinutes
        let weeklyHours = totalWeekly / 60
        let weeklyMins = totalWeekly % 60
        let summaryText = weeklyHours > 0 ? "\(weeklyHours)h \(weeklyMins)m" : "\(weeklyMins)m total"

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "chart.bar.fill")
                        .foregroundStyle(.indigo)
                    Text("Weekly Load")
                        .font(.title3.bold())
                }
                Spacer()
                Text(summaryText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.indigo.opacity(0.1))
                    .clipShape(Capsule())
            }

            HStack(spacing: 6) {
                ForEach(Weekday.allCases) { day in
                    weeklyBarColumn(day: day, maxCount: maxCount)
                }
            }
            .frame(height: 80)
            .padding(.bottom, 4)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
    }

    private func weeklyBarColumn(day: Weekday, maxCount: Int) -> some View {
        let count = viewModel.classCountForDay(day)
        let isSelected = viewModel.selectedDay == day
        let safeMax = max(maxCount, 1)
        let barHeight: CGFloat = count > 0 ? CGFloat(count) / CGFloat(safeMax) * 48 + 4 : 4
        let barColor: AnyShapeStyle = isSelected
            ? AnyShapeStyle(Color.blue.gradient)
            : count > 0
                ? AnyShapeStyle(Color.indigo.opacity(0.3 + Double(count) / Double(safeMax) * 0.5))
                : AnyShapeStyle(Color(.tertiarySystemFill))

        return VStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4)
                .fill(barColor)
                .frame(height: barHeight)
                .frame(maxWidth: .infinity)

            Text(day.initial)
                .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? .blue : .secondary)

            if count > 0 {
                Text("\(count)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(isSelected ? Color.blue : Color.secondary)
            } else {
                Text("-")
                    .font(.system(size: 9))
                    .foregroundStyle(.quaternary)
            }
        }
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
                    HStack(spacing: 4) {
                        Circle()
                            .fill(.green)
                            .frame(width: 6, height: 6)
                        Text(currentTime.formatted(date: .omitted, time: .shortened))
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(.green)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.green.opacity(0.1))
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
                    ZStack {
                        Circle()
                            .fill(status == .active ? accent : status == .past ? accent.opacity(0.3) : accent.opacity(0.7))
                            .frame(width: 12, height: 12)

                        if status == .active {
                            Circle()
                                .stroke(accent.opacity(0.3), lineWidth: 3)
                                .frame(width: 22, height: 22)
                        }
                    }
                    .frame(width: 22, height: 22)

                    if !isLast || gapAfter != nil {
                        Rectangle()
                            .fill(accent.opacity(status == .past ? 0.15 : 0.12))
                            .frame(width: 2)
                            .frame(maxHeight: .infinity)
                    }
                }
                .frame(width: 22)

                VStack(spacing: 0) {
                    Button {
                        editingClass = classPeriod
                    } label: {
                        VStack(spacing: 0) {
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
                                    .frame(width: 40, height: 40)
                                    .background(accent.opacity(status == .past ? 0.06 : 0.12))
                                    .clipShape(.rect(cornerRadius: 10))
                            }
                            .padding(14)

                            if status == .active {
                                let cal = Calendar.current
                                let nowMins = cal.component(.hour, from: currentTime) * 60 + cal.component(.minute, from: currentTime)
                                let startMins = cal.component(.hour, from: classPeriod.startTime) * 60 + cal.component(.minute, from: classPeriod.startTime)
                                let endMins = cal.component(.hour, from: classPeriod.endTime) * 60 + cal.component(.minute, from: classPeriod.endTime)
                                let progress = endMins > startMins ? Double(nowMins - startMins) / Double(endMins - startMins) : 0

                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(accent.opacity(0.12))
                                        Capsule()
                                            .fill(accent.gradient)
                                            .frame(width: geo.size.width * min(max(progress, 0.02), 1))
                                    }
                                }
                                .frame(height: 3)
                                .clipShape(Capsule())
                                .padding(.horizontal, 14)
                                .padding(.bottom, 10)
                            }
                        }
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
                            HStack(spacing: 4) {
                                Image(systemName: gap >= 30 ? "cup.and.saucer.fill" : "pause.circle")
                                    .font(.system(size: 8))
                                Text("\(gap) min break")
                                    .font(.system(size: 10, weight: .medium))
                            }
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

            if !viewModel.upcomingExams.isEmpty {
                examCountdownStrip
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

    private var examCountdownStrip: some View {
        let examsThisWeek = viewModel.upcomingExams.filter { $0.daysUntil <= 7 }
        return Group {
            if examsThisWeek.count > 1 {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(.orange)
                        Text("This Week")
                            .font(.subheadline.weight(.semibold))
                        Spacer()
                        Text("\(examsThisWeek.count) exams")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(.orange)
                    }

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 10) {
                            ForEach(examsThisWeek) { exam in
                                let urgencyColor = Color.fromName(exam.urgencyLevel.color)
                                VStack(spacing: 6) {
                                    Text("\(exam.daysUntil)")
                                        .font(.system(size: 20, weight: .bold, design: .rounded))
                                        .foregroundStyle(urgencyColor)
                                    Text(exam.daysUntil == 1 ? "day" : "days")
                                        .font(.system(size: 9, weight: .medium))
                                        .foregroundStyle(.secondary)
                                    Text(exam.title)
                                        .font(.system(size: 10, weight: .semibold))
                                        .lineLimit(1)
                                        .frame(width: 72)
                                }
                                .padding(.vertical, 10)
                                .padding(.horizontal, 8)
                                .frame(width: 88)
                                .background(urgencyColor.opacity(0.08))
                                .clipShape(.rect(cornerRadius: 12))
                            }
                        }
                    }
                    .contentMargins(.horizontal, 0)
                }
                .padding(14)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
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
            HStack(alignment: .top, spacing: 14) {
                VStack(spacing: 2) {
                    Text("\(exam.daysUntil)")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(urgencyColor)
                    Text(exam.daysUntil == 1 ? "day" : "days")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                .frame(width: 64, height: 64)
                .background(urgencyColor.opacity(0.1))
                .clipShape(.rect(cornerRadius: 16))

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: exam.urgencyLevel.icon)
                            .font(.caption.weight(.semibold))
                        Text("NEXT EXAM")
                            .font(.system(size: 10, weight: .heavy))
                    }
                    .foregroundStyle(urgencyColor)

                    Text(exam.title)
                        .font(.headline)
                        .lineLimit(2)

                    if !exam.subjectName.isEmpty {
                        Text(exam.subjectName)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()
            }

            if exam.preparationProgress > 0 || !exam.location.isEmpty || exam.isReminderSet {
                Divider()
                    .padding(.vertical, 12)

                HStack(spacing: 16) {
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
                Button {
                    editingExam = exam
                } label: {
                    examCard(exam)
                }
                .buttonStyle(.plain)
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
            .frame(width: 50, height: 50)
            .background(urgencyColor.opacity(isPast ? 0.05 : 0.08))
            .clipShape(.rect(cornerRadius: 12))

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

    // MARK: - Tasks Content

    private var tasksContent: some View {
        VStack(spacing: 20) {
            if homeworkViewModel.pendingCount == 0 && homeworkViewModel.totalCount == 0 {
                emptyTasksState
            } else {
                tasksSummaryCards
                tasksDueToday
                tasksUpcoming
                tasksOverdue
            }
        }
    }

    private var tasksSummaryCards: some View {
        HStack(spacing: 10) {
            taskStatCard(
                icon: "clock.badge.exclamationmark",
                color: .orange,
                value: "\(homeworkViewModel.dueTodayCount)",
                label: "Due Today"
            )
            taskStatCard(
                icon: "exclamationmark.triangle.fill",
                color: .red,
                value: "\(homeworkViewModel.overdueCount)",
                label: "Overdue"
            )
            taskStatCard(
                icon: "checkmark.circle.fill",
                color: .green,
                value: "\(homeworkViewModel.completedCount)",
                label: "Done"
            )
        }
    }

    private func taskStatCard(icon: String, color: Color, value: String, label: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
            Text(value)
                .font(.title2.weight(.bold))
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }

    private var tasksDueToday: some View {
        let todayTasks = homeworkViewModel.assignments.filter { $0.isDueToday }
        return Group {
            if !todayTasks.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "sun.max.fill")
                            .foregroundStyle(.orange)
                        Text("Due Today")
                            .font(.title3.bold())
                        Spacer()
                        Text("\(todayTasks.count)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.orange.opacity(0.1))
                            .clipShape(Capsule())
                    }

                    ForEach(todayTasks) { assignment in
                        taskRow(assignment)
                    }
                }
            }
        }
    }

    private var tasksUpcoming: some View {
        let upcoming = homeworkViewModel.assignments.filter { !$0.isCompleted && !$0.isDueToday && !$0.isOverdue && $0.isDueSoon }
        return Group {
            if !upcoming.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .foregroundStyle(.blue)
                        Text("Coming Up")
                            .font(.title3.bold())
                    }

                    ForEach(upcoming) { assignment in
                        taskRow(assignment)
                    }
                }
            }
        }
    }

    private var tasksOverdue: some View {
        let overdue = homeworkViewModel.assignments.filter { $0.isOverdue }
        return Group {
            if !overdue.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.red)
                        Text("Overdue")
                            .font(.title3.bold())
                    }

                    ForEach(overdue) { assignment in
                        taskRow(assignment)
                    }
                }
            }
        }
    }

    private func taskRow(_ assignment: Assignment) -> some View {
        let typeColor = Color.fromName(assignment.type.colorName)
        let urgencyColor = Color.fromName(assignment.urgencyColor)

        return HStack(spacing: 12) {
            Button {
                withAnimation(.snappy(duration: 0.3)) {
                    homeworkViewModel.toggleCompletion(assignment)
                }
            } label: {
                Image(systemName: assignment.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(assignment.isCompleted ? .green : urgencyColor.opacity(0.6))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(assignment.title)
                    .font(.subheadline.weight(.semibold))
                    .strikethrough(assignment.isCompleted)
                    .foregroundStyle(assignment.isCompleted ? .secondary : .primary)
                    .lineLimit(1)

                HStack(spacing: 8) {
                    HStack(spacing: 3) {
                        Image(systemName: assignment.type.iconName)
                            .font(.system(size: 9))
                        Text(assignment.type.rawValue)
                            .font(.caption)
                    }
                    .foregroundStyle(typeColor)

                    if !assignment.className.isEmpty {
                        Text(assignment.className)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if !assignment.isCompleted {
                VStack(alignment: .trailing, spacing: 2) {
                    let days = assignment.daysUntilDue
                    if assignment.isOverdue {
                        Text("Overdue")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.red)
                    } else if days == 0 {
                        Text("Today")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.orange)
                    } else {
                        Text("\(days)d")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(urgencyColor)
                    }
                    if assignment.estimatedMinutes > 0 {
                        Text("~\(assignment.estimatedMinutes)m")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                    }
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 12))
    }

    private var emptyTasksState: some View {
        VStack(spacing: 16) {
            Image(systemName: "checklist")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
                .symbolEffect(.pulse)
            Text("No Tasks Yet")
                .font(.headline)
                .foregroundStyle(.secondary)
            Text("Add assignments and homework to track your progress")
                .font(.subheadline)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
            Button {
                showAddAssignment = true
            } label: {
                Text("Add Task")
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
}
