import SwiftUI

struct HomeworkPlannerView: View {
    @State private var viewModel = HomeworkViewModel()
    @State private var classroomViewModel = GoogleClassroomViewModel()
    @State private var showAddAssignment: Bool = false
    @State private var selectedAssignment: Assignment?
    @State private var showImportSheet: Bool = false
    @State private var appeared: Bool = false
    @State private var selectedWeekDate: Date?
    @State private var showBatchConfirm: Bool = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if let suggestion = viewModel.smartSuggestion {
                        smartInsightBanner(suggestion)
                    }

                    weeklyOverviewStrip

                    statsRow

                    if !viewModel.overdueAssignments.isEmpty {
                        urgentBanner
                    }

                    if viewModel.activeTimerAssignmentId != nil {
                        activeTimerBanner
                    }

                    filterBar

                    if !viewModel.classNames.isEmpty {
                        classFilterBar
                    }

                    sortBar

                    if viewModel.assignments.isEmpty && viewModel.searchText.isEmpty {
                        inlineEmptyState
                    } else if let date = selectedWeekDate {
                        selectedDateAssignments(for: date)
                    } else {
                        groupedAssignmentsList
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 100)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Homework")
            .searchable(text: $viewModel.searchText, prompt: "Search assignments")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showAddAssignment = true
                        } label: {
                            Label("Add Assignment", systemImage: "plus")
                        }

                        Button {
                            showImportSheet = true
                        } label: {
                            Label("Import from Classroom", systemImage: "arrow.down.doc.fill")
                        }

                        if viewModel.dueTodayCount > 0 {
                            Divider()
                            Button {
                                showBatchConfirm = true
                            } label: {
                                Label("Complete All Due Today", systemImage: "checkmark.circle.fill")
                            }
                        }
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showAddAssignment) {
                AddAssignmentView(viewModel: viewModel)
            }
            .sheet(item: $selectedAssignment) { assignment in
                AssignmentDetailView(viewModel: viewModel, assignment: assignment)
            }
            .sheet(isPresented: $showImportSheet) {
                importSheet
            }
            .alert("Complete All Today?", isPresented: $showBatchConfirm) {
                Button("Complete \(viewModel.dueTodayCount) Tasks", role: .none) {
                    withAnimation(.spring(duration: 0.4)) {
                        viewModel.completeAllDueToday()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Mark all \(viewModel.dueTodayCount) tasks due today as completed.")
            }
            .overlay {
                if viewModel.showCelebration {
                    celebrationOverlay
                }
            }
            .overlay {
                if viewModel.filteredAssignments.isEmpty && !viewModel.searchText.isEmpty {
                    ContentUnavailableView.search(text: viewModel.searchText)
                }
            }
            .onAppear {
                viewModel.requestNotificationPermission()
                withAnimation(.easeOut(duration: 0.5).delay(0.1)) {
                    appeared = true
                }
            }
        }
    }

    private func smartInsightBanner(_ text: String) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "lightbulb.fill")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.yellow)
                    .symbolEffect(.pulse, isActive: true)
            }

            Text(text)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Color.yellow.opacity(0.25), lineWidth: 1)
                )
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
    }

    private var weeklyOverviewStrip: some View {
        let dates = viewModel.weekDates()
        let calendar = Calendar.current

        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("This Week")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.5)

                Spacer()

                if selectedWeekDate != nil {
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            selectedWeekDate = nil
                        }
                    } label: {
                        Text("Show All")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.orange)
                    }
                }
            }

            HStack(spacing: 6) {
                ForEach(dates, id: \.timeIntervalSince1970) { date in
                    weekDayCell(date: date, calendar: calendar)
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 16))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 12)
    }

    private func weekDayCell(date: Date, calendar: Calendar) -> some View {
        let count = viewModel.assignmentsForDate(date).count
        let isToday = calendar.isDateInToday(date)
        let isSelected = selectedWeekDate.map { calendar.isDate($0, inSameDayAs: date) } ?? false
        let workload = workloadLevel(for: date)
        let dotColor: Color = isSelected ? Color.white.opacity(0.7) : workloadColor(workload)
        let bgColor: Color = isSelected ? .orange : isToday ? Color.orange.opacity(0.08) : Color(.tertiarySystemGroupedBackground)
        let borderColor: Color = isToday && !isSelected ? Color.orange.opacity(0.3) : .clear

        return Button {
            withAnimation(.spring(duration: 0.3, bounce: 0.2)) {
                if isSelected {
                    selectedWeekDate = nil
                } else {
                    selectedWeekDate = date
                }
            }
        } label: {
            VStack(spacing: 4) {
                Text(dayOfWeek(date))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(isSelected ? Color.white : isToday ? Color.orange : Color(.tertiaryLabel))
                    .textCase(.uppercase)

                Text(dayNumber(date))
                    .font(.system(size: 16, weight: isToday ? .heavy : .bold, design: .rounded))
                    .foregroundStyle(isSelected ? .white : .primary)

                HStack(spacing: 2) {
                    ForEach(0..<min(count, 3), id: \.self) { _ in
                        Circle()
                            .fill(dotColor)
                            .frame(width: 3, height: 3)
                    }
                }
                .frame(height: 3)
                .opacity(count > 0 ? 1 : 0)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(bgColor)
            .clipShape(.rect(cornerRadius: 12))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(borderColor, lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
    }

    private func workloadLevel(for date: Date) -> Int {
        let count = viewModel.assignmentsForDate(date).count
        if count == 0 { return 0 }
        if count <= 2 { return 1 }
        if count <= 4 { return 2 }
        return 3
    }

    private func workloadColor(_ level: Int) -> Color {
        switch level {
        case 0: return Color(.quaternarySystemFill)
        case 1: return .green
        case 2: return .orange
        default: return .red
        }
    }

    private func dayOfWeek(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    private func dayNumber(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: date)
    }

    private var statsRow: some View {
        HStack(spacing: 10) {
            HomeworkStatPill(
                icon: "checkmark.circle.fill",
                value: "\(viewModel.completedCount)/\(viewModel.totalCount)",
                label: "Done",
                color: .green,
                progress: viewModel.completionRate
            )

            if viewModel.currentStreak > 0 {
                HomeworkStatPill(
                    icon: "flame.fill",
                    value: "\(viewModel.currentStreak)",
                    label: "Streak",
                    color: .orange,
                    progress: nil
                )
            }

            if viewModel.totalEstimatedMinutes > 0 {
                let hours = viewModel.totalEstimatedMinutes / 60
                let mins = viewModel.totalEstimatedMinutes % 60
                HomeworkStatPill(
                    icon: "clock.fill",
                    value: hours > 0 ? "\(hours)h \(mins)m" : "\(mins)m",
                    label: "Remaining",
                    color: .blue,
                    progress: nil
                )
            }

            if viewModel.completedThisWeek > 0 {
                HomeworkStatPill(
                    icon: "star.fill",
                    value: "\(viewModel.completedThisWeek)",
                    label: "This Week",
                    color: .purple,
                    progress: nil
                )
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
    }

    private var urgentBanner: some View {
        Button {
            withAnimation(.spring(duration: 0.25)) {
                viewModel.selectedFilter = .overdue
                selectedWeekDate = nil
            }
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 40, height: 40)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.body.weight(.bold))
                        .foregroundStyle(.white)
                        .symbolEffect(.pulse, isActive: true)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("\(viewModel.overdueCount) Overdue")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Tap to view overdue assignments")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.75))
                }

                Spacer()

                Image(systemName: "chevron.right.circle.fill")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(14)
            .background(
                LinearGradient(
                    colors: [Color.red, Color.red.opacity(0.8)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .clipShape(.rect(cornerRadius: 16))
        }
        .sensoryFeedback(.warning, trigger: viewModel.overdueCount)
    }

    private var activeTimerBanner: some View {
        let assignmentName = viewModel.assignments.first(where: { $0.id == viewModel.activeTimerAssignmentId })?.title ?? "Assignment"

        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 44, height: 44)
                Image(systemName: "timer")
                    .font(.body.weight(.bold))
                    .foregroundStyle(.white)
                    .symbolEffect(.pulse, isActive: true)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(assignmentName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1)

                Text(viewModel.formattedTimerTime)
                    .font(.title2.weight(.bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
            }

            Spacer()

            Button {
                withAnimation(.spring(duration: 0.3)) {
                    viewModel.stopTimer()
                }
            } label: {
                Image(systemName: "stop.circle.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
            }
        }
        .padding(14)
        .background(
            LinearGradient(
                colors: [.blue, .indigo],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(.rect(cornerRadius: 16))
        .transition(.asymmetric(
            insertion: .move(edge: .top).combined(with: .opacity),
            removal: .opacity.combined(with: .scale(scale: 0.95))
        ))
    }

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(HomeworkViewModel.AssignmentFilter.allCases, id: \.rawValue) { filter in
                    let count = countForFilter(filter)
                    let isActive = viewModel.selectedFilter == filter
                    Button {
                        withAnimation(.spring(duration: 0.25)) {
                            viewModel.selectedFilter = filter
                            selectedWeekDate = nil
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: filter.iconName)
                                .font(.caption2.weight(.bold))
                            Text(filter.rawValue)
                                .font(.subheadline.weight(.medium))
                            if count > 0 && filter != .all {
                                Text("\(count)")
                                    .font(.caption2.weight(.bold))
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1)
                                    .background(isActive ? Color.white.opacity(0.25) : Color(.tertiarySystemFill))
                                    .clipShape(Capsule())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(isActive ? Color.orange : Color(.tertiarySystemFill))
                        .foregroundStyle(isActive ? .white : .primary)
                        .clipShape(Capsule())
                    }
                    .sensoryFeedback(.selection, trigger: isActive)
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    private func countForFilter(_ filter: HomeworkViewModel.AssignmentFilter) -> Int {
        switch filter {
        case .upcoming: return viewModel.pendingCount - viewModel.overdueCount
        case .dueToday: return viewModel.dueTodayCount
        case .overdue: return viewModel.overdueCount
        case .completed: return viewModel.completedCount
        case .all: return viewModel.totalCount
        }
    }

    private var classFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                Button {
                    withAnimation { viewModel.selectedClassName = nil }
                } label: {
                    Text("All Classes")
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(viewModel.selectedClassName == nil ? Color.blue.opacity(0.15) : Color(.quaternarySystemFill))
                        .foregroundStyle(viewModel.selectedClassName == nil ? .blue : .secondary)
                        .clipShape(Capsule())
                }

                ForEach(viewModel.classNames, id: \.self) { name in
                    Button {
                        withAnimation { viewModel.selectedClassName = name }
                    } label: {
                        Text(name)
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(viewModel.selectedClassName == name ? Color.blue.opacity(0.15) : Color(.quaternarySystemFill))
                            .foregroundStyle(viewModel.selectedClassName == name ? .blue : .secondary)
                            .clipShape(Capsule())
                            .lineLimit(1)
                    }
                }
            }
        }
        .contentMargins(.horizontal, 0)
    }

    private var sortBar: some View {
        HStack {
            Text("\(viewModel.filteredAssignments.count) assignments")
                .font(.caption)
                .foregroundStyle(.tertiary)

            Spacer()

            Menu {
                ForEach(HomeworkViewModel.SortOption.allCases, id: \.rawValue) { option in
                    Button {
                        withAnimation { viewModel.selectedSort = option }
                    } label: {
                        HStack {
                            Text(option.rawValue)
                            if viewModel.selectedSort == option {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.up.arrow.down")
                    Text(viewModel.selectedSort.rawValue)
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
    }

    private func selectedDateAssignments(for date: Date) -> some View {
        let items = viewModel.assignmentsForDate(date)
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMM d"

        return VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .foregroundStyle(.orange)
                Text(formatter.string(from: date))
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(items.count) task\(items.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if items.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle")
                        .font(.title2)
                        .foregroundStyle(.green)
                    Text("No assignments due")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(.rect(cornerRadius: 16))
            } else {
                ForEach(items, id: \.id) { assignment in
                    assignmentCard(assignment)
                }
            }
        }
    }

    private var groupedAssignmentsList: some View {
        let groups = viewModel.groupedAssignments

        return LazyVStack(spacing: 20) {
            if !groups.isEmpty {
                ForEach(groups) { group in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: group.icon)
                                .font(.caption.weight(.bold))
                                .foregroundStyle(Color.fromName(group.color))
                            Text(group.title)
                                .font(.footnote.weight(.bold))
                                .foregroundStyle(Color.fromName(group.color))
                                .textCase(.uppercase)
                                .tracking(0.3)
                            Spacer()
                            Text("\(group.assignments.count)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Color.fromName(group.color))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Color.fromName(group.color).opacity(0.12))
                                .clipShape(Capsule())
                        }
                        .padding(.horizontal, 4)

                        ForEach(group.assignments, id: \.id) { assignment in
                            assignmentCard(assignment)
                        }
                    }
                }
            }
        }
    }

    private func assignmentCard(_ assignment: Assignment) -> some View {
        let isTimerActive = viewModel.activeTimerAssignmentId == assignment.id

        return Button {
            selectedAssignment = assignment
        } label: {
            HStack(spacing: 0) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color.fromName(assignment.type.colorName).gradient)
                    .frame(width: 4)
                    .padding(.vertical, 10)

                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.toggleCompletion(assignment)
                        }
                    } label: {
                        ZStack {
                            Circle()
                                .fill(assignment.isCompleted ? Color.green.opacity(0.12) : Color(.quaternarySystemFill))
                                .frame(width: 32, height: 32)
                            Image(systemName: assignment.isCompleted ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(assignment.isCompleted ? .green : Color(.tertiaryLabel))
                                .symbolEffect(.bounce, value: viewModel.recentlyCompletedId == assignment.id)
                        }
                    }
                    .buttonStyle(.plain)

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Text(assignment.title)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(assignment.isCompleted ? .secondary : .primary)
                                .strikethrough(assignment.isCompleted)
                                .lineLimit(2)

                            if assignment.isFromGoogleClassroom {
                                Image(systemName: "building.columns.fill")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.blue)
                            }
                        }

                        HStack(spacing: 6) {
                            HStack(spacing: 3) {
                                Image(systemName: assignment.type.iconName)
                                    .font(.system(size: 9))
                                    .foregroundStyle(Color.fromName(assignment.type.colorName))
                                Text(assignment.className)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }

                            Text("\u{2022}")
                                .font(.system(size: 8))
                                .foregroundStyle(.quaternary)

                            Text(formattedDueDate(assignment))
                                .font(.caption)
                                .foregroundStyle(dueDateColor(assignment))

                            if assignment.estimatedMinutes > 0 {
                                Text("\u{2022}")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.quaternary)

                                HStack(spacing: 2) {
                                    Image(systemName: "clock")
                                        .font(.system(size: 9))
                                    Text(formatMinutes(assignment.estimatedMinutes))
                                }
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }

                        if !assignment.subtasks.isEmpty {
                            subtaskProgressBar(assignment)
                        }
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .trailing, spacing: 6) {
                        priorityBadge(assignment)

                        if isTimerActive {
                            Text(viewModel.formattedTimerTime)
                                .font(.system(size: 10, weight: .bold).monospacedDigit())
                                .foregroundStyle(.blue)
                                .contentTransition(.numericText())
                        } else if assignment.isOverdue {
                            urgencyBadge(text: "LATE", color: .red)
                        } else if assignment.isDueToday {
                            urgencyBadge(text: "TODAY", color: .orange)
                        } else if assignment.isDueSoon {
                            urgencyBadge(text: "SOON", color: .yellow)
                        }
                    }
                }
                .padding(.leading, 12)
                .padding(.trailing, 14)
                .padding(.vertical, 12)
            }
            .background(
                isTimerActive ?
                Color.blue.opacity(0.04) :
                Color(.secondarySystemGroupedBackground)
            )
            .clipShape(.rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        isTimerActive ? Color.blue.opacity(0.3) : borderColor(assignment),
                        lineWidth: isTimerActive ? 1.5 : 1
                    )
            )
            .shadow(color: assignment.isOverdue ? Color.red.opacity(0.08) : .clear, radius: 4, y: 2)
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.impact(flexibility: .soft), trigger: assignment.isCompleted)
        .contextMenu {
            Button {
                selectedAssignment = assignment
            } label: {
                Label("View Details", systemImage: "eye")
            }

            Button {
                viewModel.toggleCompletion(assignment)
            } label: {
                Label(
                    assignment.isCompleted ? "Mark Incomplete" : "Mark Complete",
                    systemImage: assignment.isCompleted ? "circle" : "checkmark.circle.fill"
                )
            }

            if !assignment.isCompleted {
                Divider()
                if viewModel.activeTimerAssignmentId == assignment.id {
                    Button {
                        withAnimation { viewModel.stopTimer() }
                    } label: {
                        Label("Stop Timer", systemImage: "stop.circle")
                    }
                } else {
                    Button {
                        withAnimation { viewModel.startTimer(for: assignment.id) }
                    } label: {
                        Label("Start Working", systemImage: "play.circle")
                    }
                }
            }

            Divider()

            Button(role: .destructive) {
                withAnimation {
                    viewModel.deleteAssignment(assignment)
                }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .transition(.asymmetric(
            insertion: .opacity.combined(with: .move(edge: .top)),
            removal: .opacity.combined(with: .scale(scale: 0.95))
        ))
    }

    private func subtaskProgressBar(_ assignment: Assignment) -> some View {
        HStack(spacing: 6) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.quaternarySystemFill))
                    Capsule()
                        .fill(assignment.subtaskProgress >= 1.0 ? Color.green : Color.orange)
                        .frame(width: geo.size.width * assignment.subtaskProgress)
                        .animation(.spring(duration: 0.3), value: assignment.subtaskProgress)
                }
            }
            .frame(height: 4)

            let completed = assignment.subtasks.filter(\.isCompleted).count
            Text("\(completed)/\(assignment.subtasks.count)")
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }

    private func priorityBadge(_ assignment: Assignment) -> some View {
        Image(systemName: assignment.priority.iconName)
            .font(.caption2.weight(.bold))
            .foregroundStyle(Color.fromName(assignment.priority.colorName))
            .frame(width: 24, height: 24)
            .background(Color.fromName(assignment.priority.colorName).opacity(0.12))
            .clipShape(Circle())
    }

    private func urgencyBadge(text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.gradient)
            .clipShape(Capsule())
    }

    private func borderColor(_ assignment: Assignment) -> Color {
        if assignment.isOverdue { return Color.red.opacity(0.25) }
        if assignment.isDueToday { return Color.orange.opacity(0.2) }
        if assignment.isDueSoon { return Color.orange.opacity(0.12) }
        return .clear
    }

    private func formattedDueDate(_ assignment: Assignment) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(assignment.dueDate) {
            let formatter = DateFormatter()
            formatter.dateFormat = "h:mm a"
            return "Today \(formatter.string(from: assignment.dueDate))"
        } else if calendar.isDateInTomorrow(assignment.dueDate) {
            return "Tomorrow"
        } else if calendar.isDateInYesterday(assignment.dueDate) {
            return "Yesterday"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: assignment.dueDate)
        }
    }

    private func dueDateColor(_ assignment: Assignment) -> Color {
        if assignment.isCompleted { return .secondary }
        if assignment.isOverdue { return .red }
        if assignment.isDueToday { return .orange }
        if assignment.isDueSoon { return .orange }
        return .secondary
    }

    private func formatMinutes(_ mins: Int) -> String {
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60
        let m = mins % 60
        return m > 0 ? "\(h)h \(m)m" : "\(h)h"
    }

    private var inlineEmptyState: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.08))
                    .frame(width: 80, height: 80)

                Circle()
                    .fill(Color.orange.opacity(0.12))
                    .frame(width: 56, height: 56)

                Image(systemName: "text.book.closed.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.orange)
            }

            VStack(spacing: 6) {
                Text("No Assignments Yet")
                    .font(.subheadline.weight(.bold))

                Text("Add your first assignment to start\ntracking your homework")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            HStack(spacing: 10) {
                Button {
                    showAddAssignment = true
                } label: {
                    Label("Add Manually", systemImage: "plus")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.orange)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }

                Button {
                    showImportSheet = true
                } label: {
                    Label("Import", systemImage: "arrow.down.doc")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Color(.tertiarySystemFill))
                        .foregroundStyle(.primary)
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var celebrationOverlay: some View {
        VStack(spacing: 16) {
            Image(systemName: "party.popper.fill")
                .font(.system(size: 56))
                .foregroundStyle(.orange)
                .symbolEffect(.bounce, value: viewModel.showCelebration)

            Text("All Done for Today!")
                .font(.title2.weight(.bold))

            Text("Great work! Take a well-deserved break.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
        .sensoryFeedback(.success, trigger: viewModel.showCelebration)
    }

    private var importSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    if !classroomViewModel.isSignedIn {
                        VStack(spacing: 20) {
                            ZStack {
                                Circle()
                                    .fill(Color.blue.opacity(0.08))
                                    .frame(width: 100, height: 100)
                                Image(systemName: "building.columns.fill")
                                    .font(.system(size: 40))
                                    .foregroundStyle(.blue)
                            }

                            Text("Connect Google Classroom")
                                .font(.title3.bold())

                            Text("Sign in to import your assignments automatically")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                            Button {
                                classroomViewModel.signIn(as: .student)
                            } label: {
                                Label("Sign In", systemImage: "arrow.right.circle.fill")
                                    .font(.body.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(.blue)
                                    .foregroundStyle(.white)
                                    .clipShape(.rect(cornerRadius: 14))
                            }
                            .padding(.horizontal, 40)
                        }
                        .padding(.top, 40)
                    } else if classroomViewModel.isLoading || classroomViewModel.isSyncing {
                        VStack(spacing: 12) {
                            ProgressView()
                                .controlSize(.large)
                            Text("Loading courses...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 60)
                    } else {
                        VStack(spacing: 20) {
                            ZStack {
                                Circle()
                                    .fill(Color.green.opacity(0.08))
                                    .frame(width: 80, height: 80)
                                Image(systemName: "arrow.down.doc.fill")
                                    .font(.system(size: 32))
                                    .foregroundStyle(.green)
                            }

                            Text("Import Homework")
                                .font(.title3.bold())

                            Text("Pull assignments from your Google Classroom courses")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)

                            if !classroomViewModel.courses.isEmpty {
                                importCourseSummary
                            }

                            if let error = viewModel.importError {
                                HStack(spacing: 8) {
                                    Image(systemName: error.contains("No new") ? "checkmark.circle.fill" : "info.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(error.contains("No new") ? .green : .orange)
                                    Text(error)
                                        .font(.caption)
                                        .foregroundStyle(error.contains("No new") ? .green : .orange)
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background((error.contains("No new") ? Color.green : Color.orange).opacity(0.08))
                                .clipShape(.rect(cornerRadius: 10))
                                .padding(.horizontal)
                            }

                            Button {
                                viewModel.importFromGoogleClassroom(classroomViewModel: classroomViewModel)
                                if viewModel.importError == nil {
                                    showImportSheet = false
                                }
                            } label: {
                                Group {
                                    if viewModel.isImportingFromClassroom {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Label("Import All Homework", systemImage: "arrow.down.circle.fill")
                                    }
                                }
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(.green)
                                .foregroundStyle(.white)
                                .clipShape(.rect(cornerRadius: 14))
                            }
                            .disabled(viewModel.isImportingFromClassroom)
                            .padding(.horizontal, 40)
                        }
                        .padding(.top, 24)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationTitle("Import")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { showImportSheet = false }
                }
            }
            .task {
                if classroomViewModel.isSignedIn && classroomViewModel.courses.isEmpty {
                    await classroomViewModel.loadInitialData()
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationContentInteraction(.scrolls)
    }

    private var importCourseSummary: some View {
        VStack(spacing: 8) {
            let existingIds = Set(viewModel.assignments.compactMap(\.googleClassroomWorkId))
            let totalWork = classroomViewModel.courseWork.values.flatMap { $0 }
            let newCount = totalWork.filter { !existingIds.contains($0.id) }.count

            HStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("\(classroomViewModel.courses.count)")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(.blue)
                    Text("Courses")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("\(totalWork.count)")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(.orange)
                    Text("Total")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)

                VStack(spacing: 4) {
                    Text("\(newCount)")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(.green)
                    Text("New")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(14)
            .background(Color(.secondarySystemGroupedBackground))
            .clipShape(.rect(cornerRadius: 14))
            .padding(.horizontal)

            ForEach(classroomViewModel.courses) { course in
                let courseWorkCount = classroomViewModel.courseWork[course.id]?.count ?? 0
                let newItems = (classroomViewModel.courseWork[course.id] ?? []).filter { !existingIds.contains($0.id) }.count

                if courseWorkCount > 0 {
                    HStack(spacing: 10) {
                        Image(systemName: "building.columns.fill")
                            .font(.caption)
                            .foregroundStyle(.blue)
                            .frame(width: 24)

                        Text(course.name)
                            .font(.caption.weight(.medium))
                            .lineLimit(1)

                        Spacer()

                        if newItems > 0 {
                            Text("\(newItems) new")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.green)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.green.opacity(0.1))
                                .clipShape(Capsule())
                        }

                        Text("\(courseWorkCount) items")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(.rect(cornerRadius: 10))
                    .padding(.horizontal)
                }
            }
        }
    }
}

private struct HomeworkStatPill: View {
    let icon: String
    let value: String
    let label: String
    let color: Color
    let progress: Double?

    var body: some View {
        VStack(spacing: 6) {
            if let progress {
                ZStack {
                    Circle()
                        .stroke(color.opacity(0.15), lineWidth: 3)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(color, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(duration: 0.5), value: progress)

                    Image(systemName: icon)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(color)
                }
                .frame(width: 28, height: 28)
            } else {
                Image(systemName: icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(color)
            }

            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .contentTransition(.numericText())

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}
