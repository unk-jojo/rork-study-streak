import SwiftUI

struct ImportClassroomCoursesView: View {
    let viewModel: StudyViewModel
    let classroomViewModel: GoogleClassroomViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedCourseIds: Set<String> = []
    @State private var isImporting: Bool = false
    @State private var importedCount: Int = 0
    @State private var showSuccess: Bool = false

    private var availableCourses: [GCCourse] {
        classroomViewModel.courses.filter { course in
            viewModel.subjectLinkedToCourse(course.id) == nil
        }
    }

    private var alreadyLinkedCourses: [GCCourse] {
        classroomViewModel.courses.filter { course in
            viewModel.subjectLinkedToCourse(course.id) != nil
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !classroomViewModel.isSignedIn {
                    notSignedInView
                } else if classroomViewModel.isLoading {
                    loadingView
                } else if classroomViewModel.courses.isEmpty {
                    emptyView
                } else {
                    coursesList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Import from Classroom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Import") {
                        importSelected()
                    }
                    .fontWeight(.semibold)
                    .disabled(selectedCourseIds.isEmpty || isImporting)
                }
            }
            .overlay {
                if showSuccess {
                    successOverlay
                }
            }
        }
    }

    private var coursesList: some View {
        List {
            if !availableCourses.isEmpty {
                Section {
                    Button {
                        if selectedCourseIds.count == availableCourses.count {
                            selectedCourseIds.removeAll()
                        } else {
                            selectedCourseIds = Set(availableCourses.map(\.id))
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: selectedCourseIds.count == availableCourses.count ? "checkmark.circle.fill" : "circle")
                                .font(.title3)
                                .foregroundStyle(selectedCourseIds.count == availableCourses.count ? .green : .secondary)
                            Text("Select All")
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(selectedCourseIds.count) selected")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("Available Courses") {
                    ForEach(availableCourses) { course in
                        ImportCourseRow(
                            course: course,
                            teacherName: classroomViewModel.teacherName(for: course.id),
                            isSelected: selectedCourseIds.contains(course.id),
                            onToggle: {
                                if selectedCourseIds.contains(course.id) {
                                    selectedCourseIds.remove(course.id)
                                } else {
                                    selectedCourseIds.insert(course.id)
                                }
                            }
                        )
                    }
                }
            }

            if !alreadyLinkedCourses.isEmpty {
                Section("Already Linked") {
                    ForEach(alreadyLinkedCourses) { course in
                        HStack(spacing: 12) {
                            courseIcon(for: course)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(course.name)
                                    .font(.subheadline.weight(.medium))
                                    .lineLimit(1)
                                if let subject = viewModel.subjectLinkedToCourse(course.id) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "link")
                                            .font(.system(size: 9))
                                        Text("Linked to \(subject.name)")
                                            .font(.caption)
                                    }
                                    .foregroundStyle(.green)
                                }
                            }

                            Spacer()

                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                        }
                        .opacity(0.6)
                    }
                }
            }

            if availableCourses.isEmpty && !alreadyLinkedCourses.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title)
                            .foregroundStyle(.green)
                        Text("All Courses Linked")
                            .font(.subheadline.weight(.semibold))
                        Text("All your Google Classroom courses are already linked to subjects.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
            }
        }
    }

    private func courseIcon(for course: GCCourse) -> some View {
        let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]
        let hash = abs(course.id.hashValue)
        let color = courseColors[hash % courseColors.count]

        return RoundedRectangle(cornerRadius: 10)
            .fill(color.gradient)
            .frame(width: 40, height: 40)
            .overlay {
                Text(String(course.name.prefix(2)).uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(.white)
            }
    }

    private var notSignedInView: some View {
        VStack(spacing: 20) {
            Image(systemName: "graduationcap.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("Not Connected")
                .font(.title3.weight(.bold))
            Text("Sign in to Google Classroom first\nfrom the Classroom tab to import courses.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(40)
    }

    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .controlSize(.large)
            Text("Loading courses...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Courses Found")
                .font(.title3.weight(.bold))
            Text("You don't have any active courses\nin Google Classroom.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    private var successOverlay: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(.green)
                .symbolEffect(.bounce, value: showSuccess)
            Text("\(importedCount) Course\(importedCount == 1 ? "" : "s") Imported")
                .font(.title3.weight(.bold))
            Text("Linked to your subjects")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(40)
        .background(.ultraThinMaterial)
        .clipShape(.rect(cornerRadius: 24))
        .transition(.scale.combined(with: .opacity))
    }

    private func importSelected() {
        isImporting = true
        var count = 0
        for courseId in selectedCourseIds {
            guard let course = classroomViewModel.courses.first(where: { $0.id == courseId }) else { continue }
            let teacher = classroomViewModel.teacherName(for: course.id) ?? ""
            let room = course.room ?? ""
            viewModel.importCourseAsSubject(
                courseId: course.id,
                courseName: course.name,
                teacherName: teacher,
                roomNumber: room
            )
            count += 1
        }
        importedCount = count
        isImporting = false

        withAnimation(.spring(duration: 0.4)) {
            showSuccess = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            dismiss()
        }
    }
}

private struct ImportCourseRow: View {
    let course: GCCourse
    let teacherName: String?
    let isSelected: Bool
    let onToggle: () -> Void

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(course.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 10)
                    .fill(courseColor.gradient)
                    .frame(width: 40, height: 40)
                    .overlay {
                        Text(String(course.name.prefix(2)).uppercased())
                            .font(.caption.bold())
                            .foregroundStyle(.white)
                    }

                VStack(alignment: .leading, spacing: 3) {
                    Text(course.name)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    HStack(spacing: 8) {
                        if let section = course.section, !section.isEmpty {
                            Text(section)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if let teacher = teacherName {
                            HStack(spacing: 3) {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 8))
                                Text(teacher)
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        if let room = course.room, !room.isEmpty {
                            HStack(spacing: 3) {
                                Image(systemName: "mappin")
                                    .font(.system(size: 8))
                                Text(room)
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                    }
                }

                Spacer()

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isSelected ? .green : .secondary)
            }
        }
        .sensoryFeedback(.selection, trigger: isSelected)
    }
}
