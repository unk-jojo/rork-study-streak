import SwiftUI

struct LinkBrightspaceCourseSheet: View {
    let subject: Subject
    let viewModel: StudyViewModel
    let brightspaceViewModel: BrightspaceViewModel
    @Environment(\.dismiss) private var dismiss

    private var availableCourses: [BSMyEnrollment] {
        brightspaceViewModel.activeCourses.filter { enrollment in
            let linked = viewModel.subjectLinkedToBrightspaceCourse("\(enrollment.orgUnit.id)")
            return linked == nil || linked?.id == subject.id
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if !brightspaceViewModel.isSignedIn {
                    notSignedInView
                } else if brightspaceViewModel.isLoading {
                    ProgressView("Loading courses...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if brightspaceViewModel.activeCourses.isEmpty {
                    emptyView
                } else {
                    courseList
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Link to Brightspace")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .task {
                if brightspaceViewModel.isSignedIn && brightspaceViewModel.enrollments.isEmpty {
                    await brightspaceViewModel.loadInitialData()
                }
            }
        }
    }

    private var courseList: some View {
        List {
            if subject.isLinkedToBrightspace {
                Section {
                    Button(role: .destructive) {
                        viewModel.unlinkSubjectFromBrightspace(subject)
                        dismiss()
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: "link.badge.plus")
                                .font(.body)
                                .foregroundStyle(.red)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Unlink from Brightspace")
                                    .font(.subheadline.weight(.medium))
                                if let name = subject.brightspaceCourseName {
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
                    ForEach(availableCourses, id: \.orgUnit.id) { enrollment in
                        let isCurrentlyLinked = subject.brightspaceCourseId == "\(enrollment.orgUnit.id)"
                        Button {
                            if isCurrentlyLinked {
                                viewModel.unlinkSubjectFromBrightspace(subject)
                            } else {
                                viewModel.linkSubjectToBrightspace(subject, courseId: "\(enrollment.orgUnit.id)", courseName: enrollment.orgUnit.name)
                            }
                            dismiss()
                        } label: {
                            BSLinkCourseRow(
                                enrollment: enrollment,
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
                        .fill(Color.orange.opacity(0.1))
                        .frame(width: 80, height: 80)
                    Image(systemName: "building.columns.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(.orange)
                }

                Text("Connect Brightspace")
                    .font(.title3.weight(.bold))
                Text("Sign in to link this subject\nwith a Brightspace course")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            Button {
                brightspaceViewModel.startWebLogin()
            } label: {
                HStack(spacing: 8) {
                    if brightspaceViewModel.isSigningIn {
                        ProgressView()
                            .tint(.white)
                            .controlSize(.small)
                    } else {
                        Image(systemName: "arrow.right.circle.fill")
                    }
                    Text("Sign In to Brightspace")
                        .font(.subheadline.weight(.semibold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(
                    LinearGradient(colors: [.orange, .red.opacity(0.85)], startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(.rect(cornerRadius: 12))
            }
            .disabled(brightspaceViewModel.isSigningIn)
            .padding(.horizontal, 32)

            if let error = brightspaceViewModel.signInError {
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
            Text("No active courses found in Brightspace.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                Task { await brightspaceViewModel.loadInitialData() }
            } label: {
                Label("Retry", systemImage: "arrow.clockwise")
                    .font(.subheadline.weight(.medium))
            }
            .buttonStyle(.bordered)
            .tint(.orange)
        }
    }
}

private struct BSLinkCourseRow: View {
    let enrollment: BSMyEnrollment
    let isLinked: Bool

    private let courseColors: [Color] = [.blue, .green, .purple, .orange, .teal, .indigo, .pink, .mint]

    private var courseColor: Color {
        let hash = abs(enrollment.orgUnit.id.hashValue)
        return courseColors[hash % courseColors.count]
    }

    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 10)
                .fill(courseColor.gradient)
                .frame(width: 40, height: 40)
                .overlay {
                    Text(String(enrollment.orgUnit.name.prefix(2)).uppercased())
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                }

            VStack(alignment: .leading, spacing: 3) {
                Text(enrollment.orgUnit.name)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                HStack(spacing: 8) {
                    if let code = enrollment.orgUnit.code, !code.isEmpty {
                        Text(code)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer()

            if isLinked {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(.orange)
            } else {
                Image(systemName: "link.badge.plus")
                    .foregroundStyle(.orange)
            }
        }
    }
}
