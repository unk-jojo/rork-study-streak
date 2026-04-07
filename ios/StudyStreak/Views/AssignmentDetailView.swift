import SwiftUI

struct AssignmentDetailView: View {
    let viewModel: HomeworkViewModel
    let assignment: Assignment

    @Environment(\.dismiss) private var dismiss
    @State private var showEditSheet: Bool = false
    @State private var completionTrigger: Int = 0
    @State private var appeared: Bool = false
    @State private var showSubmissionSheet: Bool = false
    @State private var classroomViewModel = GoogleClassroomViewModel()

    private var currentAssignment: Assignment {
        viewModel.assignments.first(where: { $0.id == assignment.id }) ?? assignment
    }

    private var isTimerActive: Bool {
        viewModel.activeTimerAssignmentId == currentAssignment.id
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    headerSection
                    statusBanner

                    if !currentAssignment.isCompleted {
                        focusTimerCard
                    }

                    dueDateCard

                    if !currentAssignment.description.isEmpty {
                        descriptionCard
                    }
                    if !currentAssignment.subtasks.isEmpty {
                        subtasksCard
                    }
                    if currentAssignment.isFromGoogleClassroom {
                        submitToClassroomCard
                    }
                    detailsGrid
                    actionButtons
                }
                .padding(.horizontal)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showEditSheet = true
                    } label: {
                        Image(systemName: "pencil.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(isPresented: $showEditSheet) {
                AddAssignmentView(viewModel: viewModel, editingAssignment: currentAssignment)
            }
            .sheet(isPresented: $showSubmissionSheet) {
                if let courseId = currentAssignment.googleClassroomCourseId,
                   let workId = currentAssignment.googleClassroomWorkId {
                    HomeworkSubmissionView(
                        courseId: courseId,
                        courseWorkId: workId,
                        courseWorkTitle: currentAssignment.title,
                        courseName: currentAssignment.className,
                        submission: classroomViewModel.submissions[workId],
                        viewModel: classroomViewModel
                    )
                    .presentationDetents([.large])
                    .presentationDragIndicator(.visible)
                }
            }
            .onAppear {
                withAnimation(.easeOut(duration: 0.4).delay(0.05)) {
                    appeared = true
                }
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.fromName(currentAssignment.type.colorName).gradient)
                        .frame(width: 52, height: 52)
                    Image(systemName: currentAssignment.type.iconName)
                        .font(.title2)
                        .foregroundStyle(.white)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(currentAssignment.type.rawValue)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Color.fromName(currentAssignment.type.colorName))
                        .textCase(.uppercase)
                        .tracking(0.5)

                    Text(currentAssignment.title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(currentAssignment.isCompleted ? .secondary : .primary)
                        .strikethrough(currentAssignment.isCompleted)
                }

                Spacer()
            }

            HStack(spacing: 12) {
                HStack(spacing: 5) {
                    Image(systemName: "folder.fill")
                        .font(.caption)
                    Text(currentAssignment.className)
                        .font(.subheadline.weight(.medium))
                }
                .foregroundStyle(.secondary)

                Spacer()

                HStack(spacing: 4) {
                    Image(systemName: currentAssignment.priority.iconName)
                        .font(.caption.weight(.bold))
                    Text(currentAssignment.priority.rawValue)
                        .font(.caption.weight(.semibold))
                }
                .foregroundStyle(Color.fromName(currentAssignment.priority.colorName))
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.fromName(currentAssignment.priority.colorName).opacity(0.12))
                .clipShape(Capsule())

                if currentAssignment.isFromGoogleClassroom {
                    Image(systemName: "building.columns.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                        .padding(6)
                        .background(Color.blue.opacity(0.1))
                        .clipShape(Circle())
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
    }

    @ViewBuilder
    private var statusBanner: some View {
        if currentAssignment.isCompleted {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.body)
                        .foregroundStyle(.green)
                        .symbolEffect(.bounce, value: completionTrigger)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Completed")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.green)
                    if let completedAt = currentAssignment.completedAt {
                        Text(formatDate(completedAt))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .padding(14)
            .background(Color.green.opacity(0.06))
            .clipShape(.rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.green.opacity(0.15), lineWidth: 1)
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)
        } else if currentAssignment.isOverdue {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.red.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.body)
                        .foregroundStyle(.red)
                        .symbolEffect(.pulse, isActive: true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Overdue by \(abs(currentAssignment.daysUntilDue)) day\(abs(currentAssignment.daysUntilDue) == 1 ? "" : "s")")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.red)
                    Text("Was due \(formattedFullDate)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(14)
            .background(Color.red.opacity(0.06))
            .clipShape(.rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.red.opacity(0.15), lineWidth: 1)
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)
        } else if currentAssignment.isDueToday {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: "clock.badge.exclamationmark.fill")
                        .font(.body)
                        .foregroundStyle(.orange)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("Due Today")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.orange)
                    let formatter = DateFormatter()
                    let _ = formatter.dateFormat = "h:mm a"
                    Text("at \(formatter.string(from: currentAssignment.dueDate))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(14)
            .background(Color.orange.opacity(0.06))
            .clipShape(.rect(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(Color.orange.opacity(0.15), lineWidth: 1)
            )
            .opacity(appeared ? 1 : 0)
            .offset(y: appeared ? 0 : 8)
        }
    }

    private var focusTimerCard: some View {
        VStack(spacing: 14) {
            if isTimerActive {
                VStack(spacing: 14) {
                    HStack(spacing: 8) {
                        Image(systemName: "timer")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.blue)
                            .symbolEffect(.pulse, isActive: true)

                        Text("Focus Timer Active")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.blue)

                        Spacer()
                    }

                    Text(viewModel.formattedTimerTime)
                        .font(.system(size: 48, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())

                    if currentAssignment.estimatedMinutes > 0 {
                        let estimatedSeconds = currentAssignment.estimatedMinutes * 60
                        let progress = min(Double(viewModel.timerElapsedSeconds) / Double(estimatedSeconds), 1.0)

                        VStack(spacing: 8) {
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule()
                                        .fill(Color(.quaternarySystemFill))
                                    Capsule()
                                        .fill(
                                            progress >= 1.0 ? Color.orange :
                                            progress >= 0.75 ? Color.yellow : Color.blue
                                        )
                                        .frame(width: geo.size.width * progress)
                                        .animation(.linear(duration: 1), value: progress)
                                }
                            }
                            .frame(height: 6)
                            .clipShape(Capsule())

                            Text("\(Int(progress * 100))% of estimated \(formatMinutes(currentAssignment.estimatedMinutes))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.stopTimer()
                        }
                    } label: {
                        Label("Stop Timer", systemImage: "stop.circle.fill")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.red.opacity(0.12))
                            .foregroundStyle(.red)
                            .clipShape(.rect(cornerRadius: 12))
                    }
                }
            } else {
                HStack(spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Ready to focus?")
                            .font(.subheadline.weight(.semibold))

                        if currentAssignment.estimatedMinutes > 0 {
                            Text("Estimated: \(formatMinutes(currentAssignment.estimatedMinutes))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Spacer()

                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.startTimer(for: currentAssignment.id)
                        }
                    } label: {
                        Label("Start", systemImage: "play.fill")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                    }
                    .sensoryFeedback(.impact(flexibility: .soft), trigger: isTimerActive)
                }
            }
        }
        .padding(16)
        .background(
            isTimerActive ?
            Color.blue.opacity(0.04) :
            Color(.secondarySystemGroupedBackground)
        )
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(isTimerActive ? Color.blue.opacity(0.2) : .clear, lineWidth: 1)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var dueDateCard: some View {
        HStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(monthString)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .textCase(.uppercase)

                Text(dayString)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.white)
            }
            .frame(width: 56, height: 56)
            .background(dueDateCardColor.gradient)
            .clipShape(.rect(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 4) {
                Text(formattedFullDate)
                    .font(.subheadline.weight(.semibold))

                Text(dueDateLabel)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(dueDateLabelColor)
            }

            Spacer()

            if currentAssignment.estimatedMinutes > 0 {
                VStack(spacing: 4) {
                    Image(systemName: "clock.fill")
                        .font(.caption)
                        .foregroundStyle(.blue)
                    Text(formatMinutes(currentAssignment.estimatedMinutes))
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.primary)
                    Text("estimated")
                        .font(.system(size: 9))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.blue.opacity(0.08))
                .clipShape(.rect(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var descriptionCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "note.text")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                Text("Notes")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(0.3)
            }

            Text(currentAssignment.description)
                .font(.body)
                .foregroundStyle(.primary)
                .lineSpacing(3)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var subtasksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "checklist")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.secondary)
                    Text("Subtasks")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                        .tracking(0.3)
                }

                Spacer()

                let completed = currentAssignment.subtasks.filter(\.isCompleted).count
                Text("\(completed)/\(currentAssignment.subtasks.count)")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.1))
                    .clipShape(Capsule())
            }

            VStack(spacing: 0) {
                ForEach(currentAssignment.subtasks) { subtask in
                    Button {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.toggleSubtask(assignmentId: currentAssignment.id, subtaskId: subtask.id)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill(subtask.isCompleted ? Color.green.opacity(0.12) : Color(.quaternarySystemFill))
                                    .frame(width: 28, height: 28)
                                Image(systemName: subtask.isCompleted ? "checkmark.circle.fill" : "circle")
                                    .font(.body)
                                    .foregroundStyle(subtask.isCompleted ? .green : Color(.tertiaryLabel))
                                    .symbolEffect(.bounce, value: subtask.isCompleted)
                            }

                            Text(subtask.title)
                                .font(.subheadline)
                                .foregroundStyle(subtask.isCompleted ? .secondary : .primary)
                                .strikethrough(subtask.isCompleted)

                            Spacer()
                        }
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                    .sensoryFeedback(.impact(flexibility: .soft), trigger: subtask.isCompleted)

                    if subtask.id != currentAssignment.subtasks.last?.id {
                        Divider()
                            .padding(.leading, 40)
                    }
                }
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color(.quaternarySystemFill))
                    Capsule()
                        .fill(currentAssignment.subtaskProgress >= 1.0 ? Color.green : Color.orange)
                        .frame(width: geo.size.width * currentAssignment.subtaskProgress)
                        .animation(.spring(duration: 0.4), value: currentAssignment.subtaskProgress)
                }
            }
            .frame(height: 6)
            .clipShape(Capsule())
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var detailsGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
            AssignmentDetailTile(icon: "calendar.badge.plus", label: "Created", value: formatShortDate(currentAssignment.createdAt), color: .secondary)

            if let completedAt = currentAssignment.completedAt {
                AssignmentDetailTile(icon: "checkmark.circle", label: "Completed", value: formatShortDate(completedAt), color: .green)
            }

            AssignmentDetailTile(icon: currentAssignment.type.iconName, label: "Type", value: currentAssignment.type.rawValue, color: Color.fromName(currentAssignment.type.colorName))

            AssignmentDetailTile(icon: currentAssignment.priority.iconName, label: "Priority", value: currentAssignment.priority.rawValue, color: Color.fromName(currentAssignment.priority.colorName))

            if currentAssignment.reminderEnabled {
                AssignmentDetailTile(icon: "bell.fill", label: "Reminder", value: "On", color: .orange)
            }

            if currentAssignment.isFromGoogleClassroom {
                AssignmentDetailTile(icon: "building.columns.fill", label: "Source", value: "Classroom", color: .blue)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var submitToClassroomCard: some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.green.opacity(0.12))
                        .frame(width: 40, height: 40)
                    Image(systemName: "paperplane.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.green)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Submit to Google Classroom")
                        .font(.subheadline.weight(.semibold))
                    Text("Upload your work and turn it in")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()
            }

            Button {
                if classroomViewModel.isSignedIn {
                    if let courseId = currentAssignment.googleClassroomCourseId,
                       let workId = currentAssignment.googleClassroomWorkId {
                        Task {
                            await classroomViewModel.loadSubmission(courseId: courseId, courseWorkId: workId)
                            showSubmissionSheet = true
                        }
                    }
                } else {
                    showSubmissionSheet = true
                }
            } label: {
                Label("Upload & Submit", systemImage: "arrow.up.doc.fill")
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        LinearGradient(
                            colors: [.green, .green.opacity(0.85)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .foregroundStyle(.white)
                    .clipShape(.rect(cornerRadius: 12))
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 18))
        .overlay(
            RoundedRectangle(cornerRadius: 18)
                .strokeBorder(Color.green.opacity(0.15), lineWidth: 1)
        )
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var actionButtons: some View {
        VStack(spacing: 10) {
            Button {
                withAnimation(.spring(duration: 0.3)) {
                    viewModel.toggleCompletion(currentAssignment)
                    completionTrigger += 1
                }
            } label: {
                Label(
                    currentAssignment.isCompleted ? "Mark as Incomplete" : "Mark as Complete",
                    systemImage: currentAssignment.isCompleted ? "arrow.uturn.backward.circle.fill" : "checkmark.circle.fill"
                )
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(currentAssignment.isCompleted ? Color(.tertiarySystemFill) : Color.green)
                .foregroundStyle(currentAssignment.isCompleted ? Color.primary : Color.white)
                .clipShape(.rect(cornerRadius: 14))
            }
            .sensoryFeedback(.success, trigger: completionTrigger)

            Button(role: .destructive) {
                viewModel.deleteAssignment(currentAssignment)
                dismiss()
            } label: {
                Label("Delete Assignment", systemImage: "trash")
                    .font(.subheadline.weight(.medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 8)
    }

    private var monthString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        return formatter.string(from: currentAssignment.dueDate)
    }

    private var dayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d"
        return formatter.string(from: currentAssignment.dueDate)
    }

    private var formattedFullDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter.string(from: currentAssignment.dueDate)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formatShortDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, h:mm a"
        return formatter.string(from: date)
    }

    private var dueDateLabel: String {
        if currentAssignment.isCompleted { return "Completed" }
        if currentAssignment.isOverdue { return "Overdue by \(abs(currentAssignment.daysUntilDue)) day\(abs(currentAssignment.daysUntilDue) == 1 ? "" : "s")" }
        if currentAssignment.isDueToday { return "Due today" }
        if currentAssignment.daysUntilDue == 1 { return "Due tomorrow" }
        return "Due in \(currentAssignment.daysUntilDue) days"
    }

    private var dueDateLabelColor: Color {
        if currentAssignment.isCompleted { return .green }
        if currentAssignment.isOverdue { return .red }
        if currentAssignment.isDueToday { return .orange }
        return .secondary
    }

    private var dueDateCardColor: Color {
        if currentAssignment.isCompleted { return .green }
        if currentAssignment.isOverdue { return .red }
        if currentAssignment.isDueToday { return .orange }
        return .blue
    }

    private func formatMinutes(_ mins: Int) -> String {
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60
        let m = mins % 60
        return m > 0 ? "\(h)h \(m)m" : "\(h)h"
    }
}

private struct AssignmentDetailTile: View {
    let icon: String
    let label: String
    let value: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.callout)
                .foregroundStyle(color)

            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(.rect(cornerRadius: 14))
    }
}
