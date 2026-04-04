import SwiftUI

struct LinkClassroomCourseSheet: View {
    let subject: Subject
    let viewModel: StudyViewModel
    let classroomViewModel: GoogleClassroomViewModel
    @Environment(\.dismiss) private var dismiss

    private var availableCourses: [GCCourse] {
        classroomViewModel.courses.filter { course in
            let linked = viewModel.subjectLinkedToCourse(course.id)
            return linked == nil || linked?.id == subject.id
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !classroomViewModel.isSignedIn {
                    notSignedInView
                } else if classroomViewModel.isLoading {
                    ProgressView("Loading courses...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if classroomViewModel.courses.isEmpty {
                    emptyView
                } else {
                    courseList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Link to Course")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task {
                if classroomViewModel.isSignedIn && classroomViewModel.courses.isEmpty {
                    await classroomViewModel.loadInitialData()
                }
            }
        }
    }

    private var courseList: some View {
        List {
            if subject.isLinkedToClassroom {
                Section {
                    Button(role: .destructive) {
                        viewModel.unlinkSubjectFromClassroom(subject)
                        dismiss()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "link.badge.plus")
                                .font(.body)
                                .foregroundStyle(.red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Unlink from Classroom")
                                    .font(.subheadline.weight(.medium))
                                if let name = subject.googleClassroomCourseName {
                                    Text("Currently linked to \(name)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                        }
                    }
                }
            }

            Section(availableCourses.isEmpty ? "No Available Courses" : "Select a Course") {
                if availableCourses.isEmpty {
                    Text("All courses are already linked to other subjects.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 8)
                } else {
                    ForEach(availableCourses) { course in
                        let isCurrentlyLinked = subject.googleClassroomCourseId == course.id
                        Button {
                            if isCurrentlyLinked {
                                viewModel.unlinkSubjectFromClassroom(subject)
                            } else {
                                viewModel.linkSubjectToClassroom(subject, courseId: course.id, courseName: course.name)
                                if let teacher = classroomViewModel.teacherName(for: course.id), subject.teacherName.isEmpty {
                                    var updated = subject
                                    updated.teacherName = teacher
                                    updated.googleClassroomCourseId = course.id
                                    updated.googleClassroomCourseName = course.name
                                    if let room = course.room, !room.isEmpty, updated.roomNumber.isEmpty {
                                        updated.roomNumber = room
                                    }
                                    viewModel.updateSubject(updated)
                                }
                            }
                            dismiss()
                        } label: {
                            LinkCourseRow(
                                course: course,
                                teacherName: classroomViewModel.teacherName(for: course.id),
                                isLinked: isCurrentlyLinked
                            )
                        }
                    }
                }
            }
        }
    }

    private var notSignedInView: some View {
        VStack(spacing: 24) {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.blue.opacity(0.1))
                        .frame(width: 80, height: 80)
                    Image(systemName: "graduationcap.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.blue)
                }

                Text("Connect Google Classroom")
                    .font(.title3.weight(.bold))
                Text("Sign in to link this subject\nwith a Classroom course")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                classroomViewModel.signIn(as: .student)
            } label: {
                HStack(spacing: 8) {
                    if classroomViewModel.isSigningIn {
                        ProgressView()
                            .tint(.white)
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    Text("Sign In with Google")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(Color.blue)
                .clipShape(.rect(cornerRadius: 12))
            }
            .disabled(classroomViewModel.isSigningIn)
            .padding(.horizontal, 32)

            if let error = classroomViewModel.signInError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding(.top, 40)
    }

    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
            Text("No Courses")
                .font(.title3.weight(.bold))
            Text("No active courses found in Google Classroom.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await classroomViewModel.loadInitialData() }
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .tint(.blue)
        }
    }
}

private struct LinkCourseRow: View {
    let course: GCCourse
    let teacherName: String?
    let isLinked: Bool

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(course.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    var body: some View {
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
                }
            }

            Spacer()

            if isLinked {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.green)
            } else {
                Image(systemName: "link.badge.plus")
                    .foregroundStyle(.blue)
            }
        }
    }
}
